// EW's converted content loaded once a mission and held (LWX2EWBodies.Loaded): the bodies' check, every two seconds for
// every unit, asked the package loader for each body's animation set and weapon mesh each time, and, whenever the engine
// had dropped them in between (nothing held them), loaded them again from disk: "FullyLoading in DynamicLoadObject" bursts
// every few seconds, 3,836 in one campaign run, the game held a moment each (2026-12-01). Held here, they stay loaded.
class LWX2ContentCache extends Actor;

var array<string> Paths;
var array<Object> Objects;

static function LWX2ContentCache Get()
{
	local LWX2ContentCache C;
	local WorldInfo WI;

	WI = class'WorldInfo'.static.GetWorldInfo();
	if (WI == none)
		return none;
	foreach WI.AllActors(class'LWX2ContentCache', C)
		return C;
	return WI.Spawn(class'LWX2ContentCache');
}

function Object Find(string Path, class ObjectClass)
{
	local int i;
	local Object O;

	i = Paths.Find(Path);
	if (i != INDEX_NONE && Objects[i] != none)
		return Objects[i];
	O = DynamicLoadObject(Path, ObjectClass, true);
	if (i == INDEX_NONE)
	{
		Paths.AddItem(Path);
		Objects.AddItem(O);
	}
	else
		Objects[i] = O;
	return O;
}

defaultproperties
{
	bHidden = true
}
