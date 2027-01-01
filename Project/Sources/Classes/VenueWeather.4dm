Function parse($body : Object) : Object
	If ($body=Null)
		return Null
	End if
	If (Value type($body.current)#Is object)
		return Null
	End if
	var $current : Object:=$body.current
	If ((Value type($current.time)#Is text) || (Value type($current.wind_speed_10m)#Is real) || (Value type($current.precipitation)#Is real))
		return Null
	End if
	If (($current.wind_speed_10m<0) || ($current.precipitation<0))
		return Null
	End if
	return {wind: $current.wind_speed_10m; rain: $current.precipitation; observed: $current.time; source: "Open-Meteo"; fetched: Timestamp()}

Function get($venue : cs.VenuesEntity) : Object
	var $cache : 4D.File:=Folder(fk user preferences folder).file("venueops-weather-"+$venue.code+".json")
	var $cached : Object:=Null
	If ($cache.exists)
		Try
			$cached:=JSON Parse($cache.getText())
		Catch
			$cached:=Null
		End try
		If ($cached#Null)
			If ((Current date-$cache.modificationDate)*86400+(Current time-$cache.modificationTime)<1800)
				$cached.status:="Cached"
				return $cached
			End if
		End if
	End if
	var $notice : Text:="HTTP service unavailable."
	Try
		var $url : Text:="https://api.open-meteo.com/v1/forecast?latitude="+String($venue.latitude)+"&longitude="+String($venue.longitude)+"&current=wind_speed_10m,precipitation&timezone=Europe%2FLondon"
		var $request : 4D.HTTPRequest:=4D.HTTPRequest.new($url; {method: "GET"; timeout: 4})
		$request.wait()
		If ($request.response#Null)
			If ($request.response.status=200)
				var $body : Object:=This.parse($request.response.body)
				If ($body#Null)
					$cache.setText(JSON Stringify($body))
					$body.status:="Live"
					return $body
				End if
				$notice:="Open-Meteo returned an invalid payload."
			Else
				$notice:="Open-Meteo HTTP "+String($request.response.status)
			End if
		End if
	Catch
		$notice:=Last errors.first().message
	End try
	If ($cached#Null)
		$cached.status:="Stale cache"
		$cached.notice:=$notice
		return $cached
	End if
	return {status: "Unavailable"; notice: $notice}
