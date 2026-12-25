"""Synchronize citations, extract release notes, or validate a release set."""
import argparse
import hashlib
from pathlib import Path
import re


def extract_changelog(version: str) -> str:
    text = Path("CHANGELOG.md").read_text(encoding="utf8")
    pattern = rf"^## {re.escape(version)}[ \t]*\r?\n(.*?)(?=^## |\Z)"
    match = re.search(pattern, text, flags=re.M | re.S)
    if not match or not match.group(1).strip():
        raise SystemExit(f"Missing or empty '## {version}' section in CHANGELOG.md")
    return match.group(1).strip()


def build_release_notes(version: str, changelog_body: str) -> str:
    return f"""## Which File Should I Download?

| File | Who needs it | How to use in MATLAB (R2024b+) |
|---|---|---|
| **`IPSART-{version}.mltbx`** | **Everyone (required)** | Double-click (or drag into MATLAB) to install. Pure Base MATLAB—zero extra toolboxes needed. |
| **`IPSART-{version}-win64.zip`** | Windows x64 users wanting C++ speedup *(optional)* | Unzip to any folder (no compiler needed), then in MATLAB run `addpath('<unzipped-folder>\\bin')` (or use **Home → Set Path** to save permanently). |
| **`IPSART-{version}-glnxa64.zip`** | Linux x64 users wanting C++ speedup *(optional)* | Unzip to any folder (no compiler needed), then in MATLAB run `addpath('<unzipped-folder>/bin')` (or add to `startup.m` / **Set Path** to persist). |
| `SHA256SUMS` | Optional integrity verification | Check file hashes if desired. |

> **Verify in MATLAB**: run `ipsart.version()` (expects `'{version}'`) and `info = ipsart.capabilities(); info.cpu.installed` (`true` means C++ OpenMP acceleration is active automatically—no code changes needed). macOS users can install `IPSART-{version}.mltbx` directly.

---

## Changelog ({version})

{changelog_body}
"""


parser = argparse.ArgumentParser()
parser.add_argument("--sync", action="store_true")
parser.add_argument("--tag")
parser.add_argument("--notes-out")
args = parser.parse_args()

source = Path("toolbox/+ipsart/version.m").read_text(encoding="utf8")
version = re.search(r"^\s*value = '([^']+)';$", source, re.M)[1]
if not re.fullmatch(r"\d+\.\d+\.\d+(-(dev|alpha|beta|rc)(\.\d+)?)?", version):
    raise SystemExit("Invalid IPSART version")

for name, pattern, replacement in [
    ("CITATION.cff", r"^version: .+$", "version: " + version),
    ("docs/IPSART.bib", r"^  version = .*,$", "  version = {" + version + "},"),
]:
    path = Path(name)
    old = path.read_text(encoding="utf8")
    new, count = re.subn(pattern, replacement, old, flags=re.M)
    if count != 1:
        raise SystemExit(f"Missing or ambiguous version in {name}")
    if new != old:
        if not args.sync:
            raise SystemExit(f"Run python scripts/release.py --sync for {name}")
        path.write_text(new, encoding="utf8")

if args.notes_out:
    notes = build_release_notes(version, extract_changelog(version))
    out_path = Path(args.notes_out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(notes, encoding="utf8")

if args.tag:
    if args.tag != "v" + version or "-dev" in version:
        raise SystemExit("Release tag must match a non-development version")
    extract_changelog(version)
    dist = Path("dist")
    expected = {f"IPSART-{version}{s}" for s in (".mltbx", "-glnxa64.zip", "-win64.zip")}
    actual = {p.name for p in dist.iterdir()} - {"SHA256SUMS"}
    if actual != expected:
        raise SystemExit(f"Unexpected or missing artifacts {actual ^ expected}")
    lines = []
    for name in sorted(expected):
        data = (dist / name).read_bytes()
        if not data:
            raise SystemExit(f"Empty artifact {name}")
        lines.append(hashlib.sha256(data).hexdigest() + "  " + name + "\n")
    (dist / "SHA256SUMS").write_text("".join(lines), encoding="ascii")

print(version)
