property service : cs.VenueDeskService
property rules : cs.VenueRules

Class constructor
	This.service:=cs.VenueDeskService.new()
	This.rules:=This.service.rules

Function prefs() : 4D.File
	return Folder(fk user preferences folder).file("venueops-desk.json")

Function open($form : Object)
	$form.route:="Change"
	$form.search:=""
	$form.theme:="Light"
	$form.eventID:=0
	$form.argument:=""
	$form.feedback:=$form.bootMessage
	var $prefs : 4D.File:=This.prefs()
	If ($prefs.exists)
		Try
			var $saved : Object:=JSON Parse($prefs.getText())
			$form.theme:=$saved.theme
			$form.search:=$saved.search
		Catch
			$form.feedback:="Preferences could not be read; using defaults."
		End try
	End if
	If ($form.capture)
		$form.route:=$form.captureRoute
		$form.theme:=$form.captureTheme
		$form.search:=$form.captureSearch
	Else
		If ($form.feedback="")
			$form.feedback:="Select an event or open Guided demo to walk through VO-101."
		End if
	End if
	This.refresh($form)

Function savePrefs($form : Object; $filter : Boolean)
	var $file : 4D.File:=This.prefs()
	var $value : Object:={theme: $form.theme; search: ""}
	Try
		If ($filter)
			$value.search:=$form.search
		Else
			If ($file.exists)
				$value.search:=JSON Parse($file.getText()).search
			End if
		End if
		$file.setText(JSON Stringify($value))
	Catch
		$form.feedback:="Preferences could not be saved."
	End try

Function refresh($form : Object)
	var $rows : Collection:=[]
	var $results : cs.EventsSelection:=ds.Events.all()
	If ($form.search#"")
		var $query : Text:="@"+$form.search+"@"
		$results:=ds.Events.query("code = :1 or labelText = :1 or clientName = :1 or phase = :1 or kind = :1 or layout.room.venue.labelText = :1"; $query)
	End if
	$results:=$results.orderBy("startMin asc, code asc")
	var $event : cs.EventsEntity
	var $selected : Object:=Null
	For each ($event; $results)
		var $row : Object:={id: $event.ID; ref: $event.code; label: $event.labelText; state: ($form.route="Calendar") ? This.rules.slot($event.startMin) : $event.phase}
		$rows.push($row)
		If ($form.eventID=$event.ID)
			$selected:=$row
		End if
	End for each
	$form.rows:=$rows
	If (($selected=Null) && ($rows.length>0))
		$selected:=$rows.first()
	End if
	$form.selected:=$selected
	$form.eventID:=($selected=Null) ? 0 : $selected.id
	This.detail($form)

Function detail($form : Object)
	var $record : cs.EventsEntity:=ds.Events.get($form.eventID)
	var $details : Collection:=[]
	var $metric : Collection:=["MATCHING EVENTS"; "CONFIRMED IN PORTFOLIO"; "RECORDED ROOM HOLDS"]
	var $val : Collection:=[String($form.rows.length); String(ds.Events.query("phase = :1"; "Confirmed").length); String(ds.Bookings.all().length)]
	var $actions : Collection:=[""; ""; ""]
	$form.focus:=($record=Null) ? "No matching event" : $record.labelText
	$form.subtitle:="Search persisted events by reference, client, type, site, or state."
	Case of
		: ($form.route="Pipeline")
			$form.heading:="Enquiry pipeline"
			$actions:=["Build proposal"; "Issue contract"; "New enquiry"]
			If ($record#Null)
				var $fit : Object:=This.rules.fit($record; $record.layout; $record.headcount)
				var $quote : Object:=This.rules.quote($record.layout; $record.headcount; $record.avUnits)
				$details.push($record.code+"  /  "+$record.clientName+"  /  "+$record.phase; $record.kind+"  /  "+String($record.headcount)+" expected"; $record.layout.room.labelText+"  /  "+$record.layout.labelText; "")
				var $line : Object
				For each ($line; $quote.lines)
					$details.push($line.labelText+" × "+String($line.quantity)+"   "+This.rules.amount($line.quantity*$line.unitCents))
				End for each
				$details.push("Fit: "+($fit.ok ? "Clear" : $fit.issues.join(" ")))
				$metric:=["ESTIMATED TOTAL"; "CLIENT BUDGET"; "MANDATORY CHECKS"]
				$val:=[This.rules.amount($quote.total); This.rules.amount($record.budgetCents); This.service.ready($record) ? "Clear" : "Pending"]
			End if
		: ($form.route="Calendar")
			$form.heading:="Venue calendar"
			$form.subtitle:="Chronological portfolio view. Room holds include changeover time."
			$actions:=["Check fit"; "Live weather"; ""]
			If ($record#Null)
				$details.push($record.layout.room.venue.labelText+"  /  "+$record.layout.room.labelText; $record.layout.labelText+" • "+String($record.layout.capacity)+" seats"; ""; "GUEST WINDOW"; This.rules.slot($record.startMin)+" to "+This.rules.slot($record.endMin); "BUFFERED OCCUPANCY"; This.rules.slot($record.bufferedStart)+" to "+This.rules.slot($record.bufferedEnd); ""; $record.layout.room.soundNote; ($record.layout.room.accessible ? "Step-free access" : "No step-free access"))
			End if
		: ($form.route="Change")
			$form.heading:="Change desk"
			$form.subtitle:="Review layout, shared inventory and price before accepting a client change."
			$actions:=["Assess change"; "Stage variation"; "Accept variation"]
			If ($record#Null)
				var $current : Object:=This.rules.balance($record)
				$metric:=["CONFIRMED ATTENDANCE"; "ISSUED REVISION"; "CONTRACT VALUE"]
				$val:=[String($record.headcount)+" guests"; "R"+String($record.revisionNo); This.rules.amount($current.contract)]
				$details.push($record.code+"  /  "+$record.clientName; $record.layout.room.labelText+"  /  "+$record.layout.labelText+"  /  "+String($record.layout.capacity)+" seats")
				var $input : Collection:=Split string($form.argument; "|")
				If ($input.length>=2)
					var $desired : cs.LayoutsEntity:=ds.Layouts.query("code = :1"; $input[1]).first()
					var $count : Integer:=Num($input[0])
					var $assessment : Object:=This.rules.fit($record; $desired; $count)
					$details.push(""; "REQUESTED   /   "+String($count)+" guests • "+$input[1])
					If ($assessment.ok)
						$details.push("All room and shared stock checks clear."; "Price change: "+This.rules.amount(This.rules.quote($desired; $count; $record.avUnits).total-$current.contract))
					Else
						$details.combine($assessment.issues)
						If ($desired#Null)
							var $options : Collection:=This.rules.alternatives($record; $desired.labelText; $count)
							If ($options.length>0)
								var $option : Object:=$options.first()
								$details.push("RECOMMENDED   /   "+$option.room; ds.Layouts.get($option.id).code+" • "+This.rules.amount($option.quote-$current.contract)+" change")
							End if
						End if
					End if
				Else
					$details.push(""; "Enter guests|layout-code|variation-ref."; "Try 140|LH1-Banquet|CH-101 to see constraints."; "Then try 140|QP1-Banquet|CH-101.")
				End if
				var $var : cs.VariationsEntity:=$record.variations.orderBy("ID desc").first()
				If ($var#Null)
					$details.push(""; $var.code+"  /  "+$var.phase+"  /  "+This.rules.amount($var.deltaCents))
				End if
			End if
		: ($form.route="Production")
			$form.heading:="Production plan"
			$form.subtitle:="Readiness, schedule and resource allocations for the selected event."
			$actions:=["Set check"; "Run sheet PDF"; "Save shift"]
			If ($record#Null)
				$details.push("MANDATORY READINESS  /  "+String($record.checks.query("state = :1"; "Pending").length)+" open")
				var $check : cs.ChecksEntity
				For each ($check; $record.checks.orderBy("ID asc"))
					$details.push($check.labelText+"   /   "+$check.state)
				End for each
				$details.push(""; "RUN OF SHOW")
				var $step : cs.MilestonesEntity
				For each ($step; $record.milestones.orderBy("offsetMin asc"))
					$details.push(SubString(This.rules.slot($record.startMin+$step.offsetMin); 12)+"  "+$step.labelText+" • "+$step.team)
				End for each
				var $shift : cs.ShiftsEntity
				For each ($shift; $record.shifts.orderBy("startOffset asc"))
					$details.push("CREW "+String($shift.crew)+"  /  "+$shift.roleName+"  /  "+$shift.provider)
				End for each
				$details.push(""; "Input: Safety|Done|Name|Verified")
			End if
		: ($form.route="Reference")
			$form.heading:="Rooms & stock"
			$form.subtitle:="Maintain venue, room, layout and pool reference data. The selected event supplies context."
			$actions:=["Save reference"; ""; ""]
			If ($record#Null)
				var $room : cs.RoomsEntity:=$record.layout.room
				var $venue : cs.VenuesEntity:=$room.venue
				$form.focus:=$room.labelText
				$metric:=["VENUES"; "ROOMS"; "LAYOUTS"]
				$val:=[String(ds.Venues.all().length); String(ds.Rooms.all().length); String(ds.Layouts.all().length)]
				$details.push($venue.code+"  /  "+$venue.labelText+"  /  "+$venue.location; "ROOM "+$room.code+"  /  Curfew minute "+String($room.curfew); $room.soundNote; "")
				var $layout : cs.LayoutsEntity
				For each ($layout; $room.layouts.orderBy("capacity desc"))
					$details.push($layout.code+"  /  "+String($layout.capacity)+" seats  /  +"+String($layout.setupMin)+" / +"+String($layout.strikeMin)+" min")
				End for each
				$details.push("")
				var $pool : cs.PoolsEntity
				For each ($pool; $venue.pools.orderBy("kind asc"))
					$details.push($pool.code+"  /  "+String($pool.quantity)+" units")
				End for each
				$details.push(""; "Examples: Pool|LH-AV|7; see guide for all formats.")
			End if
		: ($form.route="Finance")
			$form.heading:="Contract & ledger"
			$form.subtitle:="Issued revisions are immutable; ledger entries reference a unique transaction."
			$actions:=["Contract PDF"; "Settlement PDF"; "Post / close"]
			If ($record#Null)
				var $balance : Object:=This.rules.balance($record)
				$metric:=["NET CONTRACT VALUE"; "NET RECEIPTS"; "OUTSTANDING"]
				$val:=[This.rules.amount($balance.net); This.rules.amount($balance.paid); This.rules.amount($balance.due)]
				$details.push($record.code+"  /  "+$record.phase+"  /  R"+String($record.revisionNo); "")
				var $entry : cs.LedgerEntity
				For each ($entry; $record.ledger.orderBy("ID asc"))
					$details.push($entry.code+"  "+$entry.kind+"  "+This.rules.amount($entry.amountCents))
				End for each
				var $close : cs.CloseOutsEntity:=$record.closeOuts.first()
				If ($close#Null)
					$details.push("Actual guests: "+String($close.actualHeadcount)+"  /  Margin "+This.rules.amount($close.revenueCents-$close.costCents))
				End if
				$details.push(""; "Contract PDF input: revision number (blank = newest)."; "Ledger input: Payment|ref|pence|memo"; "Cancel / close input formats: see user guide.")
			End if
		Else
			$form.heading:="Guided demo"
			$form.focus:="A late change, done properly"
			$form.subtitle:="Follow the Harbour Design Summit from conflict to revised contract."
			$details.push("01  Select the summit (VO-101)."; ""; "02  Assess 140 guests in Glass Room Banquet."; "Capacity, shared seating and catering fail."; ""; "03  Move the proposal to Dock Hall Banquet."; "Stage the price and inspect the original booking."; ""; "04  Accept the client variation and inspect R2."; "Export the issued contract or the production plan.")
			$actions:=["Show constraints"; "Propose Dock Hall"; ""]
	End case
	If (($record=Null) && ($form.route#"Guide"))
		$details.push("Try a shorter search or clear the filter.")
	End if
	$form.detail:=$details.join(Char(13))
	var $idx : Integer
	For ($idx; 0; 2)
		$form["metric"+String($idx)]:=$metric[$idx]
		$form["value"+String($idx)]:=$val[$idx]
		OBJECT SET TITLE(*; "action"+String($idx); $actions[$idx])
		OBJECT SET VISIBLE(*; "action"+String($idx); $actions[$idx]#"")
	End for
	OBJECT SET VISIBLE(*; "argument"; ($form.route#"Calendar") && ($form.route#"Guide"))
	OBJECT SET ENABLED(*; "nav"+$form.route; False)
	This.palette($form.theme)

Function palette($theme : Text)
	var $dark : Boolean:=($theme="Dark") || (($theme="System") && (Get Application color scheme="dark"))
	OBJECT SET RGB COLORS(*; "canvas"; -1; $dark ? 0x142326 : 0xF4F3ED; $dark ? 0x142326 : 0xF4F3ED)
	OBJECT SET RGB COLORS(*; "panel"; -1; $dark ? 0x213539 : 0xFCFDF8; $dark ? 0x213539 : 0xFCFDF8)
	OBJECT SET RGB COLORS(*; "feedbackBand"; -1; $dark ? 0x28403D : 0xDFEBE5; $dark ? 0x28403D : 0xDFEBE5)
	var $name : Text
	For each ($name; ["card0"; "card1"; "card2"])
		OBJECT SET RGB COLORS(*; $name; -1; $dark ? 0x213539 : 0xFCFDF8; $dark ? 0x213539 : 0xFCFDF8)
	End for each
	For each ($name; ["title"; "subtitle"; "focus"; "detail"; "feedback"; "metric0"; "metric1"; "metric2"; "value0"; "value1"; "value2"; "searchLabel"])
		OBJECT SET RGB COLORS(*; $name; $dark ? 0xF0F7F3 : 0x17292D)
	End for each
	For each ($name; ["kicker"; "panelKicker"])
		OBJECT SET RGB COLORS(*; $name; $dark ? 0xFFA88C : 0x9E482B)
	End for each
