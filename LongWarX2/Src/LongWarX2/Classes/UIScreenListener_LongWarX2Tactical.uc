// In a tactical mission, for the experiments (features/hard-parts.md), each behind its switch:
// an Enemy Within unit shown beside the first soldier (experiment 1), and the effect on the
// tile data of the EW map part placed on the Tactical Quick Launch screen (LWX2PartPlacer,
// experiment 2). Both need the player's converted packages in the mod's Content.
class UIScreenListener_LongWarX2Tactical extends UIScreenListener config(LWAirWar);

var config bool ShowEWUnit;
var config bool PlaceEWMapPart;
/** The whole EW map in place of the generated one (instead of a part). */
var config bool PlaceEWMapWhole;
/** Long War's squad written into XCOM 2's alien encounters before the map loads (LWMissionSquads.ApplyTo). */
var config bool SquadsInEncounters;
/** In a campaign's mission, a button that ends it as won (WIN THIS MISSION: to try the strategy layer without playing the mission). */
var config bool ShowTestEndMission;
/** The part of the EW map (its coordinates): the pieces within the radius of the centre. */
var config vector PartCenter;
var config float PartRadius;
/** Where the part's centre goes, from the soldiers' spawn (its floor). */
var config vector PartOffset;
var int BoxedTries;
/** When no one of XCOM's was first seen standing (CheckSwept): the end waits for the game's rest a few seconds at most. */
var float SquadDownAt;
/** An empty objective line (its struct defaults), for LongWarObjectives. */
var ObjectiveDisplayInfo ObjectiveTemplate;
var bool bSwept;

event OnInit(UIScreen Screen)
{
	local XComUnitPawn Pawn;
	local LWX2EWUnitDisplay Display;

	if (UIMissionSummary(Screen) != none)
	{
		CountCivilians();
		class'LWExperience'.static.MissionOver();
		FieldSurgeon();
	}
	if (UITacticalHUD(Screen) == none)
		return;
	// Save Scum (second wave #5): a new random seed for a loaded game.
	class'LWX2SecondWave'.static.SaveScum();
	class'LWX2PerkProbe'.static.Start(Screen);
	// Damage Roulette (second wave #0): the weapons' spread as the campaign has it (LWX2SecondWave).
	class'LWX2SecondWave'.static.ApplyDamageRoulette();
	if (default.ShowTestEndMission && XGBattle_SP(`BATTLE) != none && !`BATTLE.m_kDesc.bIsTacticalQuickLaunch)
		AddEndButton(Screen);
	// A mission of the Long War Geoscape is won when its aliens are all dead or taken (lw-missions.md); so is any mission
	// on an EW map's own plot (the campaign's first did not count as one: its squad is not known yet when the HUD
	// comes up).
	`log("LongWarX2: missions: the HUD is up; Long War's squad" @ class'LWMissionSquads'.static.SquadNow().Length @ "aliens, on an EW map's own plot" @ class'LWX2EWMapPieces'.static.OnOwnPlot(), , 'LongWarX2');
	if (class'LWMissionSquads'.static.SquadNow().Length > 0 || class'LWX2EWMapPieces'.static.OnOwnPlot())
	{
		bSwept = false;
		Screen.SetTimer(2.0, true, nameof(CheckSwept), self);
		NoTimer();
		// On XCOM 2's maps: the aliens that came given Long War's species and stats; the squad's aliens whose pods found no room.
		class'LWMissionSquads'.static.SpeciesForEncounters();
		class'LWMissionSquads'.static.TopUp();
		class'LWMeld'.static.Place();
		class'LWFatigue'.static.MarkAllIn();
	}
	foreach Screen.WorldInfo.AllActors(class'LWX2EWUnitDisplay', Display)
		return;
	foreach Screen.WorldInfo.AllActors(class'XComUnitPawn', Pawn)
	{
		if (XComHumanPawn(Pawn) != none)
			break;
	}
	`log("LongWarX2: tactical HUD; first soldier pawn" @ Pawn, , 'LongWarX2');
	if (Pawn == none)
		return;
	// (The base's grade cleared on any map: EW's maps set their own, LWX2EWMapPieces.UseEWAtmosphere.)
	class'LWX2EWMapPieces'.static.ClearGrade(Screen);
	// Long War's species named as EW's (LWX2Species; again here, where the mod's words are surely read).
	class'LWX2Species'.static.NameCopies();
	// On an Enemy Within map, Long War's pods at its places (lw-missions.md, step 2).
	if (class'LWX2EWMapPieces'.static.HasMap())
	{
		// XCOM 2's geometry that arrived after the map was placed (or was shown again since), hidden; on the EW map's own
		// plot there is none (and its pieces are XCOM 2 level actors themselves).
		if (!class'LWX2EWMapPieces'.static.OnOwnPlot())
			`log("LongWarX2: EW map: at the battle's start," @ class'LWX2PartPlacer'.static.HideForeign(Screen, `XWORLD) @ "of XCOM 2's actors hidden (again)", , 'LongWarX2');
		if (class'LWX2EWMapPieces'.static.OnOwnPlot() && class'LWX2PartPlacer'.default.CacheBuildingFloors)
			`log("LongWarX2: EW map: at the battle's start," @ class'LWX2PartPlacer'.static.CacheBuildings(Screen) @ "buildings' floors cached," @ class'LWX2PartPlacer'.static.ShowBuildings(Screen) @ "of their actors shown", , 'LongWarX2');
		// EW's own sun and no sky's blue in place of XCOM 2's environment (features/ew-lightmaps.md).
		`log("LongWarX2: EW map:" @ class'LWX2EWMapPieces'.static.UseEWAtmosphere(Screen), , 'LongWarX2');
		// (EW's static lights in the plot, in its light maps already: on the units only.)
		`log("LongWarX2: EW map:" @ class'LWX2EWMapPieces'.static.BakedLightsUnitsOnly(Screen) @ "of EW's static lights on the units only", , 'LongWarX2');
		// EW's doors (XComInteractiveLevelActors in the plot) known to the tile data, so paths go through them.
		if (class'LWX2EWMapPieces'.static.OnOwnPlot())
			`log("LongWarX2: EW map: at the battle's start," @ class'LWX2PartPlacer'.static.RegisterDoors(Screen) @ "doors added to the tile data;" @ class'LWX2PartPlacer'.static.WallToughness(Screen), , 'LongWarX2');
		// (The fog of war is set before the battle, at the dropship: changed while it is being drawn, the game died now and
		// then right here, on the person's machine.)
		class'LWMissionSquads'.static.SpawnAtEWPods();
		class'LWMissionSquads'.static.SpawnCivilians();
		// Enemy Within's bodies on the aliens already on the field (a loaded battle; the pods spawned get theirs as they come).
		`log("LongWarX2: EW bodies:" @ class'LWX2EWBodies'.static.ApplyAll() @ "units given Enemy Within's body", , 'LongWarX2');
		// Soldiers boxed in by EW's walls moved out, once their paths are known.
		BoxedTries = 0;
		Screen.SetTimer(3.0, true, nameof(FreeBoxedIn), self);
	}
	if (default.PlaceEWMapPart || class'LWX2EWMapPieces'.static.HasMap())
	{
		ReportMapPart(Screen, Pawn);
		Screen.SetTimer(40.0, false, nameof(ReportReach), self);
	}
	if (!default.ShowEWUnit)
		return;
	Display = Screen.WorldInfo.Spawn(class'LWX2EWUnitDisplay');
	if (!Display.ShowBeside(Pawn))
		Display.Destroy();
}

/** For development (experiment 4): a button that ends a campaign's mission as won, through the ruleset, as XCOM 2's cheat does. */
function AddEndButton(UIScreen Screen)
{
	local UIButton Button;

	Button = Screen.Spawn(class'UIButton', Screen);
	Button.InitButton('LWX2EndMission', "LONG WAR: WIN THIS MISSION", OnEndMission);
	Button.SetPosition(40, 200);
}

function OnEndMission(UIButton Button)
{
	TestWin();
}

/** For development: the mission ended as won (its button; LWX2Control's "win"). */
/**
 * Long War's missions have no turn limit: XCOM 2's mission timer suspended for the whole mission, as War of the Chosen
 * suspends it while the squad is concealed. Missions whose timer is their point refuse it (XCOM 2's
 * DisallowUITimerSuspension). Once a mission (the HUD can come up again after a load).
 */
static function NoTimer()
{
	local XComGameState NewGameState;
	local XComGameState_UITimer Timer;

	Timer = XComGameState_UITimer(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_UITimer', true));
	if (Timer != none && Timer.IsSuspended())
		return;
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2: no mission timer");
	class'XComGameState_UITimer'.static.SuspendTimer(false, NewGameState);
	`TACTICALRULES.SubmitGameState(NewGameState);
	`log("LongWarX2: missions: XCOM 2's mission timer suspended (Long War's missions have none)", , 'LongWarX2');
}

/**
 * Long War's Field Surgeon (XGBattle_SP.PutSoldiersOnDropship): with a soldier who has it coming home (alive, not
 * critically wounded, not left behind), every soldier coming home so heals as if their lowest health in the mission had
 * been one higher; more than one such medic gives no more. XCOM 2 heals from LowestHP when the summary is closed
 * (XComGameState_Unit.EndTacticalHealthMod), so it is raised here, as the summary opens.
 */
static function FieldSurgeon()
{
	local XComGameState_Unit Unit;
	local XComGameState NewGameState;
	local array<XComGameState_Unit> Home;
	local bool bSurgeon;
	local int n;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
	{
		if (!Unit.IsSoldier() || Unit.GetTeam() != eTeam_XCom || !Unit.IsAlive() || Unit.IsBleedingOut() || Unit.IsUnconscious() || Unit.bCaptured)
			continue;
		Home.AddItem(Unit);
		if (Unit.HasSoldierAbility('LW_FieldSurgeon'))
			bSurgeon = true;
	}
	if (!bSurgeon)
		return;
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2: Field Surgeon");
	foreach Home(Unit)
	{
		if (Unit.LowestHP >= Unit.HighestHP)
			continue;
		Unit = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', Unit.ObjectID));
		Unit.LowestHP += 1;
		`log("LongWarX2: perks: Field Surgeon:" @ Unit.GetFullName() @ "heals as from" @ Unit.LowestHP @ "of" @ Unit.HighestHP, , 'LongWarX2');
		n++;
	}
	if (n > 0)
		`XCOMHISTORY.AddGameStateToHistory(NewGameState);
	else
		`XCOMHISTORY.CleanupPendingGameState(NewGameState);
}

/**
 * A Long War terror mission ended: its civilians counted for Long War's result (XComGameState_LWStrategy.TerrorWon). The
 * civilians of this mission are those with a pawn here (the dead keep theirs); Faceless posing as civilians are not counted.
 */
static function CountCivilians()
{
	local XComGameState_LWStrategy S;
	local XComGameState_Unit Unit;
	local XComGameState NewGameState;
	local int All, Saved;

	S = class'XComGameState_LWStrategy'.static.Get();
	if (S == none || S.PendingKind != 4 || S.PendingCivilians >= 0)
		return;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
	{
		if (Unit.GetMyTemplate() == none || !Unit.GetMyTemplate().bIsCivilian || Unit.GetMyTemplateName() == 'FacelessCivilian' || Unit.GetVisualizer() == none)
			continue;
		All++;
		if (Unit.IsAlive())
			Saved++;
	}
	`log("LongWarX2: missions: terror mission over," @ Saved @ "of" @ All @ "civilians alive", , 'LongWarX2');
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2: civilians counted");
	S = XComGameState_LWStrategy(NewGameState.ModifyStateObject(class'XComGameState_LWStrategy', S.ObjectID));
	S.PendingCivilians = All;
	S.PendingCiviliansSaved = Saved;
	// The tactical game has ended: its rules take no more changes, the history does.
	`XCOMHISTORY.AddGameStateToHistory(NewGameState);
}

/**
 * Long War's missions get no reinforcements: XCOM 2's reinforcement spawners (ADVENT, called by its missions' kismet)
 * waiting to land have their countdown put out of reach. One that lands at once (countdown 0) is not caught.
 */
static function NoReinforcements()
{
	local XComGameState_AIReinforcementSpawner Spawner;
	local XComGameState NewGameState;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_AIReinforcementSpawner', Spawner)
	{
		if (Spawner.Countdown <= 0 || Spawner.Countdown >= 90 || Spawner.SpawnedUnitIDs.Length > 0)
			continue;
		if (NewGameState == none)
			NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2: no reinforcements");
		Spawner = XComGameState_AIReinforcementSpawner(NewGameState.ModifyStateObject(class'XComGameState_AIReinforcementSpawner', Spawner.ObjectID));
		`log("LongWarX2: missions: XCOM 2's reinforcements (" $ Spawner.SpawnInfo.EncounterID $ ", in" @ Spawner.Countdown @ "turns) held back", , 'LongWarX2');
		Spawner.Countdown = 99;
	}
	if (NewGameState != none)
		`TACTICALRULES.SubmitGameState(NewGameState);
}

/**
 * Long War's rule for its missions: when the aliens that came are all dead or taken (none alive on the field, after
 * at least one was there), the mission is won, as by the test button (XCOM 2's objectives counted as done). XCOM 2
 * leaves victory to each mission's kismet, which on an Enemy Within map has nothing to act on.
 */
/** Whether any alien unit is in the mission's history, alive or dead. */
static function bool AnyAlienEver()
{
	local XComGameState_Unit Unit;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
		if (Unit.GetTeam() == eTeam_Alien)
			return true;
	return false;
}

/** Whether XCOM had units on the field and none of them stands there now (dead, incapacitated, or gone from play). */
static function bool SquadDown()
{
	local XComGameState_Unit Unit;
	local int Came;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
	{
		if (Unit.GetTeam() != eTeam_XCom || Unit.GetMyTemplate().bIsCosmetic)
			continue;
		Came++;
		if (Unit.IsAlive() && !Unit.IsIncapacitated() && !Unit.bRemovedFromPlay)
			return false;
	}
	return Came > 0;
}

function CheckSwept()
{
	local XComGameState_Unit Unit;
	local int Came, Alive;

	if (bSwept || `TACTICALRULES == none || `TACTICALRULES.HasTacticalGameEnded())
		return;
	// (Restart Mission: XCOM 2 puts the mission's start back into the history after the HUD has come up, and the pods
	// spawned then were gone with it, the mission left without aliens, aek 2026-11-23 (features/e2e-tests.md). No alien
	// ever on the field: Long War's squad spawned now.)
	if (class'LWX2EWMapPieces'.static.HasMap() && !AnyAlienEver())
	{
		`log("LongWarX2: missions: no alien on the field (the mission restarted): Long War's squad spawned again", , 'LongWarX2');
		class'LWMissionSquads'.static.SpawnAtEWPods();
		class'LWMissionSquads'.static.SpawnCivilians();
		class'LWMeld'.static.Place();
	}
	// No one of XCOM's left standing on the field: the mission lost, as EW ends it (dead, bleeding out or unconscious;
	// the rest evacuated). XCOM 2 leaves that to each mission's kismet too, and on an EW map nothing ended it: the turns
	// cycled with no XCOM unit for ever (autoplay's first mission, 2026-11-28).
	// (Either end only once the game has shown what happened and is at rest: ended the moment the last soldier fell, their
	// ragdoll settled during the move to the strategy layer and submitted a tactical game state XCOM 2 never took into its
	// history ("Game State Created but Never Added to History: eGameRule_SyncTileLocationToCorpse"), and the strategy map
	// crashed a second after loading: both of the fourth campaign run's crashes, 2026-11-29. Checked again in two seconds.)
	// (At rest, or eight seconds on, ragdolls long settled: with no one of XCOM's left the turns cycle with the visualizer
	// busy at every change of player, and the end, waiting for an idle moment, never came: the fifth campaign run's council
	// rescue cycled 1,100 rounds after the squad evacuated, 2026-11-30.)
	if (!SquadDown())
		SquadDownAt = 0;
	else if (SquadDownAt == 0)
		SquadDownAt = class'WorldInfo'.static.GetWorldInfo().TimeSeconds;
	if (SquadDown() && !class'XComGameStateVisualizationMgr'.static.VisualizerIdleAndUpToDateWithHistory()
		&& class'WorldInfo'.static.GetWorldInfo().TimeSeconds - SquadDownAt < 8)
		return;
	if (SquadDown())
	{
		// (Everyone evacuated: the mission's own objective first, whose evacuation may be its win (the VIP or the
		// operative out and the squad after them, the hive's run, the Deluge's transport), as in EW; else lost.)
		class'LWX2CouncilVIP'.static.Update();
		class'LWX2CovertExtraction'.static.Update();
		class'LWX2ChryssalidHive'.static.Update();
		class'LWX2Deluge'.static.Update();
		if (`TACTICALRULES.HasTacticalGameEnded())
			return;
		`log("LongWarX2: missions: no one of XCOM's left standing: the mission is lost", , 'LongWarX2');
		`TACTICALRULES.EndBattle(XGBattle_SP(`BATTLE).GetAIPlayer());
		return;
	}
	NoReinforcements();
	LongWarObjectives();
	class'X2Effect_LWRespirator'.static.Update();
	// Critical wounds counted for Long War's fatigue (LWFatigue.CountCriticalWounds).
	class'LWFatigue'.static.CountCriticalWounds();
	// A variant level's gated alien drops (LWX2LevelDrops).
	class'LWX2LevelDrops'.static.Update();
	// Zombies and their Chryssalid eggs (LWX2Zombies).
	class'LWX2Zombies'.static.Update();
	// EW's UFO doors opening for a unit beside them, as EW's do (XCOM 2 paths through none closed; LWX2AlienDoors).
	if (class'LWX2EWMapPieces'.static.HasMap())
		class'LWX2AlienDoors'.static.Get(class'WorldInfo'.static.GetWorldInfo()).Update();
	// Bioelectric Skin's reveal (LWX2Bioelectric).
	class'LWX2Bioelectric'.static.Update();
	// EW's radar, made once a soldier of the squad has a Motion Tracker or Bioelectric Skin (UILWEWRadar).
	if (SquadHasRadar())
		class'UILWEWRadar'.static.Ensure(`PRES);
	// Meld canisters hidden in the fog until seen, without Recon (second wave #29; LWMeld).
	class'LWMeld'.static.Reveal();
	// Red Fog (second wave #6): the hurt slowed and less sure (LWX2SecondWave).
	class'LWX2SecondWave'.static.UpdateRedFog();
	// Green Fog (second wave #30): XCOM's aim and will worn down turn by turn.
	class'LWX2SecondWave'.static.UpdateGreenFog();
	// A council bomb disposal (LWX2CouncilBomb): its timer, and no victory until the bomb is disarmed.
	if (!class'LWX2CouncilBomb'.static.Update())
		return;
	// A council extraction or rescue (LWX2CouncilVIP): the VIP, and no victory until they got away.
	if (!class'LWX2CouncilVIP'.static.Update())
		return;
	// EXALT's covert extraction (LWX2CovertExtraction): the operative, the relays, and no victory until they are out.
	if (!class'LWX2CovertExtraction'.static.Update())
		return;
	// EXALT's data recovery (LWX2DataRecovery): the areas, the waves, and no victory before the last has come.
	if (!class'LWX2DataRecovery'.static.Update())
		return;
	// The council's Chryssalid hive (LWX2ChryssalidHive): its objectives and spawns, and no victory before the air strike.
	if (!class'LWX2ChryssalidHive'.static.Update())
		return;
	// Progeny's Deluge (LWX2Deluge): the collapse, the valves and their drops, and no victory before the transport is secured.
	if (!class'LWX2Deluge'.static.Update())
		return;
	// Progeny's Furies (LWX2Furies): the alarm and the execution, and no victory before the console is disarmed.
	if (!class'LWX2Furies'.static.Update())
		return;
	// The HQ assault (LWX2HQAssault): its level's Kismet and wave system, and no victory before they release it.
	if (!class'LWX2HQAssault'.static.Update())
		return;
	// The Temple Ship (LWX2TempleShip): its arenas, swarms and boss, and no victory before the Uber Ethereal is dead.
	if (!class'LWX2TempleShip'.static.Update())
		return;
	// Units that came after the pods (a Chryssalid's zombie, a spawn of XCOM 2's) given their EW body too.
	class'LWX2EWBodies'.static.ApplyAll();
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
	{
		if (Unit.GetTeam() != eTeam_Alien || Unit.GetMyTemplate().bIsCosmetic)
			continue;
		Came++;
		if (Unit.IsAlive() && !Unit.bRemovedFromPlay)
			Alive++;
	}
	if (Came == 0 || Alive > 0)
		return;
	// (The last alien's death shown and its body at rest first, as for a lost squad above.)
	if (!class'XComGameStateVisualizationMgr'.static.VisualizerIdleAndUpToDateWithHistory())
		return;
	bSwept = true;
	if (HUD() != none)
		HUD().ClearTimer(nameof(CheckSwept), self);
	`log("LongWarX2: missions: all" @ Came @ "aliens dead or taken: the mission is won", , 'LongWarX2');
	TestWin();
}

/**
 * On an Enemy Within map, the objective list shows Long War's objective in place of the XCOM 2 mission's (a device to
 * protect, charges to plant: things that are not on the map), each time XCOM 2's kismet writes its own. Not on a terror
 * mission: XCOM 2's terror objective counts the civilians, as Long War's does.
 */
static function LongWarObjectives()
{
	local XComGameState_ObjectivesList List;
	local XComGameState_BattleData Battle;
	local ObjectiveDisplayInfo Info;
	local XComGameState NewGameState;
	local bool bOurs, bOthers;
	local string Label;

	if (!class'LWX2EWMapPieces'.static.HasMap())
		return;
	Label = class'LWX2CouncilBomb'.static.ObjectiveText() != "" ? class'LWX2CouncilBomb'.static.ObjectiveText() : "Kill or capture every alien";
	if (class'LWX2CouncilVIP'.static.ObjectiveText() != "")
		Label = class'LWX2CouncilVIP'.static.ObjectiveText();
	if (class'LWX2CovertExtraction'.static.ObjectiveText() != "")
		Label = class'LWX2CovertExtraction'.static.ObjectiveText();
	if (class'LWX2DataRecovery'.static.ObjectiveText() != "")
		Label = class'LWX2DataRecovery'.static.ObjectiveText();
	if (class'LWX2ChryssalidHive'.static.ObjectiveText() != "")
		Label = class'LWX2ChryssalidHive'.static.ObjectiveText();
	if (class'LWX2Deluge'.static.ObjectiveText() != "")
		Label = class'LWX2Deluge'.static.ObjectiveText();
	if (class'LWX2Furies'.static.ObjectiveText() != "")
		Label = class'LWX2Furies'.static.ObjectiveText();
	if (class'LWX2TempleShip'.static.ObjectiveText() != "")
		Label = class'LWX2TempleShip'.static.ObjectiveText();
	if (class'LWX2HQAssault'.static.ObjectiveText() != "")
		Label = class'LWX2HQAssault'.static.ObjectiveText();
	Battle = XComGameState_BattleData(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_BattleData'));
	if (Battle == none || Battle.MapData.ActiveMission.sType == "Terror")
		return;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_ObjectivesList', List)
		break;
	if (List != none)
	{
		foreach List.ObjectiveDisplayInfos(Info)
		{
			if (Info.MissionType == "LongWarX2" && Info.DisplayLabel == Label)
				bOurs = true;
			else if (!Info.GPObjective)
				bOthers = true;
		}
		if (bOurs && !bOthers)
			return;
	}
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2: Long War's objective");
	// The mission's own objective map has no kismet, so nothing made the list (XCOM 2's mission scripts do): made here.
	if (List == none)
		List = XComGameState_ObjectivesList(NewGameState.CreateNewStateObject(class'XComGameState_ObjectivesList'));
	else
		List = XComGameState_ObjectivesList(NewGameState.ModifyStateObject(class'XComGameState_ObjectivesList', List.ObjectID));
	List.ClearTacticalObjectives();
	Info = default.ObjectiveTemplate;
	Info.MissionType = "LongWarX2";
	Info.DisplayLabel = Label;
	Info.ShowCheckBox = true;
	List.SetObjectiveDisplay(Info);
	`TACTICALRULES.SubmitGameState(NewGameState);
	`log("LongWarX2: missions: the objective list shows Long War's objective", , 'LongWarX2');
}

static function TestWin()
{
	local XComGameState NewGameState;
	local XComGameState_BattleData Battle;
	local XComGameState_LWStrategy S;
	local XComGameState_Unit Unit;
	local UnitValue V;
	local int i;

	// XCOM 2 counts a mission won by its objectives (the mission source's WasMissionSuccessful): all done first.
	Battle = XComGameState_BattleData(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_BattleData'));
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2: test mission won");
	Battle = XComGameState_BattleData(NewGameState.ModifyStateObject(class'XComGameState_BattleData', Battle.ObjectID));
	for (i = 0; i < Battle.MapData.ActiveMission.MissionObjectives.Length; i++)
		Battle.MapData.ActiveMission.MissionObjectives[i].bCompleted = true;
	// The aliens still standing (a council VIP's squad evacuated): no loot from them.
	S = class'XComGameState_LWStrategy'.static.Get();
	if (S != none)
	{
		S = XComGameState_LWStrategy(NewGameState.ModifyStateObject(class'XComGameState_LWStrategy', S.ObjectID));
		S.PendingSurvivors.Length = 0;
		S.PendingExploded.Length = 0;
		foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
		{
			if (Unit.GetTeam() == eTeam_Alien && Unit.IsAlive() && !Unit.bRemovedFromPlay && Unit.GetUnitValue('LWX2Species', V))
				S.PendingSurvivors.AddItem(int(V.fValue));
			// Killed by an explosion: its weapons wrecked (XGUnit.CheckForDamagedItems).
			if (Unit.GetTeam() == eTeam_Alien && Unit.IsDead() && Unit.bKilledByExplosion && Unit.GetUnitValue('LWX2Species', V))
				S.PendingExploded.AddItem(int(V.fValue));
		}
	}
	`TACTICALRULES.SubmitGameState(NewGameState);
	`log("LongWarX2: test: mission ended as won", , 'LongWarX2');
	`TACTICALRULES.EndBattle(XGBattle_SP(`BATTLE).GetHumanPlayer());
}

/** After the battle started: the EW map's effect on the tile data around the placement, and whether its pieces collide. */
function ReportMapPart(UIScreen Screen, XComUnitPawn Pawn)
{
	local XComWorldData World;
	local LWX2LevelActor Piece;
	local vector At, HitLocation, HitNormal, FloorPos, Probe;
	local Actor Hit;
	local TTile Centre, T;
	local int n, dx, dy, Floors, Enterable;
	local XGUnit Unit;
	local array<TTile> Reachable;

	World = `XWORLD;
	foreach Screen.WorldInfo.AllActors(class'LWX2LevelActor', Piece)
		n++;
	if (n == 0)
		return;
	At = class'LWX2PartPlacer'.default.PlacedAt;
	Hit = Screen.Trace(HitLocation, HitNormal, At - vect(0, 0, 400), At + vect(0, 0, 2000), false);
	Centre = World.GetTileCoordinatesFromPosition(At);
	for (dx = -7; dx <= 7; dx++)
		for (dy = -7; dy <= 7; dy++)
		{
			T = Centre;
			T.X += dx;
			T.Y += dy;
			Probe = World.GetPositionFromTileCoordinates(T);
			if (World.GetFloorTileForPosition(Probe, T, true))
			{
				Floors++;
				if (World.GetFloorPositionForTile(T, FloorPos) && World.CanUnitsEnterTile(T))
					Enterable++;
			}
		}
	Unit = XGUnit(Pawn.GetGameUnit());
	if (Unit != none && Unit.m_kReachableTilesCache != none)
	{
		Unit.m_kReachableTilesCache.UpdateTileCacheIfNeeded();
		Unit.m_kReachableTilesCache.GetAllPathableTiles(Reachable);
	}
	`log("LongWarX2: EW map in the battle: the first soldier" @ Unit @ "can reach" @ Reachable.Length @ "tiles; the line hits" @ (StaticMeshActor(Hit) != none ? string(StaticMeshActor(Hit).StaticMeshComponent.StaticMesh) : "-") @ "collide" @ Hit.bCollideActors @ "block" @ Hit.bBlockActors @ "hidden" @ Hit.bHidden, , 'LongWarX2');
	`log("LongWarX2: EW map in the battle:" @ n @ "pieces; around" @ At @ "(tile" @ Centre.X $ "," $ Centre.Y $ "," $ Centre.Z $ "): floor tiles" @ Floors @ "of 225, enterable" @ Enterable $ "; cover points" @ class'LWX2EWMapPieces'.static.CountCover(World, At, default.PartRadius) $ "; a line down hits" @ Hit @ "at" @ HitLocation $ "; the first soldier at" @ Pawn.Location, , 'LongWarX2');
}

/** Of the tiles 1 to 5 tiles away from the unit (a ring of 120), how many its path cache says it can reach. */
function int CountReachableAround(XGUnit Unit)
{
	local XComWorldData World;
	local TTile Centre, T;
	local vector Probe;
	local int dx, dy, n;

	World = `XWORLD;
	Probe = Unit.GetPawn().Location;
	Centre = World.GetTileCoordinatesFromPosition(Probe);
	for (dx = -5; dx <= 5; dx++)
		for (dy = -5; dy <= 5; dy++)
		{
			if (dx == 0 && dy == 0)
				continue;
			T = Centre;
			T.X += dx;
			T.Y += dy;
			Probe = World.GetPositionFromTileCoordinates(T);
			if (World.GetFloorTileForPosition(Probe, T, true) && Unit.m_kReachableTilesCache.IsTileReachable(T))
				n++;
		}
	return n;
}

/**
 * The tactical HUD, looked up when a timer on it is to be cleared. The listener outlives the mission, so it holds no
 * screen: one held would keep the mission's world from being freed (XCOM 2 then stops: "not cleaned up by garbage
 * collection").
 */
static function UIScreen HUD()
{
	local XComTacticalController Controller;

	Controller = XComTacticalController(class'WorldInfo'.static.GetWorldInfo().GetALocalPlayerController());
	return (Controller != none && Controller.Pres != none) ? Controller.Pres.ScreenStack.GetFirstInstanceOf(class'UITacticalHUD') : none;
}

/** Tried every 3 seconds, for a minute at most, until the soldiers' paths are known. */
function FreeBoxedIn()
{
	local int Moved;

	Moved = class'LWX2PartPlacer'.static.FreeBoxedIn();
	`log("LongWarX2: EW map: boxed-in try" @ BoxedTries @ "->" @ Moved, , 'LongWarX2');
	// No one reaching anywhere a few tries in (their places long taken): the squad is in a pocket; one soldier out of it,
	// the others brought beside them at the next try.
	if (Moved < 0 && BoxedTries >= 3 && BoxedTries % 3 == 0)
		class'LWX2PartPlacer'.static.MoveOutOfPocket();
	if ((Moved >= 0 || ++BoxedTries >= 20) && HUD() != none)
		HUD().ClearTimer(nameof(FreeBoxedIn), self);
}

/** Later, once the mission has settled: how far each soldier can move. */
function ReportReach()
{
	local XGUnit Unit;
	local array<TTile> Reachable;
	local string Out;

	foreach class'WorldInfo'.static.GetWorldInfo().AllActors(class'XGUnit', Unit)
	{
		if (Unit.m_kReachableTilesCache == none)
			continue;
		Unit.m_kReachableTilesCache.ForceCacheUpdate();
		Unit.m_kReachableTilesCache.UpdateTileCacheIfNeeded();
		Reachable.Length = 0;
		Unit.m_kReachableTilesCache.GetAllPathableTiles(Reachable, 100000, false);
		Out @= Unit.GetVisualizedGameState().GetMyTemplateName() $ ":" $ Reachable.Length $ "/" $ CountReachableAround(Unit);
	}
	`log("LongWarX2: EW map in the battle, later: tiles each unit can reach:" $ Out, , 'LongWarX2');
	ReportPerks();
}

/** Each soldier of a Long War class: its Long War effects in play (features/lw-classes.md). */
function ReportPerks()
{
	local XComGameState_Unit Unit;
	local name Effect;
	local string Out;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
	{
		if (Left(string(Unit.GetSoldierClassTemplateName()), 4) != "LWS_")
			continue;
		Out = "";
		foreach Unit.AffectedByEffectNames(Effect)
			if (Left(string(Effect), 3) == "LW_")
				Out @= string(Effect);
		`log("LongWarX2: Long War perks in play:" @ Unit.GetFullName() @ "(" $ Unit.GetSoldierClassTemplateName() @ "rank" @ Unit.GetRank() $ "): aim" @ Unit.GetCurrentStat(eStat_Offense) @ "mobility" @ Unit.GetCurrentStat(eStat_Mobility) $ ";" $ Out, , 'LongWarX2');
	}
}

/** A soldier on the field with a Motion Tracker's radar or Bioelectric Skin. */
static function bool SquadHasRadar()
{
	local XComGameState_Unit Unit;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
		if (Unit.GetTeam() == eTeam_XCom && !Unit.bRemovedFromPlay && (Unit.FindAbility('LW_MotionTracker').ObjectID > 0 || Unit.FindAbility('LW_BioelectricSkin').ObjectID > 0))
			return true;
	return false;
}

defaultproperties
{
	ScreenClass = none;
}
