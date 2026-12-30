#!/usr/bin/env python3
"""Prints a version's section of CHANGELOG.md: the notes of its release.

    scripts/release-notes.py 0.1.0-hitechcloud.1
"""
import re
import sys
from pathlib import Path

version = sys.argv[1]
text = (Path(__file__).resolve().parent.parent / "CHANGELOG.md").read_text(encoding="utf-8")
section = re.search(rf"^## \[{re.escape(version)}\][^\n]*\n(.*?)(?=^## \[|\Z)", text, re.S | re.M)
if not section or not section[1].strip():
    sys.exit(f"CHANGELOG.md has no notes for {version}")
print(section[1].strip())
