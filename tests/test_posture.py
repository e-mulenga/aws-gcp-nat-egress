"""Static posture checks for the repository (no cloud access, no Terraform needed)."""
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent
SKIP_DIRS = {"__pycache__", ".git", "tests", ".terraform"}
FORBIDDEN_TOOL = "open" + "tofu"
FORBIDDEN_CLI = "to" + "fu"
AUTHOR = """---

## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer
- 🌐 [![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2?style=flat&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
- 💻 [![GitHub Profile](https://img.shields.io/badge/GitHub-e--mulenga-181717?style=flat&logo=github)](https://github.com/e-mulenga)

---
"""
AWS_ENC = "Dev/Test use AWS-managed keys, Prod uses CMK where governance requires, following the LZ key_strategy."
GCP_ENC = "dev and test use Google-managed keys; prod requires customer-managed keys (CMEK)"
DOCS = [
    "BUSINESS-CASE", "DECISIONS", "ISSUES-RESOLVED", "project-overview", "WHEN-TO-DEPLOY", "nat-design", "threat-model",
    "dr-and-resilience", "finops-and-kms", "testing-strategy", "roadmap", "regional-availability",
    "landing-zone-integration", "runbook", "connection-model", "iam-trust-policies", "audit-and-monitoring",
    "enterprise-upgrade-path", "well-architected-mapping", "ipv6",
]
DIAGRAMS = [
    "executive-architecture", "landing-zone-integration", "nat-traffic-flows", "security-architecture",
    "network-connectivity", "dr-resilience", "regional-placement", "ipv6-egress",
]
# Resources the Landing Zones own: this repository must never create them
LZ_OWNED = ["aws_vpc", "aws_subnet", "aws_internet_gateway", "aws_route_table", "aws_kms_key", "aws_ecr_repository",
            "aws_acm_certificate", "aws_route53_zone", "aws_s3_bucket", "aws_guardduty_detector", "aws_cloudtrail",
            "google_project", "google_project_service", "google_compute_network", "google_compute_subnetwork",
            "google_kms_crypto_key", "google_artifact_registry_repository", "google_logging_project_sink"]


def text_files():
    for p in ROOT.rglob("*"):
        if p.is_file() and not (set(p.relative_to(ROOT).parts) & SKIP_DIRS):
            if p.suffix in {".tf", ".md", ".sh", ".py", ".yml", ".yaml", ".example", ".json", ".txt"} or p.name in {".gitignore"}:
                yield p


def tf_files():
    return [p for p in ROOT.rglob("*.tf") if ".terraform" not in p.parts]


def read(p):
    return pathlib.Path(p).read_text(encoding="utf-8")


class Terraform(unittest.TestCase):
    def test_provider_file_and_pins(self):
        t = read(ROOT / "provider.tf")
        self.assertIn('version = ">= 6.27.0, < 7.0"', t)
        self.assertIn('version = ">= 6.40, < 8.0"', t)
        self.assertIn('required_version = ">= 1.10.0"', t)
        self.assertIn('backend "s3" {}', t)
        for name in ("versions.tf", "backend.tf"):
            self.assertEqual(list(ROOT.rglob(name)), [])

    def test_only_the_approved_tool_and_no_real_identifiers(self):
        pattern = re.compile(r"\b\d{12}\b")
        banned = ("citric-plexus", "mulengae-terraform", "ssoins-", "emulenga.com", "mulenga-emmanuel", "764849147936", "325634874941")
        for p in text_files():
            t = read(p)
            low = t.lower()
            self.assertNotIn(FORBIDDEN_TOOL, low, p)
            self.assertIsNone(re.search(r"\b" + FORBIDDEN_CLI + r"\b", low), p)
            self.assertIsNone(pattern.search(t), f"12-digit number in {p}")
            for b in banned:
                self.assertNotIn(b, t, f"{b} in {p}")

    def test_nothing_owned_by_a_landing_zone_is_created(self):
        for p in tf_files():
            for kind in LZ_OWNED:
                self.assertIsNone(re.search(r'^resource\s+"' + kind + r'"', read(p), re.M), f"{kind} in {p}")

    def test_only_approved_regions(self):
        regions = re.compile(r"\b(?:us|eu|ap|af|sa|me|ca)-[a-z]+-\d\b|\b(?:africa|europe|us|asia)-[a-z]+\d\b")
        allowed = {"af-south-1", "eu-west-1", "us-east-1", "africa-south1", "europe-west1"}
        for p in text_files():
            if p.suffix in {".tf", ".example"} or p.name == "tf.sh":
                for r in regions.findall(read(p)):
                    self.assertIn(r, allowed, f"{r} in {p}")

    def test_count_switches_and_single_placement(self):
        m = read(ROOT / "main.tf")
        self.assertIn("count  = var.deploy_aws_nat ? 1 : 0", m)
        self.assertIn("count  = var.deploy_gcp_nat ? 1 : 0", m)
        v = read(ROOT / "variables.tf")
        for name in ("deploy_aws_nat", "deploy_gcp_nat", "aws_nat_placement", "gcp_nat_placement"):
            self.assertIn(f'variable "{name}"', v)
        # exactly one NAT gateway and one Cloud NAT resource in the code: one per environment
        self.assertEqual(len(re.findall(r'^resource\s+"aws_nat_gateway"', read(ROOT / "modules/aws_nat/main.tf"), re.M)), 1)
        self.assertEqual(len(re.findall(r'^resource\s+"google_compute_router_nat"', read(ROOT / "modules/gcp_nat/main.tf"), re.M)), 1)
        for e in ("dev", "test", "prod"):
            self.assertIn("deploy_aws_nat", read(ROOT / f"environments/{e}/terraform.tfvars.example"))

    def test_aws_routes_are_scoped_and_guarded(self):
        t = read(ROOT / "modules/aws_nat/main.tf")
        for needle in ('destination_cidr_block = "0.0.0.0/0"', 'destination_ipv6_cidr_block = "::/0"', "egress_only_gateway_id",
                       "!a.main", "setintersection(local.gaining, toset(var.public_subnet_ids))", "setsubtract(local.gaining, local.allowed)",
                       'startswith(r.gateway_id, "igw-")'):
            self.assertIn(needle, t)

    def test_gcp_nat_serves_only_the_chosen_subnet(self):
        t = read(ROOT / "modules/gcp_nat/main.tf")
        self.assertIn('"LIST_OF_SUBNETWORKS"', t)
        self.assertNotIn("ALL_SUBNETWORKS", t)
        self.assertIn("length(local.gcp_nat_subnets) == 1", read(ROOT / "landing_zone.tf"))
        self.assertIn("s.tier == \"private\" && s.region == local.gcp_region", read(ROOT / "landing_zone.tf"))

    def test_landing_zone_nat_is_never_duplicated(self):
        t = read(ROOT / "landing_zone.tf")
        self.assertIn("aws_lz_has_nat", t)
        self.assertIn("gcp_lz_has_nat", t)

    def test_contract_versions(self):
        t = read(ROOT / "landing_zone.tf")
        self.assertIn('default     = "3"', t)
        self.assertIn('default     = "1"', t)
        self.assertIn('contract_schema_version = "1"', read(ROOT / "outputs.tf"))

    def test_scanner_skips_carry_reasons(self):
        for p in tf_files():
            for line in read(p).splitlines():
                if "#checkov:skip" in line or "#tfsec:ignore" in line:
                    self.assertRegex(line, r"(skip=[A-Z0-9_]+:\S.{10,}|tfsec:ignore:\S+\s+\S.{10,})", f"{p}: {line}")


class Repository(unittest.TestCase):
    def test_environment_files(self):
        for e in ("dev", "test", "prod"):
            self.assertTrue((ROOT / f"environments/{e}/terraform.tfvars.example").exists())
            self.assertTrue((ROOT / f"environments/{e}/backend.hcl.example").exists())
        self.assertTrue((ROOT / "environments/common.tfvars.example").exists())
        self.assertFalse((ROOT / "publish_repo.sh").exists())
        gi = read(ROOT / ".gitignore")
        for needle in ("*.tfstate", "backend.hcl", "*.tfvars", "!*.tfvars.example", ".env"):
            self.assertIn(needle, gi)

    def test_readme(self):
        r = read(ROOT / "README.md")
        self.assertIn(AWS_ENC, r)
        self.assertIn(GCP_ENC, r)
        self.assertTrue(r.rstrip().endswith(AUTHOR.rstrip()), "README must end with the author section")
        self.assertLess(r.index("## 📄 Licence"), r.index("## 👤 Author"))
        for section in ("Architecture overview", "Purpose", "Prerequisites", "Dependencies", "Deployment", "Instructions",
                        "Landing Zone dependencies", "Shared resources consumed", "Security controls", "Cost considerations",
                        "When to deploy", "IPv6"):
            self.assertIn(section, r, section)
        self.assertIn("docs/WHEN-TO-DEPLOY.md", r)

    def test_required_docs_and_diagrams(self):
        for d in DOCS:
            self.assertTrue((ROOT / "docs" / f"{d}.md").exists(), d)
        for g in DIAGRAMS:
            f = ROOT / "architecture/diagrams" / f"{g}.png"
            self.assertTrue(f.exists() and f.stat().st_size > 5000, g)
        self.assertEqual(len(list((ROOT / "architecture/diagrams").glob("*.png"))), 8)
        for f in ("LICENSE", "SECURITY.md"):
            self.assertTrue((ROOT / f).exists())

    def test_costs_are_documented(self):
        for f in ("README.md", "docs/finops-and-kms.md", "docs/WHEN-TO-DEPLOY.md"):
            t = read(ROOT / f)
            self.assertIn("USD", t, f)
        self.assertIn("0.0014", read(ROOT / "docs/finops-and-kms.md"))

    def test_markdown_links_resolve(self):
        link = re.compile(r"!?\[[^\]]*\]\(([^)#]+)(?:#[^)]*)?\)")
        for p in [ROOT / "README.md"] + sorted((ROOT / "docs").glob("*.md")):
            for target in link.findall(read(p)):
                if target.startswith(("http://", "https://", "mailto:")):
                    continue
                self.assertTrue((p.parent / target).resolve().exists(), f"{p}: {target}")
        self.assertGreaterEqual(len(re.findall(r"!\[[^\]]*\]\(architecture/diagrams/", read(ROOT / "README.md"))), 5)

    def test_workflows_do_not_use_stale_actions(self):
        for p in (ROOT / ".github/workflows").glob("*.yml"):
            t = read(p)
            self.assertNotIn("checkout@v4", t)
            self.assertIn("permissions:", t)


if __name__ == "__main__":
    unittest.main()
