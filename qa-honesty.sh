#!/usr/bin/env bash
# Fails if a public page ships stale / "coming soon" / retired-brand content, or a dead link.
# Usage: ./qa-honesty.sh [base-url]   (default https://8dotmedia.com)
set -u
BASE="${1:-https://8dotmedia.com}"
fail=0
pages=(/ /404.html)
banned='coming soon|\bsoon\b|\bbeta\b|launching|stay tuned|vivid|mongol|empire|superfucked|everycraft|paperclip|killswitch\.gg'
for p in "${pages[@]}"; do
  html=$(curl -fsS "$BASE$p" 2>/dev/null) || { [ "$p" = /404.html ] && html=$(curl -sS "$BASE$p") || { echo "FAIL fetch $p"; fail=1; continue; }; }
  hits=$(printf '%s' "$html" | grep -oiE "$banned" | sort -u | tr '\n' ' ')
  if [ -n "$hits" ]; then echo "FAIL banned words on $p: $hits"; fail=1; else echo "ok   no banned words on $p"; fi
  for u in $(printf '%s' "$html" | grep -oE '(href|src)="[^"#]+"' | sed -E 's/^(href|src)="//; s/"$//' | sort -u); do
    case "$u" in mailto:*) continue;; http*) url="$u";; /*) url="$BASE$u";; *) url="$BASE/$u";; esac
    code=$(curl -s -o /dev/null -w '%{http_code}' -L "$url")
    if [[ "$code" =~ ^(2|3) ]]; then echo "ok   $code $url"; else echo "FAIL $code $url"; fail=1; fi
  done
done
for f in /.git/HEAD /.gitignore /wrangler.jsonc /qa-honesty.sh; do
  code=$(curl -s -o /dev/null -w '%{http_code}' "$BASE$f")
  if [ "$code" = 404 ]; then echo "ok   $f not served"; else echo "FAIL $f served ($code)"; fail=1; fi
done
exit $fail
