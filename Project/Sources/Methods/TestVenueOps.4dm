var $out : Text
var $unused : Integer:=Get database parameter(User param value; $out)
var $tests : cs.VenueAcceptance:=cs.VenueAcceptance.new()
var $report : Object
Try
	$report:=$tests.run()
Catch
	$tests.check("Uncaught runtime error"; False; JSON Stringify(Last errors))
	$report:=$tests.result()
End try
File($out).setText(JSON Stringify($report; *))
QUIT 4D
