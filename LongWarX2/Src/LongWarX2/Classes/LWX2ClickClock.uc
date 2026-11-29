// When an EW screen last took a left click at the button's release (UILWEWScreen.ClickNow): one per world, shared by every
// EW screen, so the delayed copy of that click is dropped on whichever screen it reaches (the click may have opened another).
class LWX2ClickClock extends Actor;

var float ClickTaken;

static function LWX2ClickClock Get(Actor Any)
{
	local LWX2ClickClock C;

	foreach Any.AllActors(class'LWX2ClickClock', C)
		return C;
	return Any.Spawn(class'LWX2ClickClock');
}

defaultproperties
{
	ClickTaken = -10
}
