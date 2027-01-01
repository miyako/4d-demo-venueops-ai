var $out : Text
var $unused : Integer:=Get database parameter(User param value; $out)
var $venue : cs.VenuesEntity:=ds.Venues.query("code = :1"; "LH").first()
File($out).setText(JSON Stringify(cs.VenueWeather.new().get($venue); *))
QUIT 4D
