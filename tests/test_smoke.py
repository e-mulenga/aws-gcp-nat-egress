from pathlib import Path
import unittest


REPO_ROOT = Path(__file__).resolve().parent.parent


class SmokeTests(unittest.TestCase):
    def test_repository_root_exists(self):
        self.assertTrue(REPO_ROOT.is_dir())

    def test_terraform_files_present(self):
        tf_files = list(REPO_ROOT.rglob("*.tf"))
        self.assertGreater(len(tf_files), 0, "Expected at least one .tf file in repository")


if __name__ == "__main__":
    unittest.main()