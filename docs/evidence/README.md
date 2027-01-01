# Verification records

Run the native suite on macOS with 4D 21.3 LTS (build 100719), `jq` and Poppler's `pdftotext`:

```sh
TOOL4D="/Applications/4D 21.3 LTS (100719)/tool4d.app/Contents/MacOS/tool4d"
bash scripts/verify_native.sh "$TOOL4D" /tmp/venueops-review
```

The output directory must not exist. The script compiles in interpreted mode, creates and writes a disposable data file, closes `tool4d`, checks persistence in separate interpreted and compiled processes, exports the native PDF forms, independently checks their extracted text, and tries Open-Meteo. A weather outage does not fail the deterministic business tests.

| Evidence | What it checks |
| --- | --- |
| [Compile](compile.json) | Actual 4D `Compile project()` result |
| [Acceptance](acceptance.json) | Layout and shared stock rules, buffered room conflicts, gates, revisions, forced transaction rollback, payments, cancellation, close-out and input validation |
| [Reopen](reopen.json), [compiled reopen](reopen-compiled.json) | Accepted room and attendance, original contract lines, reconciled balance, close-out and cancellation survive process restart |
| [PDF export](pdfs.json) | Four files from three native print document types |
| [Live weather response](weather-live.json), [cache reuse](weather.json) | Native live request and a later run reusing the fetched observation; separate from deterministic parser tests |
| [Change desk](../../site/public/media/change-desk.png), [calendar](../../site/public/media/venue-calendar.png), [settlement desk](../../site/public/media/settlement-desk.png) | Actual 4D GUI windows opened on synthetic data, isolated by native window ID |

The screenshots boot the normal native form with a route and filter against a fresh demo database and the closed acceptance database. They are not illustrations and are not evidence of scripted GUI clicks. The suite exercises the same domain services headlessly. The site artwork is a separate generated editorial illustration. `scripts/capture_desk.py` documents the window-only capture path; it requires macOS Screen Recording permission.
