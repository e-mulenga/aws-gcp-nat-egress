"""Reference checks without Terraform: every var. and local. is declared, every declared variable is used,
module call arguments match the module's variables, referenced module outputs exist."""
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent


def strip_comments(t):
    t = re.sub(r"/\*.*?\*/", "", t, flags=re.S)
    return "\n".join(re.sub(r"(^|\s)(#|//).*$", "", ln) if not re.search(r'"[^"]*(#|//)[^"]*"', ln) else ln for ln in t.splitlines())


def tf_dirs():
    return sorted({p.parent for p in ROOT.rglob("*.tf") if ".terraform" not in p.parts})


def dir_text(d):
    return "\n".join(strip_comments(p.read_text(encoding="utf-8")) for p in sorted(d.glob("*.tf")))


def block(text, start_pat):
    """Yield (match, body) for blocks whose header matches start_pat, tracking braces."""
    for m in re.finditer(start_pat, text, re.M):
        i = text.index("{", m.end() - 1)
        depth, j = 0, i
        while j < len(text):
            if text[j] == "{":
                depth += 1
            elif text[j] == "}":
                depth -= 1
                if depth == 0:
                    break
            j += 1
        yield m, text[i + 1 : j]


def declared_vars(text):
    return set(re.findall(r'^variable\s+"(\w+)"', text, re.M))


def declared_locals(text):
    names = set()
    for _, body in block(text, r"^locals\s*\{"):
        names |= set(re.findall(r"^  (\w+)\s*=", body, re.M))
    return names


def declared_outputs(text):
    return set(re.findall(r'^output\s+"(\w+)"', text, re.M))


def required_vars(text):
    req = set()
    for m, body in block(text, r'^variable\s+"(\w+)"\s*\{'):
        if not re.search(r"^\s*default\s*=", body, re.M):
            req.add(m.group(1))
    return req


class Refs(unittest.TestCase):
    def test_vars_and_locals_declared_and_used(self):
        for d in tf_dirs():
            t = dir_text(d)
            used_v = set(re.findall(r"\bvar\.(\w+)", t))
            used_l = set(re.findall(r"\blocal\.(\w+)", t))
            self.assertEqual(used_v - declared_vars(t), set(), f"undeclared variables in {d}")
            self.assertEqual(used_l - declared_locals(t), set(), f"undeclared locals in {d}")
            self.assertEqual(declared_vars(t) - used_v, set(), f"unused variables in {d}")
            self.assertEqual(declared_locals(t) - used_l, set(), f"unused locals in {d}")

    def test_module_calls_match_module_variables(self):
        for d in tf_dirs():
            t = dir_text(d)
            for m, body in block(t, r'^module\s+"(\w+)"\s*\{'):
                src = re.search(r'^\s*source\s*=\s*"([^"]+)"', body, re.M).group(1)
                mod = (d / src).resolve()
                mt = dir_text(mod)
                args = set(re.findall(r"^  (\w+)\s*=", body, re.M)) - {"source", "count", "for_each", "depends_on", "providers"}
                self.assertEqual(args - declared_vars(mt), set(), f"{d}: module {m.group(1)} passes unknown arguments")
                self.assertEqual(required_vars(mt) - args, set(), f"{d}: module {m.group(1)} misses required arguments")

    def test_module_outputs_exist(self):
        for d in tf_dirs():
            t = dir_text(d)
            mods = {}
            for m, body in block(t, r'^module\s+"(\w+)"\s*\{'):
                src = re.search(r'^\s*source\s*=\s*"([^"]+)"', body, re.M).group(1)
                mods[m.group(1)] = (d / src).resolve()
            for name, out in re.findall(r"\bmodule\.(\w+)(?:\[\d+\])?\.(\w+)", t):
                self.assertIn(name, mods, f"{d}: unknown module {name}")
                self.assertIn(out, declared_outputs(dir_text(mods[name])), f"{d}: module {name} has no output {out}")

    def test_every_module_has_description_on_variables_and_outputs(self):
        for d in tf_dirs():
            t = dir_text(d)
            for _, body in block(t, r'^(?:variable|output)\s+"\w+"\s*\{'):
                self.assertIn("description", body, d)


if __name__ == "__main__":
    unittest.main()
