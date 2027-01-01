var $error : Text:=cs.VenueDemo.new().seed()
var $context : Object:={bootMessage: $error; capture: False}
var $win : Integer:=Open form window("VenueDesk"; Movable form dialog box; 44; 65)
DIALOG("VenueDesk"; $context)
CLOSE WINDOW($win)
QUIT 4D
