# VenueOps

VenueOps is a native 4D desktop application for quoting, operating and settling events across three fictional Bristol venues. Sales, production and finance use one event record; a client change cannot silently overwrite an accepted booking or its issued price.

![Actual 4D Change desk with a failed 140-guest assessment and a viable Dock Hall alternative](site/public/media/change-desk.png)

[Astro showcase](https://miyako.github.io/4d-demo-venueops-ai/) · [Two-page brochure](site/public/documents/venueops-brochure.pdf) · [Operator guide](docs/user-guide.md) · [Domain model and architecture](docs/architecture.md) · [Verification evidence](docs/evidence/README.md)

## Launch and review

Open [`Project/VenueOps.4DProject`](Project/VenueOps.4DProject) in 4D 21.3 LTS (verified on macOS, build 100719). Choose a new data file for a repeatable demonstration. Startup adds 28 synthetic events, six rooms, 18 layouts, inventory, readiness and production records to an empty database. It does not reset on relaunch.

1. Open **Guided demo → Show constraints**. A 90-person conference now needs a 140-person banquet. The current layout seats 82 and the concurrent reservation leaves 105 seats and 100 covers in shared stock.
2. Enter `140|QP1-Banquet|CH-101` and click **Stage variation**. Dock Hall fits; the quote rises £2,705. Confirm **Accept variation** to move the reservation, scale staffing and issue R2 at £8,100.
3. Reprint the [original contract](site/public/documents/contract-r1.pdf), compare [R2](site/public/documents/contract-r2.pdf), or inspect the [production run sheet](site/public/documents/run-sheet.pdf) and [settlement statement](site/public/documents/settlement.pdf). The [operator guide](docs/user-guide.md) gives the exact steps to reach a zero balance and close the event.

Verify 4D compilation, fresh-file acceptance, process restart in interpreted and compiled mode, and native PDFs:

```sh
bash scripts/verify_native.sh \
  "/Applications/4D 21.3 LTS (100719)/tool4d.app/Contents/MacOS/tool4d" \
  /tmp/venueops-review
```

Build and preview the Astro showcase (Node.js 22 or later):

```sh
cd site
npm ci
npm run build && npm run verify
npm run preview
```

Open the displayed host at `/4d-demo-venueops-ai/`. Pull requests build a preview artifact. The configured GitHub Pages environment only deploys `main`; merging the PR triggers publication at the canonical URL.

## Measured build effort

Task window: **1 January 2027, 16:09:11 to 16:19:29 JST** (end exclusive). These are the local `assistant_usage_events` rows for this implementation session only, not the coordinator or work in other repositories. The fixed snapshot ends before the final PR and deployment checks.

| Metric | Measured |
| --- | ---: |
| Elapsed working window, including tool waits | 10m 18s |
| Recorded model-call time, summed | 8m 45.363s |
| Model calls | 65 |
| Input tokens (includes both cache categories) | 5,383,673 |
| Cache read (subset of input) | 4,445,168 |
| Cache write (subset of input) | 111,965 |
| Uncached input | 826,540 |
| Output tokens | 51,555 |

## Boundaries

- This is a single-desktop demonstration, not a shared-server or authenticated approval system. The duty manager label records responsibility; it is not an identity check. It does not perform payment processing or tax accounting.
- The calendar is a chronological availability desk, not a drag-and-drop calendar. Planning supports crew quantities and suppliers, not assignment of individual shifts to a cross-venue staff roster. Rates are built-in GBP demo rates; the proposal is a calculator with AV quantity input rather than a general ad hoc service editor.
- Local-time fixture dates use a 2027 epoch without time-zone or DST conversion. Reference maintenance updates existing records, and new venues/rooms use the catalog seed model. The real desktop captures use synthetic records only; manual end-to-end click automation and Windows execution were not verified.