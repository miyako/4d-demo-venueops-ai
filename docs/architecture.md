# VenueOps design

Lantern House Group sells and operates events at three synthetic venues in Bristol. Sales owns enquiry, quote and acceptance; facilities owns occupancy and accessibility; production owns schedules and technical allocations; catering and staffing leads validate service capacity; finance records incoming funds and close-out. This demo runs in a single trusted desktop workspace; role names describe responsibility, not security privileges.

## Interaction design

Two approaches were considered: a multi-track calendar with draggable bookings and a separate finance workspace, and a production desk with a searchable booking rail and one selected event's constraints, commercial decisions and activity in view. The latter makes the late-change decision legible without allowing a drag operation to bypass a price or readiness gate. Calendar order and buffered interval summaries offer a secondary planning view.

## Model and invariants

| Relationship | Purpose |
| --- | --- |
| Venue → rooms → named layouts | Layout capacities, setup and strike, curfew and accessible access |
| Venue → resource pools | Venue-wide seats, catering covers and shared AV |
| Event → contract revisions | Accepted immutable commercial and room snapshots |
| Revision → line items | Reproduce costed services using issue-time quantities and unit cents |
| Event → occupancy and allocations | One current buffered room reservation and venue-pool demand |
| Event → readiness, milestones, shifts and ledger | Operational checks, ordered run sheet, crew windows and signed ledger entries |
| Event → variations and close-out | Proposed/accepted/rejected history and once-only actuals |

Transactions serialize booking-related changes in the local process. Capacity, accessibility, time and stock are hard gates. Safety and staffing require completion or an explicit supervisor exception with rationale. Intervals are half-open: releasing at 19:00 permits another reservation starting at 19:00. All layout time values are local venue time measured in minutes from 1 Jan 2027; this demo does not model DST offsets. Money is integer pence. Issued contract snapshots deliberately duplicate commercial facts so later catalogue edits cannot rewrite history.

Current booking is separate from a variation. Changing headcount or layout does not alter the booking until explicit acceptance, which rechecks constraints and the underlying revision. Cash, credits and charges remain separate entries. Close-out retains actuals and requires a reconciled ledger. The packaged dataset is synthetic, sealed with a seed marker, and does not reset on ordinary startup.

`VenueRules` owns calculations; `VenueDeskService` owns state transitions; `VenueReference` validates maintenance; `VenuePresentation` builds native form models from persisted queries; `VenueDocuments` renders fixed print forms; `VenueDemo` and `VenueAcceptance` produce and exercise reproducible fixtures. `scripts/build_catalog.py` defines all columns, keys and relation directions; the generated XML is source-controlled. `scripts/build_forms.py` lays out both native forms; the checked-in 4D objects and object methods are what the application actually runs.

## External data

`VenueWeather` uses `4D.HTTPRequest` against the [Open-Meteo Forecast API](https://open-meteo.com/en/docs) with the selected venue's stored coordinates, requesting current 10-metre wind (km/h) and precipitation (mm) in the Europe/London time zone. It validates response shape and nonnegative measures, adds a retrieval timestamp and caches each site for 30 minutes. An expired cached result is marked **Stale cache** if the request fails; with no cache the app shows the service error. The call is manual and advisory. Nothing in confirmation, scheduling, pricing or settlement depends on it. Review the provider's terms before commercial deployment.
