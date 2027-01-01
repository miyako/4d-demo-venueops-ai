var $out : Text
var $unused : Integer:=Get database parameter(User param value; $out)
var $error : Text:=cs.VenueDemo.new().seed()
var $report : Object:={success: $error=""; error: $error; events: ds.Events.all().length; bookings: ds.Bookings.all().length; layouts: ds.Layouts.all().length}
If ($out#"")
	File($out).setText(JSON Stringify($report; *))
End if
QUIT 4D
