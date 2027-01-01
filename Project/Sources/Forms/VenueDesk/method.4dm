Case of
	: (Form event code=On Load)
		cs.VenuePresentation.new().open(Form)
		If (Form.capture)
			Form.argument:=Form.captureArgument
			Form.feedback:=Form.captureFeedback
			cs.VenuePresentation.new().detail(Form)
		End if
	: (Form event code=On Close Box)
		CANCEL
End case
