// XCOM 2's strategy alerts (UIAlert: LOW ON ENGINEERS, new staff, traits, the Avenger's facilities …) closed as they open at
// Enemy Within's base: they speak of the Avenger, covert actions and the Resistance, none of it Long War's. The campaign
// runner met them after missions (features/autoplay.md: "LOW ON ENGINEERS", 2026-11-28), and while one stood on the stack
// squad select no longer opened. EW's own alerts are UILWEWAlert, not touched. Each one closed is logged by its name.
class UIScreenListener_LWX2NoXCom2Alerts extends UIScreenListener;

event OnInit(UIScreen Screen)
{
	local UIAlert Alert;

	Alert = UIAlert(Screen);
	if (Alert == none || XComHQPresentationLayer(Screen.Movie.Pres) == none || class'XComGameState_LWStrategy'.static.Get() == none)
		return;
	`log("LongWarX2: XCOM 2's alert closed at EW's base:" @ Alert.eAlertName, , 'LongWarX2');
	Alert.CloseScreen();
}

defaultproperties
{
	ScreenClass = none;
}
