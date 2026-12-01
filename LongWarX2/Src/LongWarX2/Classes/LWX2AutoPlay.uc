// A small rule-based player for XCOM's turns in a mission (features/autoplay.md; a test aid, the control port's autoplay):
// not to play well, but to exercise the game deeply and often: Long War's abilities and perks in real fights, every EW map's
// paths and pods, the aliens' turns, a mission's end. It acts as a player does, through XCOM 2's own rules (the abilities
// XCOM 2 offers a unit now, GetGameRulesCache_Unit; ActivateAbility; the path solver and GameStateMoveUnitSingle; the end of
// the turn as the player ends it), one action at a time, each once the game has shown the last (the visualizer idle).
// Each unit in turn, its first rule that applies:
//   1. heal a badly wounded squadmate in reach (a defensive ability on an ally: a medikit's, a perk's);
//   2. a grenade or other area attack that catches two aliens or more and no squadmate;
//   3. reload an empty weapon;
//   4. the best shot or targeted ability at an alien: hit chance, more for a likely kill, a little more for an ability that
//      is not the plain shot (so that perks get used);
//   5. with action points to move and no shot worth taking: move, toward the nearest alien (where pods wait) or, with
//      aliens in sight, to cover at a fair distance, keeping near the squad, preferring high cover;
//   6. overwatch, else hunker down; else done for the turn.
// Every decision goes to the log ("LongWarX2: autoplay: …") and is counted by ability (stats).
class LWX2AutoPlay extends Actor;

var bool bOn;
/** Per unit this turn: actions taken (a unit is done after MaxActions, or when nothing applies). */
var array<int> ActedIDs, ActedCounts, DoneIDs;
var int TurnSeen, Turns, Actions, Failures;
var array<name> UsedNames;
var array<int> UsedCounts;
/** The abilities XCOM 2 offered the bot's units (usable then), for those it never used: what its rules leave untried. */
var array<name> OfferedNames;
/** Each soldier's alien to hunt (unit, alien), kept until it dies or cannot be got nearer: else two soldiers turned between
 *  two Chryssalids, back and forth over the same tiles for sixty turns (the twelfth run). */
var array<int> HuntUnits, HuntAliens;
var float IdleSince;
var string LastLine;
/** Why the last unit's Act found nothing (logged when a unit is done with action points left). */
var string WhyIdle;
/** The reason handed to the overwatch or hunker that follows a move not taken (logged with it). */
var string LastWhy;

const MaxActions = 4;
/** A shot below this hit chance is passed over for moving or overwatch. */
const MinHit = 35;

static function LWX2AutoPlay Get(Actor Any)
{
	local LWX2AutoPlay A;

	foreach Any.AllActors(class'LWX2AutoPlay', A)
		return A;
	return Any.Spawn(class'LWX2AutoPlay');
}

function SetOn(bool On)
{
	bOn = On;
	if (On)
		SetTimer(0.25, true, nameof(Step));
	else
	{
		ClearTimer(nameof(Step));
		// (Once a mission, as the runner turns it off: what XCOM 2 offered its units that its rules never used.)
		`log("LongWarX2: autoplay: offered, never used:" @ Unused(), , 'LongWarX2');
	}
	`log("LongWarX2: autoplay" @ (On ? "on" : "off"), , 'LongWarX2');
}

function string Stats()
{
	local string S;
	local int i;

	S = "turns" @ Turns @ "actions" @ Actions @ "failed" @ Failures @ "| last:" @ LastLine @ "| by ability:";
	for (i = 0; i < UsedNames.Length; i++)
		S @= UsedNames[i] $ "=" $ UsedCounts[i];
	return S;
}

/** The abilities offered and never used, by name. */
function string Unused()
{
	local string S;
	local int i;

	for (i = 0; i < OfferedNames.Length; i++)
		if (UsedNames.Find(OfferedNames[i]) == INDEX_NONE)
			S @= string(OfferedNames[i]);
	return S;
}

function Note(XComGameState_Unit Unit, string What, optional name Ability)
{
	local int i;

	LastLine = Unit.GetFullName() $ ":" @ What;
	`log("LongWarX2: autoplay:" @ LastLine, , 'LongWarX2');
	if (Ability == '')
		return;
	i = UsedNames.Find(Ability);
	if (i == INDEX_NONE)
	{
		UsedNames.AddItem(Ability);
		UsedCounts.AddItem(0);
		i = UsedNames.Length - 1;
	}
	UsedCounts[i]++;
}

/** XCOM's turn, the game at rest: the next unit's next action, or the turn ended. */
function Step()
{
	local XComGameState_Player Player;
	local XComGameState_Unit Unit;
	local XComTacticalController Controller;
	local int k;

	if (!bOn || `TACTICALRULES == none || `TACTICALRULES.HasTacticalGameEnded())
		return;
	Player = XComGameState_Player(`XCOMHISTORY.GetGameStateForObjectID(`TACTICALRULES.GetCachedUnitActionPlayerRef().ObjectID));
	if (Player == none || Player.TeamFlag != eTeam_XCom)
		return;
	// (The game showing what happened, or a screen over the mission waiting on the player: wait.)
	if (!class'XComGameStateVisualizationMgr'.static.VisualizerIdleAndUpToDateWithHistory())
	{
		IdleSince = WorldInfo.TimeSeconds;
		return;
	}
	if (WorldInfo.TimeSeconds - IdleSince < 0.5)
		return;
	if (Player.PlayerTurnCount != TurnSeen)
	{
		TurnSeen = Player.PlayerTurnCount;
		Turns++;
		ActedIDs.Length = 0;
		ActedCounts.Length = 0;
		DoneIDs.Length = 0;
	}
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
	{
		if (Unit.GetTeam() != eTeam_XCom || Unit.bRemovedFromPlay || !Unit.IsAlive() || Unit.IsIncapacitated() || Unit.ActionPoints.Length == 0
			|| XGUnit(Unit.GetVisualizer()) == none || DoneIDs.Find(Unit.ObjectID) != INDEX_NONE)
			continue;
		k = ActedIDs.Find(Unit.ObjectID);
		if (k == INDEX_NONE)
		{
			ActedIDs.AddItem(Unit.ObjectID);
			ActedCounts.AddItem(0);
			k = ActedIDs.Length - 1;
		}
		if (ActedCounts[k] >= MaxActions || !Act(Unit))
		{
			// (Why a unit with action points left does nothing, once a turn: a goal it does not see, no path.)
			if (ActedCounts[k] < MaxActions)
				Note(Unit, "done with" @ Unit.ActionPoints.Length @ "action points:" @ WhyIdle);
			DoneIDs.AddItem(Unit.ObjectID);
			continue;
		}
		ActedCounts[k]++;
		Actions++;
		IdleSince = WorldInfo.TimeSeconds;
		return;
	}
	// Everyone done: the turn ended as the player ends it.
	Controller = XComTacticalController(GetALocalPlayerController());
	if (Controller != none)
	{
		`log("LongWarX2: autoplay: turn" @ TurnSeen @ "ended", , 'LongWarX2');
		Controller.PerformEndTurn(ePlayerEndTurnType_PlayerInput);
		IdleSince = WorldInfo.TimeSeconds + 2;
	}
}

/** The abilities usable now noted as offered (their template names). */
function Offered(GameRulesCache_Unit Cache)
{
	local AvailableAction Action;
	local XComGameState_Ability Ability;

	foreach Cache.AvailableActions(Action)
	{
		if (Action.AvailableCode != 'AA_Success')
			continue;
		Ability = XComGameState_Ability(`XCOMHISTORY.GetGameStateForObjectID(Action.AbilityObjectRef.ObjectID));
		// (Only what a player sees on the ability bar: not the passives and the game's own (Panicked, the stat carriers).)
		if (Ability == none || Ability.GetMyTemplate() == none || Ability.GetMyTemplate().bIsPassive
			|| Ability.GetMyTemplate().eAbilityIconBehaviorHUD == eAbilityIconBehavior_NeverShow)
			continue;
		if (OfferedNames.Find(Ability.GetMyTemplateName()) == INDEX_NONE)
			OfferedNames.AddItem(Ability.GetMyTemplateName());
	}
}

/** The unit's next action by the rules above; false if none applies. */
function bool Act(XComGameState_Unit Unit)
{
	local GameRulesCache_Unit Cache;
	local array<StateObjectReference> Seen;

	WhyIdle = "nothing applies";
	if (!`TACTICALRULES.GetGameRulesCache_Unit(Unit.GetReference(), Cache))
	{
		WhyIdle = "XCOM 2 offers it no abilities (no rules cache)";
		return false;
	}
	class'X2TacticalVisibilityHelpers'.static.GetAllVisibleEnemyUnitsForUnit(Unit.ObjectID, Seen);
	Offered(Cache);
	if (Heal(Unit, Cache))
		return true;
	if (Seen.Length > 0 && AreaAttack(Unit, Cache))
		return true;
	if (Reload(Unit, Cache))
		return true;
	if (Seen.Length > 0 && Shoot(Unit, Cache, MinHit))
		return true;
	// (A mission's own goals: the VIP evacuating, soldiers out once no alien is left, an objective's interaction.)
	// (Soldiers leave once no alien is left and no VIP is still to be got out; the VIP at once.)
	if ((!Unit.IsSoldier() || (!AnyAlienAlive() && !VIPOnField())) && Named(Unit, Cache, "Evac", true))
		return true;
	if (Seen.Length == 0 && Interact(Unit, Cache))
		return true;
	// (Run & Gun before the move while hunting with nothing in sight: the dash and still a shot; never used in nine runs.)
	if (Seen.Length == 0 && Unit.IsSoldier() && Unit.ActionPoints.Length >= 2 && AnyAlienAlive() && Named(Unit, Cache, "RunAndGun", true))
		return true;
	if (Unit.ActionPoints.Length > 0 && MoveOn(Unit, Seen.Length > 0))
		return true;
	if (Seen.Length > 0 && Shoot(Unit, Cache, 1))
		return true;
	// (With the reason no move was taken, so a stalemate's log names the alien out of reach and where.)
	LastWhy = WhyIdle;
	return Named(Unit, Cache, "Overwatch") || Named(Unit, Cache, "HunkerDown");
}

static function bool AnyAlienAlive()
{
	local XComGameState_Unit U;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', U)
		if (U.GetTeam() == eTeam_Alien && U.IsAlive() && !U.bRemovedFromPlay && !U.GetMyTemplate().bIsCosmetic)
			return true;
	return false;
}

static function bool VIPOnField()
{
	local XComGameState_Unit U;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', U)
		if (U.IsAlive() && !U.bRemovedFromPlay && InStr(string(U.GetMyTemplateName()), "VIP") != INDEX_NONE)
			return true;
	return false;
}

/** The mission's own goal with no alien to go for: a VIP not yet XCOM's (a soldier is to reach them), else XCOM's evac zone
 *  (the VIP to the Skyranger; the squad out). */
function bool GoalTile(XComGameState_Unit Unit, out TTile Goal, out string GoalName)
{
	local XComGameState_Unit U;
	local XComGameState_EvacZone Zone;

	if (Unit.IsSoldier())
		foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', U)
			if (U.IsAlive() && !U.bRemovedFromPlay && U.GetTeam() != eTeam_XCom && U.GetTeam() != eTeam_Alien && InStr(string(U.GetMyTemplateName()), "VIP") != INDEX_NONE)
			{
				Goal = U.TileLocation;
				GoalName = "the VIP";
				return true;
			}
	Zone = class'XComGameState_EvacZone'.static.GetEvacZone(eTeam_XCom);
	if (Zone != none)
	{
		Goal = Zone.CenterLocation;
		GoalName = "the evac zone";
		return true;
	}
	return false;
}

static function X2AbilityTemplate TemplateOf(AvailableAction Action)
{
	local XComGameState_Ability Ability;

	Ability = XComGameState_Ability(`XCOMHISTORY.GetGameStateForObjectID(Action.AbilityObjectRef.ObjectID));
	return Ability != none ? Ability.GetMyTemplate() : none;
}

function bool Use(XComGameState_Unit Unit, AvailableAction Action, int TargetIndex, string What, optional array<vector> At)
{
	local X2AbilityTemplate T;

	T = TemplateOf(Action);
	if (!class'XComGameStateContext_Ability'.static.ActivateAbility(Action, TargetIndex, At))
	{
		Failures++;
		Note(Unit, "FAILED" @ T.DataName @ What);
		return false;
	}
	Note(Unit, T.DataName @ What @ ((LastWhy != "" && (InStr(Caps(string(T.DataName)), "OVERWATCH") != INDEX_NONE || InStr(Caps(string(T.DataName)), "HUNKER") != INDEX_NONE)) ? "(no move: " $ LastWhy $ ")" : ""), T.DataName);
	LastWhy = "";
	return true;
}

/** 1: a squadmate under 60% of their health, healed by a defensive ability that targets them. */
function bool Heal(XComGameState_Unit Unit, GameRulesCache_Unit Cache)
{
	local AvailableAction Action;
	local X2AbilityTemplate T;
	local XComGameState_Unit Ally;
	local int i;

	foreach Cache.AvailableActions(Action)
	{
		T = TemplateOf(Action);
		if (Action.AvailableCode != 'AA_Success' || T == none || T.Hostility != eHostility_Defensive
			|| (InStr(Caps(string(T.DataName)), "HEAL") == INDEX_NONE && InStr(Caps(string(T.DataName)), "MEDIKIT") == INDEX_NONE))
			continue;
		for (i = 0; i < Action.AvailableTargets.Length; i++)
		{
			Ally = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Action.AvailableTargets[i].PrimaryTarget.ObjectID));
			if (Ally != none && Ally.GetTeam() == eTeam_XCom && Ally.IsAlive() && Ally.GetCurrentStat(eStat_HP) < 0.6 * Ally.GetMaxStat(eStat_HP))
				return Use(Unit, Action, i, "on" @ Ally.GetFullName() @ "at" @ int(Ally.GetCurrentStat(eStat_HP)) $ "/" $ int(Ally.GetMaxStat(eStat_HP)));
		}
	}
	return false;
}

/** 2: an area attack aimed at an alien, catching two aliens or more and no squadmate. */
function bool AreaAttack(XComGameState_Unit Unit, GameRulesCache_Unit Cache)
{
	local AvailableAction Action;
	local X2AbilityTemplate T;
	local XComGameState_Ability Ability;
	local XComGameState_Unit Enemy, Hit;
	local AvailableTarget Area;
	local array<vector> At;
	local vector Loc;
	local TTile EnemyTile;
	local int Aliens, Friends, i;

	foreach Cache.AvailableActions(Action)
	{
		T = TemplateOf(Action);
		if (Action.AvailableCode != 'AA_Success' || T == none || T.Hostility != eHostility_Offensive || T.AbilityMultiTargetStyle == none
			|| X2AbilityTarget_Cursor(T.AbilityTargetStyle) == none)
			continue;
		Ability = XComGameState_Ability(`XCOMHISTORY.GetGameStateForObjectID(Action.AbilityObjectRef.ObjectID));
		foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Enemy)
		{
			if (Enemy.GetTeam() != eTeam_Alien || !Enemy.IsAlive() || Enemy.bRemovedFromPlay)
				continue;
			EnemyTile = Enemy.TileLocation;
			if (!class'X2TacticalVisibilityHelpers'.static.CanUnitSeeLocation(Unit.ObjectID, EnemyTile))
				continue;
			Loc = `XWORLD.GetPositionFromTileCoordinates(Enemy.TileLocation);
			Area.PrimaryTarget.ObjectID = 0;
			Area.AdditionalTargets.Length = 0;
			T.AbilityMultiTargetStyle.GetMultiTargetsForLocation(Ability, Loc, Area);
			Aliens = 0;
			Friends = 0;
			for (i = 0; i < Area.AdditionalTargets.Length; i++)
			{
				Hit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Area.AdditionalTargets[i].ObjectID));
				if (Hit == none || !Hit.IsAlive())
					continue;
				if (Hit.GetTeam() == eTeam_XCom)
					Friends++;
				else if (Hit.GetTeam() == eTeam_Alien)
					Aliens++;
			}
			if (Aliens < 2 || Friends > 0)
				continue;
			// (Thrown within its range: a location the ability does not take fails, and the next rule goes on.)
			At.Length = 0;
			At.AddItem(Loc);
			if (Action.AvailableTargets.Length == 0)
				Action.AvailableTargets.Length = 1;
			Action.AvailableTargets[0] = Area;
			return Use(Unit, Action, 0, "at" @ Enemy.GetMyTemplateName() @ "catching" @ Aliens @ "aliens", At);
		}
	}
	return false;
}

/** 3: an empty weapon reloaded. */
function bool Reload(XComGameState_Unit Unit, GameRulesCache_Unit Cache)
{
	local XComGameState_Item Weapon;

	Weapon = Unit.GetItemInSlot(eInvSlot_PrimaryWeapon);
	if (Weapon == none || Weapon.Ammo > 0 || Weapon.GetClipSize() <= 0)
		return false;
	return Named(Unit, Cache, "Reload");
}

/** 4: the best targeted ability at an alien, at least Min% to hit (or one that does not roll to hit). */
function bool Shoot(XComGameState_Unit Unit, GameRulesCache_Unit Cache, int Min)
{
	local AvailableAction Action, BestAction;
	local X2AbilityTemplate T;
	local XComGameState_Unit Target;
	local ShotBreakdown Breakdown;
	local int i, Hit, Score, BestScore, BestIndex, BestHit;
	local string BestTarget;

	BestScore = -1;
	foreach Cache.AvailableActions(Action)
	{
		T = TemplateOf(Action);
		if (Action.AvailableCode != 'AA_Success' || T == none || T.Hostility != eHostility_Offensive || X2AbilityTarget_Single(T.AbilityTargetStyle) == none
			|| T.AbilityMultiTargetStyle != none || InStr(string(T.DataName), "Overwatch") != INDEX_NONE)
			continue;
		for (i = 0; i < Action.AvailableTargets.Length; i++)
		{
			Target = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Action.AvailableTargets[i].PrimaryTarget.ObjectID));
			if (Target == none || Target.GetTeam() != eTeam_Alien || !Target.IsAlive())
				continue;
			Hit = class'XComGameState_Ability'.static.LookupShotBreakdown(Unit.GetReference(), Target.GetReference(), Action.AbilityObjectRef, Breakdown);
			// (An ability that does not roll to hit, Suppression and the like: a middling score, not a sure shot, or it crowds
			// out the shots: 15 Suppressions in one mission.)
			if (T.AbilityToHitCalc == none || X2AbilityToHitCalc_StandardAim(T.AbilityToHitCalc) == none)
				Hit = 45;
			if (Hit < Min)
				continue;
			// (A plain shot, the pistol's too, scores none extra; the weaker pistol a little less than the main weapon.)
			Score = Hit + (Target.GetCurrentStat(eStat_HP) <= 4 ? 25 : 0) + (IsPlainShot(T.DataName) ? 0 : 10) - (InStr(string(T.DataName), "Pistol") != INDEX_NONE ? 15 : 0);
			// (One that does not roll to hit kills nothing: below any shot the bot would take, so a 41% shot at a wounded
			// Sectoid is taken over Suppression; the ninth run's lone soldier suppressed one for sixty turns.)
			if (T.AbilityToHitCalc == none || X2AbilityToHitCalc_StandardAim(T.AbilityToHitCalc) == none)
				Score = MinHit - 5;
			if (Score > BestScore)
			{
				BestScore = Score;
				BestAction = Action;
				BestIndex = i;
				BestHit = Hit;
				BestTarget = string(Target.GetMyTemplateName()) @ "HP" @ int(Target.GetCurrentStat(eStat_HP));
			}
		}
	}
	if (BestScore < 0)
		return false;
	return Use(Unit, BestAction, BestIndex, "at" @ BestTarget @ "(" $ BestHit $ "%)");
}

/** An objective's interaction (a bomb's disarm, a hack, a relay …); not a door's, which toggles and so is always there
 *  (1,140 doors opened in one stalemate). */
function bool Interact(XComGameState_Unit Unit, GameRulesCache_Unit Cache)
{
	local AvailableAction Action;
	local X2AbilityTemplate T;

	foreach Cache.AvailableActions(Action)
	{
		T = TemplateOf(Action);
		if (Action.AvailableCode != 'AA_Success' || T == none || InStr(Caps(string(T.DataName)), "INTERACT") == INDEX_NONE
			|| InStr(Caps(string(T.DataName)), "DOOR") != INDEX_NONE || InStr(Caps(string(T.DataName)), "WINDOW") != INDEX_NONE)
			continue;
		return Use(Unit, Action, 0, "");
	}
	return false;
}

static function bool IsPlainShot(name N)
{
	return InStr(string(N), "StandardShot") != INDEX_NONE || InStr(string(N), "StandardFire") != INDEX_NONE;
}

/** An ability of that name (in part) with no target to choose, used if XCOM 2 allows it now. */
function bool Named(XComGameState_Unit Unit, GameRulesCache_Unit Cache, string Part, optional bool bExact)
{
	local AvailableAction Action;
	local X2AbilityTemplate T;

	foreach Cache.AvailableActions(Action)
	{
		T = TemplateOf(Action);
		if (Action.AvailableCode == 'AA_Success' && T != none && (bExact ? string(T.DataName) ~= Part : InStr(Caps(string(T.DataName)), Caps(Part)) != INDEX_NONE))
			return Use(Unit, Action, 0, "");
	}
	return false;
}

/**
 * 5: a move within one move's reach (the path solver's limit): toward the nearest alien when none is in sight (the pods);
 * with aliens in sight, to a tile some 8 tiles from the nearest; nearer the squad's middle, high cover best, low cover next.
 */
function bool MoveOn(XComGameState_Unit Unit, bool bEnemiesSeen)
{
	local XComGameState_Unit Other;
	local array<XComGameState_Unit> Aliens;
	local XComWorldData World;
	local TTile Goal;
	local vector Middle;
	local int Squad, k, j;
	local string GoalName, Whys;

	World = `XWORLD;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Other)
	{
		if (!Other.IsAlive() || Other.bRemovedFromPlay)
			continue;
		if (Other.GetTeam() == eTeam_XCom)
		{
			Middle += World.GetPositionFromTileCoordinates(Other.TileLocation);
			Squad++;
		}
		// (Not a cloaked Seeker: unseen, it is no goal a soldier can walk to; it shows itself to strike, and the squad holds:
		// the ninth run's landed UFO, the squad chasing one round the map for sixty turns.)
		else if (Other.GetTeam() == eTeam_Alien && !Other.IsUnitAffectedByEffectName('LW_SeekerCloak'))
		{
			// (Nearest first.)
			j = 0;
			while (j < Aliens.Length && Unit.TileDistanceBetween(Aliens[j]) <= Unit.TileDistanceBetween(Other))
				j++;
			Aliens.InsertItem(j, Other);
		}
	}
	if (Squad == 0)
	{
		WhyIdle = "no squad";
		return false;
	}
	Middle /= Squad;
	if (Aliens.Length > 0 && Unit.IsSoldier())
	{
		// (The nearest alien it can get nearer to, of the three nearest: one it cannot reach (stuck in a wall, out of sight
		// a tile away) had the squad overwatch beside it for sixty turns, the fifth run's council assault.)
		// (The alien hunted last first, while it lives.)
		j = HuntUnits.Find(Unit.ObjectID);
		if (j != INDEX_NONE)
			for (k = 0; k < Aliens.Length; k++)
				if (Aliens[k].ObjectID == HuntAliens[j])
				{
					Other = Aliens[k];
					Aliens.Remove(k, 1);
					Aliens.InsertItem(0, Other);
					break;
				}
		for (k = 0; k < Min(3, Aliens.Length); k++)
		{
			GoalName = string(Aliens[k].GetMyTemplateName()) @ "#" $ Aliens[k].ObjectID;
			if (MoveToward(Unit, Aliens[k].TileLocation, GoalName, Middle, bEnemiesSeen, true))
			{
				j = HuntUnits.Find(Unit.ObjectID);
				if (j == INDEX_NONE)
				{
					HuntUnits.AddItem(Unit.ObjectID);
					HuntAliens.AddItem(Aliens[k].ObjectID);
				}
				else
					HuntAliens[j] = Aliens[k].ObjectID;
				return true;
			}
			Whys $= (Whys != "" ? "; " : "") $ WhyIdle;
		}
		WhyIdle = Whys;
		return false;
	}
	if (!GoalTile(Unit, Goal, GoalName))
	{
		WhyIdle = "no goal (no alien, VIP or evac zone)";
		return false;
	}
	// (At the mission's goal already, within a tile of it: stay; its ability, Evac, comes from the rules above.)
	if (Abs(Unit.TileLocation.X - Goal.X) <= 1 && Abs(Unit.TileLocation.Y - Goal.Y) <= 1)
	{
		WhyIdle = "at" @ GoalName;
		return false;
	}
	return MoveToward(Unit, Goal, GoalName, Middle, bEnemiesSeen, Aliens.Length > 0);
}

/** The shortest way to a tile beside Goal, cut to what one move covers. Empty when there is none. */
function WayToward(XComGameState_Unit Unit, TTile Goal, out array<TTile> Way)
{
	local XComWorldData World;
	local array<TTile> Path, Best;
	local TTile T;
	local vector P;
	local int dx, dy, Reach;

	World = `XWORLD;
	for (dx = -1; dx <= 1; dx++)
		for (dy = -1; dy <= 1; dy++)
		{
			if (dx == 0 && dy == 0)
				continue;
			T = Goal;
			T.X += dx;
			T.Y += dy;
			P = World.GetPositionFromTileCoordinates(T);
			if (!World.GetFloorTileForPosition(P, T, true))
				continue;
			Path.Length = 0;
			if (!class'X2PathSolver'.static.BuildPath(Unit, Unit.TileLocation, T, Path, true) || Path.Length < 2)
				continue;
			if (Best.Length == 0 || Path.Length < Best.Length)
				Best = Path;
		}
	// (Nothing beside the goal to stand on: a floor tile further off, up to six tiles, from which a soldier would see it (a
	// Floater over a roof's edge, height 2, with no tile beside it; the eleventh run).)
	if (Best.Length < 2)
		NearWay(Unit, Goal, Best);
	// (No way to the goal at all: to the socket of a closed UFO door, the one nearest the goal it can reach; standing there
	// opens it (LWX2AlienDoors), and the way goes on through.)
	if (Best.Length < 2)
		DoorWay(Unit, Goal, Best);
	if (Best.Length < 2)
		return;
	// (XCOM 2 gives one move mobility ÷ 1.5 tiles (8 at 12), less one for the path's corners.)
	Reach = Max(2, int(Unit.GetCurrentStat(eStat_Mobility) / 1.5) - 1);
	if (Best.Length > Reach + 1)
		Best.Length = Reach + 1;
	Way = Best;
}

/** The shortest way to a floor tile within six of Goal (and within a floor or two of its height). */
function NearWay(XComGameState_Unit Unit, TTile Goal, out array<TTile> Way)
{
	local XComWorldData World;
	local array<TTile> Path;
	local TTile T;
	local vector P;
	local int dx, dy;

	World = `XWORLD;
	for (dx = -6; dx <= 6; dx += 2)
		for (dy = -6; dy <= 6; dy += 2)
		{
			T = Goal;
			T.X += dx;
			T.Y += dy;
			T.Z = Goal.Z + 2;
			P = World.GetPositionFromTileCoordinates(T);
			// (Only nearer the goal than the unit stands: else a soldier already beside an unseen Floater stepped between two
			// tiles near it, 9 25 and 11 25, for fifty-eight turns (the thirteenth run).)
			if (!World.GetFloorTileForPosition(P, T, true) || Abs(T.Z - Goal.Z) > 4
				|| Abs(T.X - Goal.X) + Abs(T.Y - Goal.Y) >= Abs(Unit.TileLocation.X - Goal.X) + Abs(Unit.TileLocation.Y - Goal.Y))
				continue;
			Path.Length = 0;
			if (!class'X2PathSolver'.static.BuildPath(Unit, Unit.TileLocation, T, Path, true) || Path.Length < 2)
				continue;
			if (Way.Length == 0 || Path.Length < Way.Length)
				Way = Path;
		}
}

/** The way to the socket of the closed alien door nearest Goal that the unit can reach. */
function DoorWay(XComGameState_Unit Unit, TTile Goal, out array<TTile> Way)
{
	local XComInteractiveLevelActor Door;
	local array<TTile> Tiles, Path;
	local array<name> Names;
	local float D, BestD;
	local int i;

	BestD = 1000000;
	foreach AllActors(class'XComInteractiveLevelActor', Door)
	{
		if (!class'LWX2AlienDoors'.static.IsAlienDoor(Door) || Door.IsOpenDoor())
			continue;
		Names.Length = 0;
		Tiles = class'LWX2AlienDoors'.static.SocketTiles(Door, Names);
		for (i = 0; i < Tiles.Length; i++)
		{
			D = Abs(Tiles[i].X - Goal.X) + Abs(Tiles[i].Y - Goal.Y) + 2 * Abs(Tiles[i].Z - Goal.Z);
			if (D >= BestD)
				continue;
			Path.Length = 0;
			if (!class'X2PathSolver'.static.BuildPath(Unit, Unit.TileLocation, Tiles[i], Path, true) || Path.Length < 2)
				continue;
			BestD = D;
			Way = Path;
		}
	}
}

/** One move toward a goal: the best tile within reach (nearer the goal; near the squad and in cover while fighting). */
function bool MoveToward(XComGameState_Unit Unit, TTile Goal, string GoalName, vector Middle, bool bEnemiesSeen, bool bHunting)
{
	local XComWorldData World;
	local XComCoverPoint Cover;
	local array<TTile> Path, BestPath;
	local TTile T;
	local vector P;
	local float Score, BestScore, Dist, ToGoal, Here;
	local int dx, dy;

	World = `XWORLD;
	Here = VSize(World.GetPositionFromTileCoordinates(Unit.TileLocation) - World.GetPositionFromTileCoordinates(Goal)) / 96.0;
	BestScore = -1000000;
	for (dx = -12; dx <= 12; dx += 2)
		for (dy = -12; dy <= 12; dy += 2)
		{
			T = Unit.TileLocation;
			T.X += dx;
			T.Y += dy;
			P = World.GetPositionFromTileCoordinates(T);
			if (!World.GetFloorTileForPosition(P, T, true))
				continue;
			P = World.GetPositionFromTileCoordinates(T);
			ToGoal = VSize(P - World.GetPositionFromTileCoordinates(Goal)) / 96.0;
			// (Hunting with nothing in sight: only a tile nearer the goal than this one, so a goal out of reach shows as
			// "no tile nearer" in the log instead of the squad pacing back and forth, the landed UFO's stalemate.)
			if (!bEnemiesSeen && ToGoal >= Here - 0.5)
				continue;
			Score = (bEnemiesSeen && bHunting) ? -Abs(ToGoal - 8) * 4 : -ToGoal * 4;
			Dist = VSize(P - Middle) / 96.0;
			// (Near the squad while fighting; free to go once the goal is the mission's own.)
			if (Dist > 6 && bHunting)
				Score -= (Dist - 6) * 3;
			// (Cover only while there is an alien to hide from: else it outweighs the goal, the VIP shuffling between two
			// covered tiles short of the evac zone.)
			if (bHunting && World.GetCoverPointAtFloor(P, Cover))
				Score += (Cover.Flags & 0x0F) != 0 ? ((Cover.Flags & 0xF0) == 0 ? 30 : 15) : 0;
			if (Score <= BestScore)
				continue;
			Path.Length = 0;
			if (!class'X2PathSolver'.static.BuildPath(Unit, Unit.TileLocation, T, Path, true) || Path.Length < 2)
				continue;
			BestScore = Score;
			BestPath = Path;
		}
	// (None nearer as the crow flies: the way itself, round a wall or through a door, its first stretch within one move.
	// An alien a tile off behind a building's wall, its door two tiles round, held the squad beside it for sixty turns: the
	// fifth campaign run's council assault on the Truckstop, whose door XCOM 2 paths through.)
	if (BestPath.Length < 2 && !bEnemiesSeen)
		WayToward(Unit, Goal, BestPath);
	if (BestPath.Length < 2)
	{
		WhyIdle = "no tile nearer" @ GoalName @ "at" @ Goal.X @ Goal.Y @ Goal.Z @ "within one move (" $ int(Here) @ "tiles away), nor a way";
		return false;
	}
	if (!XComTacticalController(GetALocalPlayerController()).GameStateMoveUnitSingle(XGUnit(Unit.GetVisualizer()), BestPath))
	{
		Failures++;
		Note(Unit, "FAILED move");
		return false;
	}
	T = BestPath[BestPath.Length - 1];
	Note(Unit, "move" @ (BestPath.Length - 1) @ "tiles to" @ T.X @ T.Y @ T.Z @ (bEnemiesSeen ? "(aliens in sight)" : "toward" @ GoalName), 'Move');
	return true;
}

defaultproperties
{
	TickGroup = TG_PostAsyncWork
}
