## 12. VenueOps --- multi-site event venue operations

**Business:** Lantern House Group operates three event venues used for
conferences, weddings, performances, and community events. Sales staff
quote events, operations teams reserve rooms and equipment, and finance
needs accurate deposits, changes, and final settlement.

**Product objective:** Build a venue operations application that turns
an enquiry into a feasible, costed, staffed, and documented event.

**Core users:** Venue sales coordinator, event producer, facilities
manager, catering lead, technical manager, finance administrator.

**Principal workflows:** 1. Maintain venues, rooms, capacities by
layout, accessibility, noise restrictions, curfews, technical inventory,
and setup/teardown buffers. 2. Register enquiries with event type,
expected attendance, preferred dates, budget, and client requirements.
3. Check date and room availability, including setup/teardown time and
shared resources. 4. Build event proposals with room hire, catering,
staffing, equipment, cleaning, security, and optional services. 5.
Convert an accepted proposal into a versioned event contract and payment
schedule. 6. Create an event plan with room layouts, equipment
allocations, staffing shifts, suppliers, run sheet, and safety tasks. 7.
Track client changes and calculate their effect on price, resource
demand, and operational readiness. 8. Record deposits, interim payments,
additional charges, damage, cancellations, and final settlement. 9.
Complete a post-event close-out with actual attendance, incidents,
equipment issues, supplier performance, and final margin.

**Rules the application must enforce:** - Rooms and shared equipment
cannot be double-booked, including setup and teardown buffers. -
Capacity depends on the selected room layout, not just the room's
nominal maximum. - A proposal cannot be confirmed unless mandatory
safety, staffing, and resource checks pass or an authorised exception is
recorded. - Contract revisions are versioned; the issued version remains
reproducible. - Cancellation charges derive from the contract terms and
cancellation date. - Final settlement reconciles contract value,
approved variations, payments, credits, and additional charges.

**Key screens and outputs:** Enquiry pipeline; venue calendar; room
layout/capacity planner; proposal builder; event readiness board;
staffing and equipment planner; run sheet; contract and change log;
payment ledger; event close-out and margin report.

**Demonstration scenario:** A client increases attendance and requests a
different room layout shortly before an event. The application
recalculates capacity, identifies insufficient seating and catering
resources, proposes a room change, reprices the variation, and requires
acceptance before updating the event plan.

**Acceptance evidence:** Room/resource overlap; layout capacity; setup
buffers; proposal-to-contract snapshot; variation pricing; cancellation
terms; payment reconciliation; readiness gates; event close-out; restart
persistence.
