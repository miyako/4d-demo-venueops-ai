var $out : Text
var $unused : Integer:=Get database parameter(User param value; $out)
var $result : Object:=Compile project()
If ($out#"")
	File($out).setText(JSON Stringify($result; *))
End if
QUIT 4D
