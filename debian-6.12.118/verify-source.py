#!/usr/bin/env python3
"""Verify source archive names, sizes and hashes against the local Debian dsc.

This checks integrity against the dsc, not its OpenPGP authenticity.
"""
from pathlib import Path
import hashlib
import re
import sys

base = Path(__file__).resolve().parent
if len(sys.argv) != 2:
    raise SystemExit("usage: verify-source.py <local .dsc filename>")
dsc = base / sys.argv[1]
text = dsc.read_text()
match = re.search(r"^Checksums-Sha256:\n((?: .+\n)+)", text, re.M)
if not match:
    raise SystemExit("missing Checksums-Sha256 in dsc")
records = match.group(1).splitlines()
for line in records:
    digest, size, name = line.split()
    if Path(name).name != name:
        raise SystemExit("archive name must be a plain filename")
    archive = base / name
    if archive.stat().st_size != int(size):
        raise SystemExit(f"size mismatch: {name}")
    sha = hashlib.sha256()
    with archive.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            sha.update(chunk)
    if sha.hexdigest() != digest:
        raise SystemExit(f"SHA256 mismatch: {name}")
    print(f"Verified {name}")
