var $out : Text
var $unused : Integer:=Get database parameter(User param value; $out)
var $event : cs.EventsEntity:=ds.Events.query("code = :1"; "VO-101").first()
var $doc : cs.VenueDocuments:=cs.VenueDocuments.new()
var $test : cs.VenueAcceptance:=cs.VenueAcceptance.new()
var $spec : Object
For each ($spec; [{kind: "Contract"; version: 1; name: "contract-r1.pdf"}; {kind: "Contract"; version: 2; name: "contract-r2.pdf"}; {kind: "Production"; version: 0; name: "run-sheet.pdf"}; {kind: "Settlement"; version: 0; name: "settlement.pdf"}])
	var $err : Text:=$doc.export($spec.kind; $event; $spec.version; File($out+$spec.name))
	$test.check($spec.name; $err=""; $err)
End for each
File($out+"pdfs.json").setText(JSON Stringify($test.result(); *))
QUIT 4D
