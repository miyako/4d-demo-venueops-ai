var $args : Text
var $unused : Integer:=Get database parameter(User param value; $args)
var $input : Collection:=Split string($args; "~")
If ($input.length#5)
	QUIT 4D
	return
End if
var $context : Object:={bootMessage: ""; capture: True; captureRoute: $input[0]; captureSearch: $input[1]; captureTheme: $input[2]; captureArgument: $input[3]; captureFeedback: $input[4]}
var $win : Integer:=Open form window("VenueDesk"; Movable form dialog box; 44; 65)
DIALOG("VenueDesk"; $context)
CLOSE WINDOW($win)
QUIT 4D
