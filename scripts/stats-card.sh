#!/usr/bin/env bash
# Fetch live github-readme-stats card, swap the rank to a custom A+ and label it.
# Usage: stats-card.sh <outdir>
set -euo pipefail
user="${GITHUB_USER:-Ivez-pop}"
out="${1:-dist}"
mkdir -p "$out"
base="${STATS_BASE:-https://github-readme-stats.vercel.app}/api?username=$user&show_icons=true&count_private=true&include_all_commits=true&hide_border=true"

patch() { # in -> out
  python3 - "$1" "$2" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
n = 0
s, k = re.subn(r'(data-testid="level-rank-icon">\s*)[A-S][+-]?(\s*</text>)', r'\1A+\2', s); n += k
s, k = re.subn(r'Rank: [A-S][+-]?', 'Rank: A+ (custom display rank)', s); n += k
s, k = re.subn(r'stroke-dashoffset: 2\d\d\.\d+;\s*\}\s*\}', 'stroke-dashoffset: 31.4;\n      }\n    }', s); n += k
label = '<text x="-10" y="66" text-anchor="middle" class="stat not_bold" style="font-size:10px;opacity:.7">custom rank</text>'
s, k = re.subn(r'(<circle class="rank-circle-rim")', label + r'\1', s, count=1); n += k
assert n == 4, f"expected 4 patches, got {n}"
open(sys.argv[2], 'w').write(s)
PY
}

fetch() { # name, query -> patched svg
  # service intermittently returns an error card with HTTP 200, so retry until the rank is present
  for _ in 1 2 3 4 5 6; do
    curl -fsS -m 60 "$base&$2" -o "$out/$1.raw" && grep -q level-rank-icon "$out/$1.raw" && break
    sleep 10
  done
  grep -q level-rank-icon "$out/$1.raw" || { echo "no rank in card; response:" >&2; sed 's/<[^>]*>//g' "$out/$1.raw" | grep -v '^\s*$' >&2; exit 1; }
  patch "$out/$1.raw" "$out/$1.svg"
  rm "$out/$1.raw"
}

fetch stats-dark  "theme=github_dark&bg_color=0d1117&text_color=c9d1d9&title_color=3fb950&icon_color=3fb950"
fetch stats-light "theme=default"
