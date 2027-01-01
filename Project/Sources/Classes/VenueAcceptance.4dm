property checks : Collection

Class constructor
	This.checks:=[]

Function check($label : Text; $ok : Boolean; $detail : Text)
	This.checks.push({test: $label; pass: $ok; detail: $detail})

Function run() : Object
	var $s : cs.VenueDeskService:=cs.VenueDeskService.new()
	var $r : cs.VenueRules:=$s.rules
	var $seed : Text:=cs.VenueDemo.new().seed()
	This.check("Fresh synthetic dataset"; ($seed="") && (ds.Events.all().length=28) && (ds.Venues.all().length=3) && (ds.Layouts.all().length=18); $seed)
	If ($seed#"")
		return This.result()
	End if
	This.check("Idempotent seed"; (cs.VenueDemo.new().seed()="") && (ds.Events.all().length=28); "")
	var $focus : cs.EventsEntity:=ds.Events.query("code = :1"; "VO-101").first()
	var $id : Integer:=$focus.ID
	var $old : cs.RevisionsEntity:=$focus.revisions.first()
	This.check("Accepted proposal snapshots price and issue terms"; ($old.totalCents=539500) && ($old.headcount=90) && ($old.lines.length=6) && ($old.depositCents=161850) && ($old.interimCents=215800); String($old.totalCents))
	var $bad : cs.LayoutsEntity:=ds.Layouts.query("code = :1"; "LH1-Banquet").first()
	var $dock : cs.LayoutsEntity:=ds.Layouts.query("code = :1"; "QP1-Banquet").first()
	var $fit : Object:=$r.fit($focus; $bad; 140)
	var $problems : Text:=$fit.issues.join(" ")
	This.check("Layout, seating and catering fail independently"; (Not($fit.ok)) && (Position("Layout seats 82"; $problems)>0) && (Position("Seating needs 140; only 105"; $problems)>0) && (Position("Catering needs 140; only 100"; $problems)>0); $problems)
	var $alternatives : Collection:=$r.alternatives($focus; "Banquet"; 140)
	This.check("Alternative respects the requested layout"; ($alternatives.length=1) && ($alternatives[0].id=$dock.ID); JSON Stringify($alternatives))
	var $late : cs.EventsEntity:=ds.Events.query("code = :1"; "VO-103").first()
	var $overlap : Object:=$r.fit($late; $late.layout; $late.headcount)
	This.check("Room overlap caused only by setup buffer"; ($late.startMin>$focus.endMin) && (Position("Room overlap"; $overlap.issues.join(" "))>0); $overlap.issues.join(" "))
	var $edge : Object:={ID: $late.ID; startMin: $focus.bufferedEnd+60; endMin: $focus.bufferedEnd+120; avUnits: 1; accessNeeded: True}
	This.check("Back-to-back buffered holds are permitted"; $r.fit($edge; $late.layout; 30).ok; "")
	This.check("Failed variant does not persist"; ($s.stage($id; $bad.ID; 140; "CH-BLOCKED")#"") && (ds.Variations.query("code = :1"; "CH-BLOCKED").length=0); "")
	This.check("Valid variation stages without changing booking"; ($s.stage($id; $dock.ID; 140; "CH-101")="") && (ds.Events.get($id).headcount=90) && (ds.Events.get($id).bookings.first().roomID=$bad.roomID); "")
	var $change : cs.VariationsEntity:=ds.Variations.query("code = :1"; "CH-101").first()
	This.check("Variation price is the full recalculation delta"; ($change#Null) && ($change.deltaCents=270500); String($change.deltaCents))
	var $collision : Object:=$s.put("Audit"; {code: "VO-101-R2"; eventID: $id; labelText: "Simulated unique constraint conflict"})
	var $failed : Text:=$s.issue($id; "CH-101")
	var $unchanged : cs.EventsEntity:=ds.Events.get($id)
	This.check("Late write failure rolls back reservation, allocations, revision and acceptance"; ($failed#"") && ($unchanged.headcount=90) && ($unchanged.revisions.length=1) && ($unchanged.bookings.first().roomID=$bad.roomID) && ($unchanged.allocations.query("quantity = :1"; 90).length=2) && (ds.Variations.get($change.ID).phase="Pending"); $failed)
	This.check("Rollback fixture removed"; $collision.drop().success; "")
	var $issued : Text:=$s.issue($id; "CH-101")
	$focus:=ds.Events.get($id)
	This.check("Acceptance atomically moves the room and resources"; ($issued="") && ($focus.headcount=140) && ($focus.layoutID=$dock.ID) && ($focus.bookings.length=1) && ($focus.bookings.first().roomID=$dock.roomID) && ($focus.allocations.query("quantity = :1"; 140).length=2); $issued)
	This.check("Staffing plan scales with the accepted attendance"; ($focus.shifts.first().crew=5) && ($s.shift($focus; "BAD"; "Technician"; -90; 15; 1; "Signal Audio")#""); "")
	var $reference : cs.VenueReference:=cs.VenueReference.new()
	This.check("Pool and layout maintenance protects active holds"; ($reference.save(["Pool"; "QP-Seating"; "1"])#"") && ($reference.save(["Layout"; "QP1-Banquet"; "100"; "80"; "60"])#"") && ($reference.save(["Pool"; "LH-AV"; "7"])=""); "")
	This.check("Acceptance replay does not issue another revision"; ($s.issue($id; "CH-101")="") && (ds.Events.get($id).revisions.length=2); "")
	var $draft : Text:=$s.stage($id; $dock.ID; 139; "CH-REJECT")
	var $rejected : Text:=$s.rejectVariation($id; "CH-REJECT")
	This.check("Rejected variations cannot change the accepted booking"; ($draft="") && ($rejected="") && ($s.issue($id; "CH-REJECT")#"") && (ds.Events.get($id).headcount=140); $rejected)
	var $documents : cs.VenueDocuments:=cs.VenueDocuments.new()
	var $original : Object:=$documents.model("Contract"; $focus; 1)
	var $revised : Object:=$documents.model("Contract"; $focus; 2)
	This.check("Original and revised document totals remain reproducible"; ($original.summary="Contract total  £5395.00") && ($revised.summary="Contract total  £8100.00"); $original.summary+" / "+$revised.summary)
	var $write : Text:=$s.post($id; "DAMAGE-101"; "Charge"; 25000; "Additional strike and damage")
	This.check("Charges and credits are separate ledger entries"; ($write="") && ($s.post($id; "CREDIT-101"; "Credit"; 5000; "Client credit")="") && ($r.balance($focus).due=668150); String($r.balance($focus).due))
	This.check("Close-out refuses an unsettled balance"; $s.closeEvent($id; 16; 136; 495000; "None"; "One returned cable"; 4)#""; "")
	var $final : Text:=$s.post($id; "FINAL-101"; "Payment"; 668150; "Final settlement")
	var $replay : Text:=$s.post($id; "FINAL-101"; "Payment"; 668150; "Final settlement")
	var $mismatch : Text:=$s.post($id; "FINAL-101"; "Payment"; 668151; "Final settlement")
	var $due : Integer:=$r.balance(ds.Events.get($id)).due
	This.check("Settlement posting is idempotent by reference"; ($final="") && ($replay="") && ($mismatch#"") && ($due=0); "Initial: "+$final+" / Replay: "+$replay+" / Changed: "+$mismatch+" / Due: "+String($due))
	This.check("Reconciled close-out records actual attendance and cost"; ($s.closeEvent($id; 16; 136; 495000; "None"; "One returned cable"; 4)="") && (ds.Events.get($id).closeOuts.first().revenueCents=830000); "")
	var $cancel : cs.EventsEntity:=ds.Events.query("code = :1"; "VO-104").first()
	var $terms : cs.RevisionsEntity:=$cancel.revisions.first()
	This.check("Cancellation tier boundary comes from the issued terms"; ($r.cancellation($terms; 2)=Int($terms.totalCents/4)) && ($r.cancellation($terms; 3)=Int($terms.totalCents*3/4)); "")
	This.check("Cancellation releases room and preserves the retained fee"; ($s.cancelEvent($cancel.ID; 15)="") && (ds.Events.get($cancel.ID).bookings.length=0) && ($r.balance($cancel).due=$r.cancellation($terms; 15)); "")
	var $lead : cs.EventsEntity:=ds.Events.query("phase = :1"; "Enquiry").first()
	This.check("Readiness gates reject unsigned proposal"; ($s.propose($lead.ID)="") && (Position("readiness"; $s.issue($lead.ID; ""))>0); "")
	var $weather : cs.VenueWeather:=cs.VenueWeather.new()
	var $good : Object:=$weather.parse({current: {time: "2027-01-01T09:00"; wind_speed_10m: 12.3; precipitation: 0}})
	This.check("Weather parser validates payload and provenance"; ($good#Null) && ($good.wind=12.3) && ($good.source="Open-Meteo") && ($weather.parse({current: {time: "2027-01-01T09:00"; wind_speed_10m: "12"; precipitation: 0}})=Null); "")
	return This.result()

Function result() : Object
	return {success: This.checks.query("pass = :1"; False).length=0; checks: This.checks}
