Function amount($cents : Integer) : Text
	var $pence : Integer:=Abs($cents)
	var $minor : Text:=String(Mod($pence; 100))
	If (Length($minor)=1)
		$minor:="0"+$minor
	End if
	return (($cents<0) ? "-£" : "£")+String(Int($pence/100))+"."+$minor

Function slot($minute : Integer) : Text
	var $day : Date:=!2027-01-01!+Int($minute/1440)
	var $hour : Integer:=Int(Mod($minute; 1440)/60)
	var $min : Integer:=Mod($minute; 60)
	return String($day; ISO Date)+" "+(($hour<10) ? "0" : "")+String($hour)+":"+(($min<10) ? "0" : "")+String($min)

Function quote($layout : Object; $headcount : Integer; $av : Integer) : Object
	var $lines : Collection:=[{labelText: "Room hire"; quantity: 1; unitCents: $layout.room.hireCents}; {labelText: "Catering covers"; quantity: $headcount; unitCents: 3400}; {labelText: "Floor staffing"; quantity: Int(($headcount+29)/30); unitCents: 11500}; {labelText: "Technical kit"; quantity: $av; unitCents: 8500}; {labelText: "Cleaning"; quantity: 1; unitCents: 14500}; {labelText: "Security"; quantity: Int(($headcount+99)/100); unitCents: 17500}]
	var $line : Object
	var $total : Integer
	For each ($line; $lines)
		$total:=$total+($line.quantity*$line.unitCents)
	End for each
	return {lines: $lines; total: $total; deposit: Int($total*3/10); interim: Int($total*4/10)}

Function demand($kind : Text; $headcount : Integer; $av : Integer) : Integer
	Case of
		: ($kind="Seating")
			return $headcount
		: ($kind="Catering")
			return $headcount
		: ($kind="AV")
			return $av
	End case
	return 0

Function peak($pool : Object; $eventID : Integer; $start : Integer; $end : Integer) : Integer
	var $allocations : cs.AllocationsSelection:=$pool.allocations.query("eventID != :1 and holdStart < :2 and holdEnd > :3"; $eventID; $end; $start)
	var $instants : Collection:=[$start]
	var $allocation : cs.AllocationsEntity
	For each ($allocation; $allocations)
		If ($allocation.holdStart>$start)
			$instants.push($allocation.holdStart)
		End if
	End for each
	var $instant; $sum; $peak : Integer
	For each ($instant; $instants)
		$sum:=0
		For each ($allocation; $allocations)
			If (($allocation.holdStart<=$instant) && ($instant<$allocation.holdEnd))
				$sum:=$sum+$allocation.quantity
			End if
		End for each
		If ($sum>$peak)
			$peak:=$sum
		End if
	End for each
	return $peak

Function fit($event : Object; $layout : Object; $headcount : Integer) : Object
	var $issues : Collection:=[]
	var $capacity : Collection:=[]
	If ($layout=Null)
		return {ok: False; issues: ["Choose a valid room layout."]; capacity: []}
	End if
	var $room : cs.RoomsEntity:=$layout.room
	var $start : Integer:=$event.startMin-$layout.setupMin
	var $end : Integer:=$event.endMin+$layout.strikeMin
	If (($headcount<1) || ($headcount>$layout.capacity))
		$issues.push("Layout seats "+String($layout.capacity)+"; requested "+String($headcount)+".")
	End if
	If (($start<0) || ($event.endMin<=$event.startMin) || ($end>(Int($event.startMin/1440)*1440+$room.curfew)))
		$issues.push("The buffered event window exceeds operating hours ("+String($event.startMin)+"–"+String($event.endMin)+"; curfew "+String($room.curfew)+").")
	End if
	If ($event.accessNeeded && Not($room.accessible))
		$issues.push("This booking requires step-free access.")
	End if
	var $conflict : cs.BookingsEntity:=$room.bookings.query("eventID != :1 and holdStart < :2 and holdEnd > :3"; $event.ID; $end; $start).first()
	If ($conflict#Null)
		$issues.push("Room overlap with "+$conflict.eventRecord.code+" (setup/strike included).")
	End if
	var $pool : cs.PoolsEntity
	For each ($pool; $room.venue.pools.orderBy("kind asc"))
		var $required : Integer:=This.demand($pool.kind; $headcount; $event.avUnits)
		var $available : Integer:=$pool.quantity-This.peak($pool; $event.ID; $start; $end)
		$capacity.push({labelText: $pool.kind; required: $required; available: $available})
		If ($required>$available)
			$issues.push($pool.kind+" needs "+String($required)+"; only "+String($available)+" available.")
		End if
	End for each
	If ($capacity.length#3)
		$issues.push("Required venue resource pools are incomplete.")
	End if
	return {ok: $issues.length=0; issues: $issues; capacity: $capacity; holdStart: $start; holdEnd: $end}

Function alternatives($event : Object; $label : Text; $headcount : Integer) : Collection
	var $result : Collection:=[]
	var $layout : cs.LayoutsEntity
	For each ($layout; ds.Layouts.query("labelText = :1 and capacity >= :2"; $label; $headcount))
		var $fit : Object:=This.fit($event; $layout; $headcount)
		If ($fit.ok)
			$result.push({id: $layout.ID; room: $layout.room.labelText; venue: $layout.room.venue.labelText; quote: This.quote($layout; $headcount; $event.avUnits).total})
		End if
	End for each
	return $result.orderBy("quote asc")

Function balance($event : cs.EventsEntity) : Object
	var $rev : cs.RevisionsEntity:=$event.revisions.query("revisionNo = :1"; $event.revisionNo).first()
	var $contract; $paid; $credits; $charges; $waived : Integer
	If ($rev#Null)
		$contract:=$rev.totalCents
	End if
	var $item : cs.LedgerEntity
	For each ($item; $event.ledger)
		Case of
			: ($item.kind="Payment")
				$paid:=$paid+$item.amountCents
			: ($item.kind="Refund")
				$paid:=$paid-$item.amountCents
			: ($item.kind="Credit")
				$credits:=$credits+$item.amountCents
			: ($item.kind="Charge")
				$charges:=$charges+$item.amountCents
			: ($item.kind="Cancellation")
				$waived:=$waived+$item.amountCents
		End case
	End for each
	var $net : Integer:=$contract+$charges-$credits-$waived
	return {contract: $contract; paid: $paid; credits: $credits; charges: $charges; waived: $waived; net: $net; due: $net-$paid}

Function cancellation($revision : Object; $day : Integer) : Integer
	var $days : Integer:=Int($revision.startMin/1440)-$day
	var $percent : Integer:=($days<$revision.cancelCutoffDays) ? $revision.cancelNearPct : $revision.cancelFarPct
	return Int($revision.totalCents*$percent/100)
