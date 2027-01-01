property rules : cs.VenueRules

Class constructor
	This.rules:=cs.VenueRules.new()

Function put($table : Text; $values : Object) : Object
	var $entity : Object:=ds[$table].new()
	var $key : Text
	For each ($key; OB Keys($values))
		$entity[$key]:=$values[$key]
	End for each
	If ($entity.save().success)
		return $entity
	End if
	return Null

Function audit($eventID : Integer; $key : Text; $note : Text) : Boolean
	return This.put("Audit"; {code: $key; eventID: $eventID; labelText: $note; dateText: String(Current date; ISO Date)})#Null

Function ready($event : cs.EventsEntity) : Boolean
	return ($event.checks.length>=3) && ($event.checks.query("state != :1 and state != :2"; "Done"; "Exception").length=0)

Function createEnquiry($event : Object) : Text
	If (($event.labelText="") || ($event.clientName="") || ($event.headcount<1) || ($event.endMin<=$event.startMin) || ($event.budgetCents<0) || ($event.avUnits<0) || (ds.Layouts.get($event.layoutID)=Null))
		return "Enter a name, client, positive attendance and a valid time and layout."
	End if
	If ($event.code="")
		$event.code:="VO-"+Generate UUID
	End if
	$event.phase:="Enquiry"
	ds.startTransaction()
	var $record : Object:=This.put("Events"; $event)
	var $ok : Boolean:=$record#Null
	If ($ok)
		var $label : Text
		For each ($label; ["Safety"; "Staffing"; "Resources"])
			If (This.put("Checks"; {code: $event.code+"-"+$label; eventID: $record.ID; labelText: $label; state: "Pending"})=Null)
				$ok:=False
			End if
		End for each
		$ok:=This.audit($record.ID; $event.code+"-enquiry"; "Enquiry registered") && $ok
	End if
	If ($ok)
		ds.validateTransaction()
		return ""
	End if
	ds.cancelTransaction()
	return "Enquiry not saved; no partial records were kept."

Function check($checkID : Integer; $state : Text; $actor : Text; $note : Text) : Text
	var $item : cs.ChecksEntity:=ds.Checks.get($checkID)
	If (($item=Null) || ($actor=""))
		return "Choose a check and identify its owner."
	End if
	If (($item.eventRecord.phase="Closed") || ($item.eventRecord.phase="Cancelled"))
		return "Checks are locked after cancellation or close-out."
	End if
	If (($state#"Done") && (($state#"Exception") || ($item.labelText="Resources") || ($actor#"Duty manager") || ($note="")))
		return "An exception requires the duty manager and a rationale; resource feasibility cannot be waived."
	End if
	ds.startTransaction()
	$item.state:=$state
	$item.actor:=$actor
	$item.noteText:=$note
	If ($item.save().success && This.audit($item.eventID; Generate UUID; $item.labelText+": "+$state+" / "+$actor+" / "+$note))
		ds.validateTransaction()
		return ""
	End if
	ds.cancelTransaction()
	return "Readiness change could not be saved."

Function propose($eventID : Integer) : Text
	var $event : cs.EventsEntity:=ds.Events.get($eventID)
	If ($event=Null)
		return "No event is selected."
	End if
	If ($event.phase="Proposal")
		return ""
	End if
	If ($event.phase#"Enquiry")
		return "Only an enquiry can become a proposal."
	End if
	$event.phase:="Proposal"
	If ($event.save().success)
		return ""
	End if
	return "Proposal could not be saved."

Function stage($eventID : Integer; $layoutID : Integer; $headcount : Integer; $key : Text) : Text
	var $event : cs.EventsEntity:=ds.Events.get($eventID)
	var $layout : cs.LayoutsEntity:=ds.Layouts.get($layoutID)
	If (($event=Null) || ($layout=Null) || ($key="") || ($headcount<1))
		return "Choose an event, layout and positive headcount."
	End if
	If ($event.phase#"Confirmed")
		return "Only a confirmed event can be varied."
	End if
	var $prior : cs.VariationsEntity:=ds.Variations.query("code = :1"; $key).first()
	If ($prior#Null)
		If (($prior.eventID=$eventID) && ($prior.desiredLayoutID=$layoutID) && ($prior.headcount=$headcount) && ($prior.baseRevision=$event.revisionNo))
			return ""
		End if
		return "This change reference is already in use."
	End if
	var $fit : Object:=This.rules.fit($event; $layout; $headcount)
	If (Not($fit.ok))
		return $fit.issues.join(" ")
	End if
	var $old : cs.RevisionsEntity:=$event.revisions.query("revisionNo = :1"; $event.revisionNo).first()
	var $quote : Object:=This.rules.quote($layout; $headcount; $event.avUnits)
	If (This.put("Variations"; {code: $key; eventID: $eventID; baseRevision: $event.revisionNo; desiredLayoutID: $layoutID; headcount: $headcount; phase: "Pending"; deltaCents: $quote.total-$old.totalCents})=Null)
		return "Variation not saved."
	End if
	return ""

Function issue($eventID : Integer; $variationCode : Text) : Text
	If (Semaphore("VenueOps-booking-writer"))
		return "Another booking is being saved. Retry in a moment."
	End if
	var $message : Text
	Try
		$message:=This.issueLocked($eventID; $variationCode)
	Catch
		$message:="Booking could not be saved: "+Last errors.first().message
		If (Transaction level>0)
			ds.cancelTransaction()
		End if
	End try
	CLEAR SEMAPHORE("VenueOps-booking-writer")
	return $message

Function rejectVariation($eventID : Integer; $key : Text) : Text
	var $change : cs.VariationsEntity:=ds.Variations.query("code = :1 and eventID = :2"; $key; $eventID).first()
	If ($change=Null)
		return "Variation not found."
	End if
	If ($change.phase="Rejected")
		return ""
	End if
	If ($change.phase#"Pending")
		return "Only a pending variation can be rejected."
	End if
	ds.startTransaction()
	$change.phase:="Rejected"
	If ($change.save().success && This.audit($eventID; $key+"-rejected"; "Rejected variation "+$key))
		ds.validateTransaction()
		return ""
	End if
	ds.cancelTransaction()
	return "Rejection was not saved."

Function shift($event : cs.EventsEntity; $ref : Text; $role : Text; $start : Integer; $end : Integer; $crew : Integer; $provider : Text) : Text
	If (($ref="") || ($role="") || ($provider="") || ($end<=$start) || ($crew<1))
		return "Enter a reference, role, increasing offsets, positive crew count and provider."
	End if
	If (($event.phase="Cancelled") || ($event.phase="Closed"))
		return "The staffing plan is locked for a terminal event."
	End if
	If (($start<-$event.layout.setupMin) || ($end>($event.endMin-$event.startMin+$event.layout.strikeMin)))
		return "Shift falls outside the buffered site-access window."
	End if
	var $code : Text:=$event.code+"-"+$ref
	var $shift : cs.ShiftsEntity:=ds.Shifts.query("code = :1"; $code).first()
	If ($shift=Null)
		$shift:=ds.Shifts.new()
		$shift.code:=$code
		$shift.eventID:=$event.ID
	End if
	ds.startTransaction()
	$shift.roleName:=$role
	$shift.startOffset:=$start
	$shift.endOffset:=$end
	$shift.crew:=$crew
	$shift.provider:=$provider
	If ($shift.save().success && This.audit($event.ID; Generate UUID; "Staffing shift saved: "+$ref))
		ds.validateTransaction()
		return ""
	End if
	ds.cancelTransaction()
	return "Staffing update was not saved."

Function issueLocked($eventID : Integer; $variationCode : Text) : Text
	var $event : cs.EventsEntity:=ds.Events.get($eventID)
	If ($event=Null)
		return "No event is selected."
	End if
	var $headcount : Integer:=$event.headcount
	var $layout : cs.LayoutsEntity:=$event.layout
	var $change : cs.VariationsEntity
	If ($variationCode="")
		If ($event.phase="Confirmed")
			return ""
		End if
		If ($event.phase#"Proposal")
			return "Build a proposal first."
		End if
	Else
		$change:=ds.Variations.query("code = :1 and eventID = :2"; $variationCode; $eventID).first()
		If ($change=Null)
			return "Variation not found."
		End if
		If ($change.phase="Accepted")
			return ""
		End if
		If (($event.phase#"Confirmed") || ($change.phase#"Pending") || ($change.baseRevision#$event.revisionNo))
			return "This variation is stale or not pending."
		End if
		$headcount:=$change.headcount
		$layout:=$change.desiredLayout
	End if
	If (Not(This.ready($event)))
		return "Clear the safety, staffing and resource readiness gates before accepting."
	End if
	var $fit : Object:=This.rules.fit($event; $layout; $headcount)
	If (Not($fit.ok))
		return $fit.issues.join(" ")
	End if
	var $quote : Object:=This.rules.quote($layout; $headcount; $event.avUnits)
	var $existingShift : cs.ShiftsEntity
	For each ($existingShift; $event.shifts)
		If ($existingShift.code#($event.code+"-FOH"))
			If (($existingShift.startOffset<-$layout.setupMin) || ($existingShift.endOffset>($event.endMin-$event.startMin+$layout.strikeMin)))
				return "Move the "+$existingShift.roleName+" shift inside the proposed site-access window before accepting."
			End if
		End if
	End for each
	var $crewStart : Integer:=($layout.setupMin<30) ? -$layout.setupMin : -30
	var $crewEnd : Integer:=$event.endMin-$event.startMin+(($layout.strikeMin<20) ? $layout.strikeMin : 20)
	var $version : Integer:=$event.revisionNo+1
	var $key : Text:=$event.code+"-R"+String($version)
	var $room : cs.RoomsEntity:=$layout.room
	var $issued : Text:=String(Current date; ISO Date)
	If ($change#Null)
		var $previous : cs.RevisionsEntity:=$event.revisions.query("revisionNo = :1"; $event.revisionNo).first()
		If (($quote.total-$previous.totalCents)#$change.deltaCents)
			return "The price changed since staging; prepare a new variation."
		End if
	End if
	ds.startTransaction()
	var $rev : Object:=This.put("Revisions"; {code: $key; eventID: $eventID; revisionNo: $version; venueLabel: $room.venue.labelText; roomLabel: $room.labelText; layoutLabel: $layout.labelText; eventLabel: $event.labelText; clientLabel: $event.clientName; headcount: $headcount; startMin: $event.startMin; endMin: $event.endMin; totalCents: $quote.total; depositCents: $quote.deposit; interimCents: $quote.interim; cancelNearPct: 75; cancelFarPct: 25; cancelCutoffDays: 14; issueDate: $issued})
	var $ok : Boolean:=$rev#Null
	If ($ok)
		var $line : Object
		var $i : Integer
		For each ($line; $quote.lines)
			$i:=$i+1
			If (This.put("RateLines"; {code: $key+"-"+String($i); revisionID: $rev.ID; labelText: $line.labelText; quantity: $line.quantity; unitCents: $line.unitCents})=Null)
				$ok:=False
			End if
		End for each
		$ok:=This.reserve($event; $layout; $headcount; $fit) && $ok
		$event.headcount:=$headcount
		$event.layoutID:=$layout.ID
		$event.phase:="Confirmed"
		$event.revisionNo:=$version
		$ok:=$event.save().success && $ok
		$ok:=(This.shift($event; "FOH"; "Front of house"; $crewStart; $crewEnd; Int(($headcount+29)/30); "Lantern duty crew")="") && $ok
		If ($change#Null)
			$change.phase:="Accepted"
			$change.acceptedDate:=$issued
			$ok:=$change.save().success && $ok
		End if
		$ok:=This.audit($eventID; $key; "Issued contract revision "+String($version)) && $ok
	End if
	If ($ok)
		ds.validateTransaction()
		return ""
	End if
	ds.cancelTransaction()
	return "Could not issue the revision. No booking or financial changes were kept."

Function reserve($event : cs.EventsEntity; $layout : cs.LayoutsEntity; $headcount : Integer; $fit : Object) : Boolean
	If (Not(This.release($event)))
		return False
	End if
	If (This.put("Bookings"; {code: $event.code; eventID: $event.ID; roomID: $layout.roomID; holdStart: $fit.holdStart; holdEnd: $fit.holdEnd})=Null)
		return False
	End if
	var $pool : cs.PoolsEntity
	For each ($pool; $layout.room.venue.pools)
		If (This.put("Allocations"; {code: $event.code+"-"+$pool.kind; eventID: $event.ID; poolID: $pool.ID; quantity: This.rules.demand($pool.kind; $headcount; $event.avUnits); holdStart: $fit.holdStart; holdEnd: $fit.holdEnd})=Null)
			return False
		End if
	End for each
	return True

Function release($event : cs.EventsEntity) : Boolean
	var $book : cs.BookingsEntity
	var $allocation : cs.AllocationsEntity
	For each ($book; $event.bookings)
		If (Not($book.drop().success))
			return False
		End if
	End for each
	For each ($allocation; $event.allocations)
		If (Not($allocation.drop().success))
			return False
		End if
	End for each
	return True

Function post($eventID : Integer; $key : Text; $kind : Text; $amount : Integer; $memo : Text) : Text
	var $event : cs.EventsEntity:=ds.Events.get($eventID)
	If (($event=Null) || ($key="") || ($amount<1) || ($memo="") || (["Payment"; "Refund"; "Charge"; "Credit"].indexOf($kind)<0))
		return "Enter a reference, ledger type, positive amount and memo."
	End if
	var $prior : cs.LedgerEntity:=ds.Ledger.query("code = :1"; $key).first()
	If ($prior#Null)
		If (($prior.eventID=$eventID) && ($prior.kind=$kind) && ($prior.amountCents=$amount) && ($prior.memo=$memo))
			return ""
		End if
		return "Ledger reference already used for different details."
	End if
	If (($event.phase#"Confirmed") && ($event.phase#"Cancelled"))
		return "An active or cancelled contract is required."
	End if
	If (($kind="Refund") && ($amount>This.rules.balance($event).paid))
		return "Refund exceeds collected funds."
	End if
	If (This.put("Ledger"; {code: $key; eventID: $eventID; kind: $kind; amountCents: $amount; dateText: String(Current date; ISO Date); memo: $memo})=Null)
		return "Ledger entry not saved."
	End if
	return ""

Function cancelEvent($eventID : Integer; $day : Integer) : Text
	var $event : cs.EventsEntity:=ds.Events.get($eventID)
	If ($event=Null)
		return "No event is selected."
	End if
	If ($event.phase="Cancelled")
		return ""
	End if
	If (($event.phase#"Confirmed") || ($day<0) || ($day>Int($event.startMin/1440)))
		return "Use a cancellation date on or before the confirmed event."
	End if
	var $rev : cs.RevisionsEntity:=$event.revisions.query("revisionNo = :1"; $event.revisionNo).first()
	var $fee : Integer:=This.rules.cancellation($rev; $day)
	ds.startTransaction()
	var $ok : Boolean:=This.release($event)
	$event.phase:="Cancelled"
	$ok:=$event.save().success && $ok
	$ok:=(This.put("Ledger"; {code: $event.code+"-cancel"; eventID: $eventID; kind: "Cancellation"; amountCents: $rev.totalCents-$fee; dateText: String(!2027-01-01!+$day; ISO Date); memo: "Contract value waived; retained fee "+This.rules.amount($fee)})#Null) && $ok
	$ok:=This.audit($eventID; $event.code+"-cancel"; "Cancelled at a retained fee of "+This.rules.amount($fee)) && $ok
	If ($ok)
		ds.validateTransaction()
		return ""
	End if
	ds.cancelTransaction()
	return "Cancellation failed; no changes kept."

Function closeEvent($eventID : Integer; $day : Integer; $actual : Integer; $cost : Integer; $incident : Text; $equipment : Text; $score : Integer) : Text
	var $event : cs.EventsEntity:=ds.Events.get($eventID)
	If ($event=Null)
		return "No event is selected."
	End if
	If (($event.phase#"Confirmed") || ($day<Int($event.endMin/1440)) || ($actual<0) || ($cost<0) || ($score<1) || ($score>5) || ($incident="") || ($equipment=""))
		return "Close-out requires a completed event, actuals, cost, incident and equipment notes, and a supplier score (1-5)."
	End if
	var $ledger : Object:=This.rules.balance($event)
	If ($ledger.due#0)
		return "Reconcile the outstanding "+This.rules.amount($ledger.due)+" before closing."
	End if
	If ($event.variations.query("phase = :1 and baseRevision = :2"; "Pending"; $event.revisionNo).length>0)
		return "Resolve active pending variations before closing."
	End if
	ds.startTransaction()
	var $ok : Boolean:=This.put("CloseOuts"; {code: $event.code; eventID: $eventID; actualHeadcount: $actual; costCents: $cost; revenueCents: $ledger.net; incident: $incident; equipmentNote: $equipment; supplierScore: $score})#Null
	$event.phase:="Closed"
	$ok:=$event.save().success && $ok
	$ok:=This.audit($eventID; $event.code+"-closed"; "Close-out recorded") && $ok
	If ($ok)
		ds.validateTransaction()
		return ""
	End if
	ds.cancelTransaction()
	return "Close-out was rolled back."
