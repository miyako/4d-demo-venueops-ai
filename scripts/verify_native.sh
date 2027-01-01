#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
  printf 'Usage: bash %s /path/to/tool4d /path/to/new-evidence-directory\n' "$0" >&2
  exit 2
fi
engine=$1
mkdir "$2"
out=$(cd "$2" && pwd -P)
root=$(cd "$(dirname "$0")/.." && pwd -P)
project="$root/Project/VenueOps.4DProject"
data="$out/VenueOps.4DD"
mkdir "$out/pdfs"

run() {
  "$engine" --project "$project" --skip-onstartup --opening-mode "${VENUEOPS_MODE:-interpreted}" "$@"
}

run --dataless --startup-method CompileVenueOps --user-param "$out/compile.json"
jq -e '.success and (.errors | length == 0)' "$out/compile.json"
run --data "$data" --create-data --startup-method TestVenueOps --user-param "$out/acceptance.json" >"$out/4d.log" 2>&1
jq -e '.success and (.checks | length >= 20)' "$out/acceptance.json"
run --data "$data" --startup-method ReopenVenueOps --user-param "$out/reopen.json"
jq -e '.success and (.checks | length == 3)' "$out/reopen.json"
VENUEOPS_MODE=compiled run --data "$data" --startup-method ReopenVenueOps --user-param "$out/reopen-compiled.json"
jq -e '.success and (.checks | length == 3)' "$out/reopen-compiled.json"
run --data "$data" --startup-method ExportVenueOps --user-param "$out/pdfs/"
jq -e '.success and (.checks | length == 4)' "$out/pdfs/pdfs.json"
for name in contract-r1 contract-r2 run-sheet settlement; do
  pdftotext -layout "$out/pdfs/$name.pdf" "$out/pdfs/$name.txt"
done
grep -F 'Contract total £5395.00' "$out/pdfs/contract-r1.txt"
grep -F 'Contract total £8100.00' "$out/pdfs/contract-r2.txt"
grep -F '140 planned attendees' "$out/pdfs/run-sheet.txt"
grep -F 'Outstanding £0.00' "$out/pdfs/settlement.txt"
grep -F 'Margin £3350.00' "$out/pdfs/settlement.txt"
run --data "$data" --startup-method WeatherVenueOps --user-param "$out/weather.json"
jq -e '.status == "Live" or .status == "Cached" or .status == "Stale cache" or .status == "Unavailable"' "$out/weather.json"
