#!/usr/bin/env python3
from pathlib import Path
import re
import sys

EXPECTED = "ancestor_facts_from_parent"
ALSO_ACCEPT = []

IDENT = r"[A-Za-z_][A-Za-z0-9_!?]*"
# One qualified name: an optional source file prefix (path/file.ext: or path/file.ext::), then
# identifiers joined by ::, ., -> or #. Anything else (lists, prose) is taken as written.
QUALIFIED = re.compile(rf"(?:[A-Za-z0-9_./-]+\.[A-Za-z]{{1,5}}(?:::|:))?{IDENT}(?:(?:::|\.|->|#){IDENT})*")


def normalize(raw: str) -> str:
    got = raw.strip().strip("`'\" \t\r\n")
    return got.removesuffix("()")


def bare(got: str) -> str:
    """A qualified name (Class::name, pkg.name, obj->name, Class#name, file.ext:name) is the same answer as the bare name."""
    if not QUALIFIED.fullmatch(got):
        return got
    return re.split(r"::|->|#|\.|:", got)[-1]


def main() -> int:
    path = Path(sys.argv[1] if len(sys.argv) > 1 else "/app/answer.txt")
    if not path.is_file():
        print(f"FAIL: {path} does not exist")
        return 1
    got = normalize(path.read_text(encoding="utf-8"))
    if not {got, bare(got)} & {EXPECTED, *ALSO_ACCEPT}:
        print(f"FAIL: expected {EXPECTED!r}, got {got!r}")
        return 1
    print(f"PASS: {EXPECTED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
