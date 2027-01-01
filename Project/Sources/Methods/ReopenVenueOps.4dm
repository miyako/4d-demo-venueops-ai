var $out : Text
var $unused : Integer:=Get database parameter(User param value; $out)
var $tests : cs.VenueAcceptance:=cs.VenueAcceptance.new()
var $focus : cs.EventsEntity:=ds.Events.query("code = :1"; "VO-101").first()
var $cancel : cs.EventsEntity:=ds.Events.query("code = :1"; "VO-104").first()
$tests.check("Closed event survives a separate 4D process"; ($focus.phase="Closed") && ($focus.layout.code="QP1-Banquet") && ($focus.headcount=140) && ($focus.closeOuts.first().actualHeadcount=136); "")
$tests.check("Original commercial snapshot and settled ledger survive"; ($focus.revisions.length=2) && ($focus.revisions.query("revisionNo = 1").first().totalCents=539500) && (cs.VenueRules.new().balance($focus).due=0); "")
$tests.check("Accepted variation and cancelled allocation state survive"; ($focus.variations.query("code = :1"; "CH-101").first().phase="Accepted") && ($cancel.phase="Cancelled") && ($cancel.allocations.length=0); "")
File($out).setText(JSON Stringify($tests.result(); *))
QUIT 4D
