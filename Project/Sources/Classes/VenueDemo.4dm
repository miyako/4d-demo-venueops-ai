property service : cs.VenueDeskService

Class constructor
	This.service:=cs.VenueDeskService.new()

Function seed() : Text
	If (ds.SeedFlags.query("code = :1"; "venueops-2027-v1").length=1)
		return ""
	End if
	If (ds.Venues.all().length>0)
		return "Seed skipped: this data file contains reference data."
	End if
	ds.startTransaction()
	var $error : Text
	Try
		$error:=This.populate()
	Catch
		$error:=Last errors.first().message
	End try
	If ($error="")
		ds.validateTransaction()
	Else
		ds.cancelTransaction()
	End if
	return $error

Function populate() : Text
	var $sites : Collection:=[{code: "LH"; labelText: "Lantern House"; latitude: 51.449; longitude: -2.602; seats: 150; covers: 145; av: 6}; {code: "QP"; labelText: "Quayside Pavilion"; latitude: 51.445; longitude: -2.610; seats: 260; covers: 260; av: 10}; {code: "FL"; labelText: "Foundry Loft"; latitude: 51.456; longitude: -2.578; seats: 185; covers: 175; av: 5}]
	var $site; $venue; $room; $spec : Object
	var $j; $venueIndex : Integer
	For each ($site; $sites)
		$venue:=This.service.put("Venues"; {code: $site.code; labelText: $site.labelText; latitude: $site.latitude; longitude: $site.longitude; location: "Bristol, UK"})
		If ($venue=Null)
			return "Venue seed failed."
		End if
		For each ($spec; [{kind: "Seating"; quantity: $site.seats}; {kind: "Catering"; quantity: $site.covers}; {kind: "AV"; quantity: $site.av}])
			If (This.service.put("Pools"; {code: $site.code+"-"+$spec.kind; venueID: $venue.ID; kind: $spec.kind; quantity: $spec.quantity})=Null)
				return "Resource seed failed."
			End if
		End for each
		For ($j; 0; 1)
			var $names : Collection:=[["Glass Room"; "Signal Room"]; ["Dock Hall"; "Pier Studio"]; ["Rivet Hall"; "Map Room"]]
			var $caps : Collection:=[[120; 82; 65]; [230; 165; 95]; [160; 125; 78]]
			var $code : Text:=$site.code+String($j+1)
			$room:=This.service.put("Rooms"; {code: $code; venueID: $venue.ID; labelText: $names[$venueIndex][$j]; curfew: 1380-(60*$j); accessible: ($venueIndex#2) || ($j=0); soundNote: "No amplified sound after 21:00"; hireCents: 150000+(60000*$venueIndex)-(45000*$j)})
			If ($room=Null)
				return "Room seed failed."
			End if
			var $layoutIndex : Integer
			For ($layoutIndex; 0; 2)
				var $labels : Collection:=["Theatre"; "Banquet"; "Cabaret"]
				If (This.service.put("Layouts"; {code: $code+"-"+$labels[$layoutIndex]; roomID: $room.ID; labelText: $labels[$layoutIndex]; capacity: $caps[$venueIndex][$layoutIndex]-($j*35); setupMin: 60+($layoutIndex*15); strikeMin: 30+($layoutIndex*15)})=Null)
					return "Layout seed failed."
				End if
			End for
		End for
		$venueIndex:=$venueIndex+1
	End for each
	var $error : Text:=This.event("VO-101"; "Harbour Design Summit"; "Northline Design"; "Conference"; 90; 15; 840; 1110; "LH1-Theatre"; 2; True)
	If ($error="")
		$error:=This.event("VO-102"; "Harbour Futures Briefing"; "Tidal Futures"; "Community"; 45; 15; 795; 1020; "LH2-Theatre"; 2; True)
	End if
	If ($error="")
		$error:=This.event("VO-103"; "Soundcheck / evening concert"; "Encounter Arts"; "Performance"; 70; 15; 1170; 1260; "LH1-Theatre"; 1; False)
	End if
	If ($error="")
		$error:=This.event("VO-104"; "Winter reception"; "Bramble & Ash"; "Wedding"; 100; 16; 900; 1140; "QP1-Banquet"; 3; True)
	End if
	var $i : Integer
	For ($i; 0; 23)
		If ($error#"")
			return $error
		End if
		var $kinds : Collection:=["Conference"; "Wedding"; "Performance"; "Community"]
		var $titles : Collection:=["Assembly"; "Reception"; "Showcase"; "Open house"; "Forum"; "Retreat"]
		var $layouts : Collection:=["LH1-Theatre"; "QP1-Banquet"; "FL1-Theatre"; "QP2-Cabaret"]
		$error:=This.event("VO-"+String(201+$i); Choose(Mod($i; 3); "Winter"; "Lantern"; "Harbour")+" "+$titles[Mod($i; 6)]+" "+String($i+1); "Guest collective "+String($i+1); $kinds[Mod($i; 4)]; 45+Mod($i; 35); 22+$i; 800+(20*Mod($i; 3)); 1100; $layouts[Mod($i; 4)]; 1+Mod($i; 4); (Mod($i; 3)=0) && (Mod($i; 4)#3))
	End for
	If ($error#"")
		return $error
	End if
	var $focus : cs.EventsEntity:=ds.Events.query("code = :1"; "VO-101").first()
	var $ledger : Object:=This.service.rules.balance($focus)
	$error:=This.service.post($focus.ID; "DEP-101"; "Payment"; Int($ledger.contract*3/10); "Initial contract deposit")
	If ($error#"")
		return $error
	End if
	If (This.service.put("SeedFlags"; {code: "venueops-2027-v1"})=Null)
		return "Seed marker was not saved."
	End if
	return ""

Function event($code : Text; $title : Text; $client : Text; $kind : Text; $count : Integer; $day : Integer; $start : Integer; $end : Integer; $layoutCode : Text; $av : Integer; $confirm : Boolean) : Text
	var $layout : cs.LayoutsEntity:=ds.Layouts.query("code = :1"; $layoutCode).first()
	var $error : Text:=This.service.createEnquiry({code: $code; labelText: $title; clientName: $client; kind: $kind; headcount: $count; startMin: $day*1440+$start; endMin: $day*1440+$end; layoutID: $layout.ID; budgetCents: 1000000; accessNeeded: True; avUnits: $av; notes: "Step-free guest access and managed arrivals requested."})
	If ($error#"")
		return $code+": "+$error
	End if
	var $event : cs.EventsEntity:=ds.Events.query("code = :1"; $code).first()
	var $item : Object
	var $i : Integer
	For each ($item; [{offset: -60; title: "Load-in & equipment check"; team: "Technical"; supplier: "Signal Audio"}; {offset: -20; title: "Crew briefing & safety sweep"; team: "Facilities"; supplier: "In-house"}; {offset: 0; title: "Doors open"; team: "Front of house"; supplier: "In-house"}; {offset: 90; title: "Catering service"; team: "Catering"; supplier: "Juniper Kitchen"}; {offset: $end-$start; title: "Guest exit & strike"; team: "Production"; supplier: "Signal Audio"}])
		$i:=$i+1
		If (This.service.put("Milestones"; {code: $code+"-"+String($i); eventID: $event.ID; offsetMin: $item.offset; labelText: $item.title; team: $item.team; supplier: $item.supplier})=Null)
			return $code+": run sheet seed failed."
		End if
	End for each
	$error:=This.service.shift($event; "FOH"; "Front of house"; -30; $end-$start+20; Int(($count+29)/30); "Lantern duty crew")
	If ($error#"")
		return $code+": "+$error
	End if
	If ($confirm || (Mod($day; 2)=0))
		$error:=This.service.propose($event.ID)
	End if
	If (($error="") && $confirm)
		var $check : cs.ChecksEntity
		For each ($check; $event.checks)
			$error:=This.service.check($check.ID; "Done"; "Duty team"; "Synthetic sample verification")
			If ($error#"")
				return $error
			End if
		End for each
		$error:=This.service.issue($event.ID; "")
		If ($error#"")
			return $code+": "+$error
		End if
	End if
	return $error
