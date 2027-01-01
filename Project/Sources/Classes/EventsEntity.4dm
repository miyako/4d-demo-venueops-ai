Class extends Entity

Function get bufferedStart() : Integer
	return This.startMin-This.layout.setupMin

Function get bufferedEnd() : Integer
	return This.endMin+This.layout.strikeMin
