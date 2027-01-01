Function model($kind : Text; $event : cs.EventsEntity; $version : Integer) : Object
	var $rules : cs.VenueRules:=cs.VenueRules.new()
	var $rows : Collection:=[]
	var $report : Object:={reference: $event.code; byline: $event.labelText+"   /   "+$event.clientName; rows: $rows}
	Case of
		: ($kind="Contract")
			var $rev : cs.RevisionsEntity:=$event.revisions.query("revisionNo = :1"; ($version=0) ? $event.revisionNo : $version).first()
			If ($rev=Null)
				return Null
			End if
			$report.title:="Event contract"
			$report.reference:=$rev.code+"   /   ISSUED "+$rev.issueDate
			$report.byline:=$rev.eventLabel+"   /   "+$rev.clientLabel
			$rows.push($rev.venueLabel+"   /   "+$rev.roomLabel; $rev.layoutLabel+"   /   "+String($rev.headcount)+" guests"; $rules.slot($rev.startMin)+" to "+$rules.slot($rev.endMin); ""; "SERVICES / QUANTITY × UNIT PRICE")
			var $line : cs.RateLinesEntity
			For each ($line; $rev.lines.orderBy("ID asc"))
				$rows.push($line.labelText+"    "+String($line.quantity)+" × "+$rules.amount($line.unitCents)+"    "+$rules.amount($line.quantity*$line.unitCents))
			End for each
			$rows.push(""; "PAYMENT SCHEDULE"; "Deposit on acceptance    "+$rules.amount($rev.depositCents); "Interim before doors    "+$rules.amount($rev.interimCents); "Final at settlement    "+$rules.amount($rev.totalCents-$rev.depositCents-$rev.interimCents); ""; "CANCELLATION"; String($rev.cancelFarPct)+"% at least "+String($rev.cancelCutoffDays)+" days before event; "+String($rev.cancelNearPct)+"% inside that window.")
			$report.summary:="Contract total  "+$rules.amount($rev.totalCents)
		: ($kind="Production")
			$report.title:="Production run sheet"
			$rows.push($event.layout.room.labelText+"   /   "+$event.layout.labelText+"   /   "+String($event.headcount)+" guests"; "Room access  "+$rules.slot($event.bufferedStart)+" to "+$rules.slot($event.bufferedEnd); $event.layout.room.soundNote; ""; "CALL TIMES / TEAM AND SUPPLIER")
			var $step : cs.MilestonesEntity
			For each ($step; $event.milestones.orderBy("offsetMin asc"))
				$rows.push($rules.slot($event.startMin+$step.offsetMin)+"   "+$step.labelText; $step.team+"   /   "+$step.supplier)
			End for each
			$rows.push(""; "STAFFING SHIFTS")
			var $shift : cs.ShiftsEntity
			For each ($shift; $event.shifts.orderBy("startOffset asc"))
				$rows.push(String($shift.crew)+" × "+$shift.roleName+"   /   "+$shift.provider; $rules.slot($event.startMin+$shift.startOffset)+" to "+$rules.slot($event.startMin+$shift.endOffset))
			End for each
			$rows.push(""; "RESOURCE HOLD & READINESS")
			var $allocation : cs.AllocationsEntity
			For each ($allocation; $event.allocations.orderBy("code asc"))
				$rows.push($allocation.pool.kind+"   "+String($allocation.quantity))
			End for each
			var $check : cs.ChecksEntity
			For each ($check; $event.checks.orderBy("code asc"))
				$rows.push($check.labelText+"   /   "+$check.state+"   /   "+$check.actor)
			End for each
			$report.summary:=$event.phase+"  /  "+String($event.headcount)+" planned attendees"
		: ($kind="Settlement")
			$report.title:="Settlement statement"
			var $balance : Object:=$rules.balance($event)
			$rows.push("RECONCILIATION"; "Current contract  "+$rules.amount($balance.contract); "Additional charges  "+$rules.amount($balance.charges); "Credits  "+$rules.amount($balance.credits); "Cancellation waiver  "+$rules.amount($balance.waived); "Net receipts  "+$rules.amount($balance.paid); ""; "TRANSACTION REFERENCES")
			var $entry : cs.LedgerEntity
			For each ($entry; $event.ledger.orderBy("ID asc"))
				$rows.push($entry.code+"   "+$entry.kind+"   "+$rules.amount($entry.amountCents)+"   "+$entry.memo)
			End for each
			var $closed : cs.CloseOutsEntity:=$event.closeOuts.first()
			If ($closed#Null)
				$rows.push(""; "POST-EVENT REVIEW"; "Actual attendees "+String($closed.actualHeadcount)+"   /   Supplier score "+String($closed.supplierScore)+"/5"; "Incident: "+$closed.incident; "Equipment: "+$closed.equipmentNote; "Direct cost "+$rules.amount($closed.costCents)+"   /   Margin "+$rules.amount($closed.revenueCents-$closed.costCents))
			End if
			$report.summary:="Outstanding  "+$rules.amount($balance.due)
		Else
			return Null
	End case
	return $report

Function export($kind : Text; $event : cs.EventsEntity; $version : Integer; $target : 4D.File) : Text
	var $report : Object:=This.model($kind; $event; $version)
	If ($report=Null)
		return "No issued document matches this selection."
	End if
	$target.parent.create()
	SET PRINT OPTION(Destination option; 3; $target.platformPath)
	OPEN PRINTING JOB
	var $i; $height : Integer
	var $pages : Integer:=Int(($report.rows.length+20)/21)
	If ($pages<1)
		$pages:=1
	End if
	For ($i; 1; $pages)
		var $page : Object:=OB Copy($report)
		$page.reference:=$report.reference+"   /   "+String($i)+" of "+String($pages)
		$page.body:=$report.rows.slice(($i-1)*21; $i*21).join(Char(13))
		$height:=Print form("VenuePrint"; $page; 0; 702)
		If ($i<$pages)
			PAGE BREAK
		End if
	End for
	CLOSE PRINTING JOB
	If ($target.exists)
		If ($target.size>0)
			return ""
		End if
	End if
	return "Native printing produced no PDF."
