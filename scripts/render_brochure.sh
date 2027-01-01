#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd -P)
chrome=${1:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}
profile=$(mktemp -d)
trap 'rmdir "$profile" 2>/dev/null || true' EXIT
mkdir -p "$root/site/public/documents"
"$chrome" --headless --disable-gpu --no-first-run --no-pdf-header-footer \
  --user-data-dir="$profile" --print-to-pdf="$root/site/public/documents/venueops-brochure.pdf" \
  "file://$root/site/brochure.html"
