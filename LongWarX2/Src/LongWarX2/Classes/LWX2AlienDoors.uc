// EW's UFO doors on its maps (features/autoplay.md, 2026-12-01): XCOM 2 paths through a closed swing door but not through a
// closed alien (UFO) door, though both are interactive doors with paired sockets (what its native pathing wants of a door is
// not readable); opened, an alien door lets units through at once. In EW every door, the UFOs' sliding ones too, opens by
// itself as a unit passes; the aliens' AI here never opens one, and on landed UFOs aliens stayed shut in a room (the
// campaign runs' stalemates). So, as EW does: a closed alien door opens once a unit of either side stands at one of its
// sockets (beside it), as XCOM 2's own OpenAllDoors cheat opens a door (the object's state interacted with, the actor's
// interaction and animation played). Checked from the tactical listener's tick (CheckSwept).
class LWX2AlienDoors extends Actor;

/** The doors opened, each ended after its animation (EndInteraction, as the cheat's timer does). */
var array<XComInteractiveLevelActor> Opening;
var array<XGUnit> Openers;
var array<name> Sockets;

static function LWX2AlienDoors Get(Actor Any)
{
	local LWX2AlienDoors A;

	foreach Any.AllActors(class'LWX2AlienDoors', A)
		return A;
	return Any.Spawn(class'LWX2AlienDoors');
}

static function bool IsAlienDoor(XComInteractiveLevelActor Door)
{
	return Door.IsDoor() && Door.SkeletalMeshComponent != none && Door.SkeletalMeshComponent.SkeletalMesh != none
		&& InStr(Caps(PathName(Door.SkeletalMeshComponent.SkeletalMesh)), "ALIENDOOR") != INDEX_NONE;
}

/** The tiles a unit stands on to interact with the door (its sockets'). */
static function array<TTile> SocketTiles(XComInteractiveLevelActor Door, out array<name> Names)
{
	local array<TTile> Tiles;
	local vector At;
	local rotator Facing;
	local name N;
	local int i;

	for (i = 0; i < Door.InteractionPoints.Length; i++)
	{
		N = name(string(GetEnum(enum'EInteractionSocket', Door.InteractionPoints[i].SrcSocket)));
		if (Door.GetSocketTransform(N, At, Facing))
		{
			Tiles.AddItem(`XWORLD.GetTileCoordinatesFromPosition(At));
			Names.AddItem(N);
		}
	}
	return Tiles;
}

/** Opens each closed alien door a unit stands beside; returns how many. */
function int Update()
{
	local XComInteractiveLevelActor Door;
	local XComGameState_Unit Unit;
	local array<TTile> Tiles;
	local array<name> Names;
	local int i, n;

	if (`TACTICALRULES == none || `TACTICALRULES.HasTacticalGameEnded())
		return 0;
	foreach AllActors(class'XComInteractiveLevelActor', Door)
	{
		if (!IsAlienDoor(Door) || Door.IsOpenDoor() || Opening.Find(Door) != INDEX_NONE)
			continue;
		Names.Length = 0;
		Tiles = SocketTiles(Door, Names);
		foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
		{
			if (!Unit.IsAlive() || Unit.bRemovedFromPlay || Unit.GetMyTemplate().bIsCosmetic || XGUnit(Unit.GetVisualizer()) == none)
				continue;
			for (i = 0; i < Tiles.Length; i++)
				if (Tiles[i].X == Unit.TileLocation.X && Tiles[i].Y == Unit.TileLocation.Y && Abs(Tiles[i].Z - Unit.TileLocation.Z) <= 1)
					break;
			if (i < Tiles.Length)
			{
				Open(Door, Unit, Names[i]);
				n++;
				break;
			}
		}
	}
	return n;
}

function Open(XComInteractiveLevelActor Door, XComGameState_Unit Unit, name Socket)
{
	local XComGameState NewGameState;
	local XComGameState_InteractiveObject ObjectState;
	local XComGameState_Unit UnitState;
	local XGUnit Visualizer;

	ObjectState = Door.GetInteractiveState();
	if (ObjectState == none)
		return;
	NewGameState = `XCOMHISTORY.CreateNewGameState(true, class'XComGameStateContext_ChangeContainer'.static.CreateEmptyChangeContainer("Long War X2: an alien door opens"));
	UnitState = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', Unit.ObjectID));
	ObjectState = XComGameState_InteractiveObject(NewGameState.ModifyStateObject(class'XComGameState_InteractiveObject', ObjectState.ObjectID));
	ObjectState.Interacted(UnitState, NewGameState, Socket);
	`TACTICALRULES.SubmitGameState(NewGameState);
	// (After the state is in the history: PlayAnimations reads it there, open or closed; and with no unit, so the door slides
	// at once rather than waiting for the unit's own opening animation to signal it, which a unit standing by never plays.)
	Visualizer = XGUnit(Unit.GetVisualizer());
	Door.BeginInteraction(Visualizer, Socket);
	Door.PlayAnimations(none, Socket);
	Opening.AddItem(Door);
	Openers.AddItem(Visualizer);
	Sockets.AddItem(Socket);
	SetTimer(3.0, false, nameof(EndOpening));
	`log("LongWarX2: alien doors:" @ Door.Name @ "opened beside" @ Unit.GetFullName() @ "at" @ Socket, , 'LongWarX2');
}

/** The interactions ended once the doors have slid open (the cheat's OpenAllDoorsEndInteraction). */
function EndOpening()
{
	local int i;

	for (i = 0; i < Opening.Length; i++)
		if (Opening[i] != none && Openers[i] != none)
		{
			Opening[i].EndInteraction(Openers[i], Sockets[i]);
			// (EW's slide into the wall does not pose the converted door (its AnimTree and set are found, the swing doors'
			// play): open, the door is drawn as EW leaves it, gone, rather than units walking through a closed one. Open.)
			Opening[i].SetPrimitiveHidden(true);
		}
	Opening.Length = 0;
	Openers.Length = 0;
	Sockets.Length = 0;
}

defaultproperties
{
	bHidden = true
}
