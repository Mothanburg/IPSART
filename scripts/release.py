"""Synchronize citations or validate an exact platform release set."""
import argparse
import hashlib
from pathlib import Path
import re

parser = argparse.ArgumentParser()
parser.add_argument("--sync", action="store_true")
parser.add_argument("--tag")
args = parser.parse_args()
source = Path("toolbox/+ipsart/version.m").read_text()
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

if args.tag:
    if args.tag != "v" + version or "-dev" in version:
        raise SystemExit("Release tag must match a non-development version")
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
