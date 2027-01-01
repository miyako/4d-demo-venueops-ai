Function save($input : Collection) : Text
	If ($input.length<2)
		return "Enter a reference update in the format shown."
	End if
	Case of
		: (($input[0]="Venue") && ($input.length=4))
			var $venue : cs.VenuesEntity:=ds.Venues.query("code = :1"; $input[1]).first()
			If (($venue=Null) || ($input[2]="") || ($input[3]=""))
				return "Enter an existing venue code, its display name and locality."
			End if
			$venue.labelText:=$input[2]
			$venue.location:=$input[3]
			return ($venue.save().success) ? "" : "Venue update failed."
		: (($input[0]="Layout") && ($input.length=5))
			var $layout : cs.LayoutsEntity:=ds.Layouts.query("code = :1"; $input[1]).first()
			If ($layout=Null)
				return "Layout code not found."
			End if
			If ($layout.events.query("phase = :1"; "Confirmed").length>0)
				return "An active contract uses this layout. Resolve its room hold before changing capacity or buffers."
			End if
			var $capacity : Integer:=Num($input[2])
			var $setup : Integer:=Num($input[3])
			var $strike : Integer:=Num($input[4])
			If (($capacity<1) || ($setup<0) || ($strike<0) || ($setup>360) || ($strike>360))
				return "Capacity must be positive; setup and strike must be between 0 and 360 minutes."
			End if
			$layout.capacity:=$capacity
			$layout.setupMin:=$setup
			$layout.strikeMin:=$strike
			return ($layout.save().success) ? "" : "Layout update failed."
		: (($input[0]="Room") && ($input.length=6))
			var $room : cs.RoomsEntity:=ds.Rooms.query("code = :1"; $input[1]).first()
			If ($room=Null)
				return "Room code not found."
			End if
			var $curfew : Integer:=Num($input[2])
			var $hire : Integer:=Num($input[5])
			If (($curfew<1) || ($curfew>1440) || ($hire<0) || (["Yes"; "No"].indexOf($input[3])<0) || ($input[4]=""))
				return "Enter a curfew between 1 and 1440, Yes/No for access, a sound restriction and nonnegative hire pence."
			End if
			If ($room.bookings.query("eventRecord.phase = :1"; "Confirmed").length>0)
				If (($curfew<$room.curfew) || (($input[3]="No") && $room.accessible))
					return "Do not reduce operating hours or access on a room with an active hold."
				End if
			End if
			$room.curfew:=$curfew
			$room.accessible:=$input[3]="Yes"
			$room.soundNote:=$input[4]
			$room.hireCents:=$hire
			return ($room.save().success) ? "" : "Room update failed."
		: (($input[0]="Pool") && ($input.length=3))
			var $pool : cs.PoolsEntity:=ds.Pools.query("code = :1"; $input[1]).first()
			If ($pool=Null)
				return "Pool code not found."
			End if
			var $stock : Integer:=Num($input[2])
			If ($stock<0)
				return "Stock cannot be negative."
			End if
			If (($stock<$pool.quantity) && ($pool.allocations.query("eventRecord.phase = :1"; "Confirmed").length>0))
				return "Do not reduce a pool with active allocations."
			End if
			$pool.quantity:=$stock
			return ($pool.save().success) ? "" : "Resource update failed."
	End case
	return "Use Venue, Room, Layout or Pool, followed by the documented fields."
