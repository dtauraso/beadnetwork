#!/usr/bin/env bash

# PLACEMENT: docs/vscode-open | a docs page's code link names a file and a line's text; when the Swift is renamed or moved the click opens line 1 or nothing, silently, so the link is checked here, beside the extension that opens it

set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

python3 - <<'PY'
import pathlib
import re
import sys

STR = r'"(?:[^"\\]|\\.)*"'
PART = rf'(?:{STR}|[A-Za-z_]\w*)'
EXPR = rf'{PART}(?:\s*\+\s*{PART})*'

def value(expr, consts, page):
    out = ""
    for part in re.findall(PART, expr):
        if part.startswith('"'):
            out += part[1:-1]
        elif part in consts:
            out += consts[part]
        else:
            raise KeyError(f"{page}: unknown name {part} in {expr}")
    return out

pages = [p for p in sorted(pathlib.Path("docs").rglob("*.html")) if "vscode-open/open.js" in p.read_text()]
pages += sorted(pathlib.Path("docs").rglob("code.js"))
links, bad = 0, []
for page in pages:
    text = page.read_text()
    consts = {}
    for name, expr in re.findall(rf'\b([A-Za-z_]\w*)\s*=\s*({EXPR})\s*[,;]', text):
        try:
            consts[name] = value(expr, consts, page)
        except KeyError:
            pass
    found = re.findall(rf'\bat\(\s*({EXPR})\s*,\s*({STR})\s*\)', text)
    found += re.findall(rf'\bwrapped\(\s*({EXPR})\s*,\s*({STR})\s*,', text)
    for expr, finds in re.findall(rf'\bline\(\s*({EXPR})\s*,\s*((?:{STR}\s*,?\s*)+)\)', text):
        found += [(expr, f) for f in re.findall(STR, finds)]
    for expr, find in found:
        links += 1
        try:
            rel = value(expr, consts, page)
        except KeyError as e:
            bad.append(str(e))
            continue
        needle = re.sub(r'\\(.)', r'\1', find[1:-1])
        f = pathlib.Path(rel)
        if not f.is_file():
            bad.append(f"{page}: {rel} does not exist")
        elif needle not in f.read_text():
            bad.append(f"{page}: {rel} has no line containing {needle!r}")

if not links:
    print("check-code-links: MISCONFIGURED — found no at(file, text) code link in any docs page "
          "that loads vscode-open/open.js; this would check nothing", file=sys.stderr)
    sys.exit(1)
if bad:
    print("check-code-links: a docs code link points at code that is not there:", file=sys.stderr)
    for b in bad:
        print(f"  {b}", file=sys.stderr)
    print("  Fix the link's file or text in the page, beside the code that changed.", file=sys.stderr)
    sys.exit(1)
PY
