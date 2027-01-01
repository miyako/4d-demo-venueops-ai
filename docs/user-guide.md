# VenueOps operator guide

## Open the desktop app

Open `Project/VenueOps.4DProject` in 4D 21.3 or later. Choose or create the data file when prompted. The demo populates only an empty data file and never replaces existing records on launch. To repeat the scenario, create a different data file; do not delete a file containing your work.

The left rail opens native workspaces. **Find** searches reference, event name, client, type, state and site using persisted ORDA records. Clear the field and click **Find** to remove the filter. **Pin filter** restores it at the next launch. **Appearance** cycles Light, Dark and System. Preferences and the weather cache are stored in 4D's user preferences folder, not in the business database.

## Guided change: Harbour Design Summit

1. Open **Guided demo → Show constraints**. This selects `VO-101` and fills `140|LH1-Banquet|CH-101`. The existing Glass Room seats 82 in banquet layout. The concurrent Harbour Futures reservation leaves 105 shared seats and 100 catering covers available. The rewrite is blocked; the 90-guest booking and R1 have not moved.
2. Change the input to `140|QP1-Banquet|CH-101`, then select **Stage variation**. The 165-seat Dock Hall fits. Read the pending £2,705 difference and verify the desktop still shows 90 guests and R1.
3. Select **Accept variation**, then confirm that the client accepted. The desk now shows 140 guests, R2 and £8,100. Production shows the new room and a five-person front-of-house shift. To reject a pending change instead, enter `Reject|CH-101` and select **Stage variation**.
4. Open **Contract & ledger**. Enter `1` and select **Contract PDF** to reprint the original snapshot; clear the field for the latest. **Production plan → Run sheet PDF** and **Contract & ledger → Settlement PDF** create the other two documents. Files go to `Documents/VenueOps PDFs`.
5. To walk through the sample settlement, run the four commands below in order with **Post / close**. The opening deposit of £1,618.50 is already in the demo. After final settlement the balance is zero; close-out records £3,350 margin and 136 attendees.

```text
Charge|DAMAGE-101|25000|Additional strike and damage
Credit|CREDIT-101|5000|Client credit
Payment|FINAL-101|668150|Final settlement
Close|16|136|495000|None|One returned cable|4
```

## Other operations

| Workspace | Action and input |
| --- | --- |
| Enquiry pipeline | **New enquiry:** `name\|client\|kind\|guests\|layout-code\|day-index\|start-minute\|end-minute\|budget-pence\|notes\|AV-units`. Last three values optional. **Build proposal** shows estimated services and cost; **Issue contract** also requires recorded client acceptance, readiness and available room/stock. |
| Venue calendar | Select `VO-103` and click **Check fit** on fresh demo data: although its guest window starts after `VO-101`, its setup overlaps the earlier strike. **Live weather** shows advisory current conditions, not the forecast for the selected event date. |
| Production plan | **Set check:** `Safety\|Done\|Name\|Verified`. Use `Staffing` or `Resources` for the other checks. To record a safety/staffing exception use `Safety\|Exception\|Duty manager\|reason`. **Save shift:** `TECH\|Technician\|-30\|120\|2\|Signal Audio`. The `FOH` shift is generated from accepted attendance. |
| Contract & ledger | **Post / close:** `Payment\|unique-ref\|positive-pence\|memo`. Types: `Payment`, `Charge`, `Credit`, `Refund`. **Cancel:** `Cancel\|day-index`; the app asks for confirmation, releases the reservation and posts the value waived under the issued terms. |
| Rooms & stock | **Save reference:** `Venue\|LH\|Lantern House\|Bristol, UK`, `Room\|LH1\|1380\|Yes\|No amplified sound after 21:00\|150000`, `Layout\|LH1-Banquet\|82\|75\|45`, or `Pool\|LH-AV\|7`. Reductions that could invalidate active reservations are blocked. |

Day index is zero-based from 1 January 2027 (for example, `15` is 16 January). A minute value is minutes since local midnight (`840` is 14:00). A shift offset is relative to doors opening. Money input is positive integer pence except where zero is permitted. For example, `80000` is £800.00. Use a fresh data file for independent demonstrations.
