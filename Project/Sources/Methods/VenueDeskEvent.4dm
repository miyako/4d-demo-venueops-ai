#DECLARE($action : Text; $target : Text)
var $desk : cs.VenuePresentation:=cs.VenuePresentation.new()
var $event : cs.EventsEntity:=ds.Events.get(Form.eventID)
var $input : Collection:=Split string(Form.argument; "|")
var $result : Text
var $kind : Text
var $version : Integer
Case of
	: ($action="nav")
		OBJECT SET ENABLED(*; "nav"+Form.route; True)
		Form.route:=$target
		Form.argument:=""
		Form.feedback:=""
	: ($action="list")
		If (Form.selected#Null)
			Form.eventID:=Form.selected.id
			Form.argument:=""
			$desk.detail(Form)
		End if
		return
	: ($action="pin")
		Form.feedback:="Saved filter for your next launch."
		$desk.savePrefs(Form; True)
	: ($action="theme")
		Case of
			: (Form.theme="Light")
				Form.theme:="Dark"
			: (Form.theme="Dark")
				Form.theme:="System"
			Else
				Form.theme:="Light"
		End case
		Form.feedback:="Appearance: "+Form.theme
		$desk.savePrefs(Form; False)
	: ($action="apply")
		Form.feedback:="Search applied."
	: (Form.route="Guide")
		OBJECT SET ENABLED(*; "navGuide"; True)
		Form.route:="Change"
		Form.search:="VO-101"
		Form.argument:=($action="action0") ? "140|LH1-Banquet|CH-101" : "140|QP1-Banquet|CH-101"
		Form.feedback:="Review the assessment. Nothing has been changed yet."
	: ((Form.route="Pipeline") && ($action="action2"))
		If ($input.length>=8)
			var $layout : cs.LayoutsEntity:=ds.Layouts.query("code = :1"; $input[4]).first()
			If ($layout=Null)
				$result:="Unknown layout code."
			Else
				$result:=$desk.service.createEnquiry({code: ""; labelText: $input[0]; clientName: $input[1]; kind: $input[2]; headcount: Num($input[3]); layoutID: $layout.ID; startMin: (Num($input[5])*1440)+Num($input[6]); endMin: (Num($input[5])*1440)+Num($input[7]); budgetCents: ($input.length>8) ? Num($input[8]) : 0; avUnits: ($input.length>10) ? Num($input[10]) : 1; accessNeeded: True; notes: ($input.length>9) ? $input[9] : ""})
			End if
		Else
			$result:="Use name|client|kind|headcount|layout|day index|start minute|end minute|budget pence|notes."
		End if
	: (Form.route="Reference")
		$result:=cs.VenueReference.new().save($input)
	: ($event=Null)
		$result:="Select an event first."
	: (Form.route="Pipeline")
		If ($action="action0")
			$result:=$desk.service.propose($event.ID)
		Else
			CONFIRM("Issue the client's accepted contract?"; "Issue"; "Cancel")
			If (OK=1)
				$result:=$desk.service.issue($event.ID; "")
			Else
				return
			End if
		End if
	: (Form.route="Change")
		Case of
			: ($action="action0")
				Form.feedback:="Assessment only. The accepted room, headcount and contract are unchanged."
				$desk.detail(Form)
				return
			: ($action="action1")
				If (($input.length=2) && ($input[0]="Reject"))
					$result:=$desk.service.rejectVariation($event.ID; $input[1])
				Else
					If ($input.length=3)
						var $desired : cs.LayoutsEntity:=ds.Layouts.query("code = :1"; $input[1]).first()
						If ($desired#Null)
							$result:=$desk.service.stage($event.ID; $desired.ID; Num($input[0]); $input[2])
						Else
							$result:="Unknown layout code."
						End if
					Else
						$result:="Use guests|layout-code|variation-ref, or Reject|variation-ref."
					End if
				End if
			Else
				var $ref : Text:=($input.length=3) ? $input[2] : Form.argument
				If ($ref="")
					$result:="Enter the pending variation reference."
				Else
					CONFIRM("Record client acceptance of "+$ref+"?"; "Accept"; "Cancel")
					If (OK=1)
						$result:=$desk.service.issue($event.ID; $ref)
					Else
						return
					End if
				End if
		End case
	: (Form.route="Calendar")
		If ($action="action0")
			var $fit : Object:=$desk.rules.fit($event; $event.layout; $event.headcount)
			Form.feedback:=$fit.ok ? "Layout, buffered room interval, accessibility and all shared pools are clear." : $fit.issues.join(" ")
		Else
			Form.feedback:="Retrieving current conditions from Open-Meteo…"
			var $weather : Object:=cs.VenueWeather.new().get($event.layout.room.venue)
			If ($weather.status="Unavailable")
				Form.feedback:="Weather unavailable: "+$weather.notice
			Else
				Form.feedback:=$weather.status+" / "+$weather.source+" / "+$weather.observed+" local • Wind "+String($weather.wind)+" km/h • Rain "+String($weather.rain)+" mm. Current conditions, not an event forecast."
			End if
		End if
		return
	: (Form.route="Production")
		If ($action="action0")
			If ($input.length=4)
				var $check : cs.ChecksEntity:=$event.checks.query("labelText = :1"; $input[0]).first()
				$result:=($check=Null) ? "Choose Safety, Staffing or Resources." : $desk.service.check($check.ID; $input[1]; $input[2]; $input[3])
			Else
				$result:="Use check|state|actor|note."
			End if
		Else
			If ($action="action1")
				$kind:="Production"
			Else
				If ($input.length=6)
					If ($input[0]="FOH")
						$result:="FOH is maintained from the accepted headcount. Use another shift reference."
					Else
						$result:=$desk.service.shift($event; $input[0]; $input[1]; Num($input[2]); Num($input[3]); Num($input[4]); $input[5])
					End if
				Else
					$result:="Use shift-ref|role|start-offset|end-offset|crew|provider."
				End if
			End if
		End if
	: (Form.route="Finance")
		Case of
			: ($action="action0")
				$kind:="Contract"
				$version:=Num(Form.argument)
			: ($action="action1")
				$kind:="Settlement"
			Else
				Case of
					: (($input.length=2) && ($input[0]="Cancel"))
						CONFIRM("Cancel this event and release its resources?"; "Cancel event"; "Keep event")
						If (OK=1)
							$result:=$desk.service.cancelEvent($event.ID; Num($input[1]))
						Else
							return
						End if
					: (($input.length=7) && ($input[0]="Close"))
						CONFIRM("Record close-out and lock this ledger?"; "Close event"; "Keep open")
						If (OK=1)
							$result:=$desk.service.closeEvent($event.ID; Num($input[1]); Num($input[2]); Num($input[3]); $input[4]; $input[5]; Num($input[6]))
						Else
							return
						End if
					: ($input.length=4)
						$result:=$desk.service.post($event.ID; $input[1]; $input[0]; Num($input[2]); $input[3])
					Else
						$result:="Use Payment|ref|pence|memo or the guided cancellation / close-out formats."
				End case
		End case
End case
If ($kind#"")
	var $targetFile : 4D.File:=Folder(fk documents folder).folder("VenueOps PDFs").file($event.code+"-"+Lowercase($kind)+(($version=0) ? "" : "-R"+String($version))+".pdf")
	$result:=cs.VenueDocuments.new().export($kind; $event; $version; $targetFile)
	Form.feedback:=($result="") ? "Exported to Documents / VenueOps PDFs / "+$targetFile.name : $result
	return
End if
If (Position("action"; $action)=1)
	Form.feedback:=($result="") ? "Saved. The selected record reflects the latest committed state." : $result
End if
$desk.refresh(Form)
