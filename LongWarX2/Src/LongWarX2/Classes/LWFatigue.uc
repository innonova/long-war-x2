// Long War's fatigue in place of War of the Chosen's (features/lw-fatigue.md; the person, 2026-11-04: in place of), read
// from its code (XGFacility_Barracks.DetermineTimeOut, HealAndRest): a soldier back from a mission is out of action for
// hours: 96 and a roll up to 47 more, 144 if they were hurt or went "all in" (sent while still fatigued; they also lose a
// point of maximum health, down to 1); a wounded soldier's healing comes on top; scaled by RAND_DAYS_INJURED_TANK (in per
// cent). Shown as War of the Chosen's Tired (the squad screens show it, and a Tired soldier may still be sent, as Long War
// lets a fatigued one go all in): the will set to the top of the Tired band as the Geoscape opens after the mission, XCOM
// 2's own will recovery taken off, the will full again when Long War's hours are over (each hour of Long War's clock).
// Each psi power and gene mod the soldier has adds its own hours (config PerkHours).
// Officers rest more per officer rank (Gift of Osiris cuts those hours too), and Stay Frosty (the squad's leader's) takes a
// day off. Each critical wound the soldier has had in the campaign adds CritWoundHours (Long War's CB_AIRANDSPACE_BONUS, its
// stat 15). The psi armour (item 65) takes the fatigue away: no hours, never all in.
class LWFatigue extends Object config(LWStrategy);

/** A psi power's or a gene mod's own hours (Long War's ItemBalance_Easy: the perk, its iEng). */
struct LWPerkHours
{
	var int Perk;
	var int Hours;
	/** Its line's iAlloys: above 0, Call to Arms cuts its hours. */
	var int Alloys;
};
var config array<LWPerkHours> PerkHours;

var int BaseHours, RollHours, HardHours, ScalePct, CritWoundHours, PsiArmor;

static function int ValueOf(XComGameState_Unit Unit, name Key)
{
	local UnitValue V;

	return Unit.GetUnitValue(Key, V) ? int(V.fValue) : 0;
}

/** On the Geoscape after a mission: each soldier of the squad rests Long War's hours, Tired meanwhile. */
static function Apply()
{
	local XComGameStateHistory History;
	local XComGameState_HeadquartersXCom XComHQ;
	local XComGameState_LWStrategy S;
	local XComGameState_Unit Unit;
	local XComGameState NewGameState;
	local StateObjectReference Ref;
	local bool bAllIn, bHurt, bSHIV;
	local int Mission, H, Wound;

	History = `XCOMHISTORY;
	S = class'XComGameState_LWStrategy'.static.Get();
	XComHQ = XComGameState_HeadquartersXCom(History.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (S == none || XComHQ == none)
		return;
	foreach XComHQ.Crew(Ref)
	{
		Unit = XComGameState_Unit(History.GetGameStateForObjectID(Ref.ObjectID));
		if (Unit == none || !Unit.IsSoldier() || Unit.IsDead())
			continue;
		// A mission not counted yet (LWExperience marks the squad's living soldiers with it).
		Mission = ValueOf(Unit, 'LWX2XPMission');
		if (Mission == 0 || Mission == ValueOf(Unit, 'LWX2FatigueMission'))
			continue;
		if (NewGameState == none)
			NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2: fatigue");
		Unit = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', Unit.ObjectID));
		bSHIV = class'LWSHIVs'.static.IsSHIV(Unit);
		// (A SHIV never goes all in: it is out its own hours, whatever it did; nor does one in the psi armour.)
		bAllIn = !bSHIV && ValueOf(Unit, 'LWX2AllIn') > 0 && !InPsiArmor(Unit);
		bHurt = Unit.GetCurrentStat(eStat_HP) < Unit.GetMaxStat(eStat_HP);
		if (bSHIV)
			H = class'LWSHIVs'.static.RestHoursFor();
		// A MEC trooper (DetermineTimeOut, IsAugmented): 144 hours all in or hurt, else 120 and up to 24 more; nothing for
		// officers' ranks or the perks' own (a MEC is neither).
		else if (class'LWMECs'.static.IsMEC(Unit))
			H = (bAllIn || bHurt) ? 144 : 120 + Rand(24);
		else
		{
			H = (bAllIn || bHurt) ? default.HardHours : default.BaseHours + Rand(default.RollHours);
			H += PowersHours(Unit);
			// An officer's hours, per officer rank (SPECIES_POINT_LIMIT), less Gift of Osiris's share.
			H += class'LWBonuses'.static.Has(class'LWBonuses'.const.GIFT_OF_OSIRIS) > 0
				? int((1.0 - class'LWBonuses'.static.Has(class'LWBonuses'.const.GIFT_OF_OSIRIS) / 100.0) * class'LWOfficers'.static.FatigueHours(Unit))
				: class'LWOfficers'.static.FatigueHours(Unit);
		}
		// The critical wounds of the campaign (CB_AIRANDSPACE_BONUS each).
		H += ValueOf(Unit, 'LWX2CriticalWounds') * default.CritWoundHours;
		H = H * default.ScalePct / 100;
		// Stay Frosty, the squad's leader's: a day less.
		if (class'LWOfficers'.static.SquadHad(Unit, class'LWOfficers'.const.STAY_FROSTY))
			H = Max(0, H - 24);
		// Dynamic War (second wave #9, DetermineTimeOut): longer.
		H = class'LWX2SecondWave'.static.WarTimeOut(H);
		// The psi armour: no fatigue at all.
		if (InPsiArmor(Unit))
			H = 0;
		Wound = WoundHours(Unit);
		if (bAllIn)
		{
			Unit.SetBaseMaxStat(eStat_HP, Max(1, int(Unit.GetBaseStat(eStat_HP)) - 1));
			Unit.SetCurrentStat(eStat_HP, Min(int(Unit.GetCurrentStat(eStat_HP)), int(Unit.GetBaseStat(eStat_HP))));
		}
		Unit.SetUnitFloatValue('LWX2AllIn', 0, eCleanup_Never);
		Unit.SetUnitFloatValue('LWX2FatigueMission', Mission, eCleanup_Never);
		Unit.SetUnitFloatValue('LWX2RestedAt', S.Hours + Wound + H, eCleanup_Never);
		SetTired(Unit, true);
		XComHQ = NoWillProject(NewGameState, XComHQ, Unit);
		ShowRest(NewGameState, Unit, Wound + H);
		`log("LongWarX2: fatigue:" @ Unit.GetFullName() @ "rests" @ H @ "hours" $ (Wound > 0 ? " after" @ Wound @ "of healing" : "") $ (bAllIn ? ", went all in (maximum health now" @ int(Unit.GetBaseStat(eStat_HP)) $ ")" : "") $ (bHurt ? ", hurt" : "") $ "; Tired until hour" @ S.Hours + Wound + H, , 'LongWarX2');
	}
	if (NewGameState != none)
		`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
}

/** Wearing Long War's psi armour (its item 65, LWArmor_65). */
/**
 * War of the Chosen's traits (its negative ones rolled after a mission on the will it lost, XComGameStateContext_
 * StrategyGameRule) cured as they come: Long War has none (the campaign runner's alert, 2026-11-28:
 * eAlert_NegativeTraitAcquired). The will system itself stays: Long War's fatigue shows as its Tired.
 */
static function NoTraits()
{
	local XComGameState_HeadquartersXCom XComHQ;
	local XComGameState_Unit Unit;
	local XComGameState NewGameState;
	local StateObjectReference Ref;
	local name T;
	local string Taken;

	XComHQ = XComGameState_HeadquartersXCom(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (XComHQ == none)
		return;
	foreach XComHQ.Crew(Ref)
	{
		Unit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Ref.ObjectID));
		if (Unit == none || Unit.AcquiredTraits.Length == 0)
			continue;
		if (NewGameState == none)
			NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2: no War of the Chosen traits");
		Unit = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', Unit.ObjectID));
		Taken = "";
		foreach Unit.AcquiredTraits(T)
			Taken @= string(T);
		// (XCOM 2's own cure, as its Infirmary's: every negative trait gone.)
		Unit.RecoverFromAllTraits(NewGameState);
		`log("LongWarX2: War of the Chosen's traits taken off" @ Unit.GetFullName() $ ":" $ Taken, , 'LongWarX2');
	}
	if (NewGameState != none)
		`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
}

static function bool InPsiArmor(XComGameState_Unit Unit)
{
	local XComGameState_Item Armor;

	Armor = Unit.GetItemInSlot(eInvSlot_Armor);
	return Armor != none && Armor.GetMyTemplateName() == name("LWArmor_" $ default.PsiArmor);
}

/** In a mission: a soldier of XCOM bleeding out is a critical wound, counted once a mission on the unit (LWX2CriticalWounds,
 *  kept for the campaign: Long War's stat 15). */
static function CountCriticalWounds()
{
	local XComGameState_Unit Unit;
	local XComGameState NewGameState;
	local UnitValue Counted;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', Unit)
	{
		if (Unit.GetTeam() != eTeam_XCom || !Unit.IsSoldier() || !Unit.IsBleedingOut() || Unit.GetUnitValue('LWX2CritThisMission', Counted))
			continue;
		NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2: a critical wound");
		Unit = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', Unit.ObjectID));
		Unit.SetUnitFloatValue('LWX2CritThisMission', 1, eCleanup_BeginTactical);
		Unit.SetUnitFloatValue('LWX2CriticalWounds', ValueOf(Unit, 'LWX2CriticalWounds') + 1, eCleanup_Never);
		`TACTICALRULES.SubmitGameState(NewGameState);
		`log("LongWarX2: fatigue:" @ Unit.GetFullName() @ "critically wounded (" $ ValueOf(Unit, 'LWX2CriticalWounds') @ "in the campaign)", , 'LongWarX2');
	}
}

/** Each hour of Long War's clock: the soldiers whose rest is over are ready again; those resting keep no XCOM 2 recovery. */
static function Tick(XComGameState NewGameState, XComGameState_LWStrategy S)
{
	local XComGameStateHistory History;
	local XComGameState_HeadquartersXCom XComHQ;
	local XComGameState_Unit Unit;
	local StateObjectReference Ref;
	local int At;

	History = `XCOMHISTORY;
	XComHQ = XComGameState_HeadquartersXCom(History.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (XComHQ == none)
		return;
	if (XComGameState_HeadquartersXCom(NewGameState.GetGameStateForObjectID(XComHQ.ObjectID)) != none)
		XComHQ = XComGameState_HeadquartersXCom(NewGameState.GetGameStateForObjectID(XComHQ.ObjectID));
	foreach XComHQ.Crew(Ref)
	{
		// As this change has it (several hours may pass in one change), else as the history has it.
		Unit = XComGameState_Unit(NewGameState.GetGameStateForObjectID(Ref.ObjectID));
		if (Unit == none)
			Unit = XComGameState_Unit(History.GetGameStateForObjectID(Ref.ObjectID));
		if (Unit == none || !Unit.IsSoldier())
			continue;
		At = ValueOf(Unit, 'LWX2RestedAt');
		if (At <= 0)
			continue;
		if (At > S.Hours && WillProjectOf(XComHQ, Unit) == none)
			continue;
		Unit = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', Unit.ObjectID));
		XComHQ = NoWillProject(NewGameState, XComHQ, Unit);
		if (At > S.Hours)
			continue;
		Unit.SetUnitFloatValue('LWX2RestedAt', 0, eCleanup_Never);
		SetTired(Unit, false);
		ShowRest(NewGameState, Unit, 0);
		`log("LongWarX2: fatigue:" @ Unit.GetFullName() @ "rested, ready again at hour" @ S.Hours, , 'LongWarX2');
	}
}

/** Tired while resting, ready after: through the will (XCOM 2's mental state follows it); a SHIV, with no will, set so. */
static function SetTired(XComGameState_Unit Unit, bool bTired)
{
	if (class'LWSHIVs'.static.IsSHIV(Unit))
	{
		Unit.MentalState = bTired ? eMentalState_Tired : eMentalState_Ready;
		return;
	}
	if (bTired)
		Unit.SetCurrentStat(eStat_Will, Unit.GetMaxWillForMentalState(eMentalState_Tired));
	else
		Unit.SetCurrentStat(eStat_Will, Unit.GetMaxStat(eStat_Will));
	Unit.UpdateMentalState();
}

/** A test aid (control aid tire): the squad as if back from a mission, resting the hours given. */
static function string Tire(int H)
{
	local XComGameStateHistory History;
	local XComGameState_HeadquartersXCom XComHQ;
	local XComGameState_LWStrategy S;
	local XComGameState_Unit Unit;
	local XComGameState NewGameState;
	local StateObjectReference Ref;
	local int n;

	History = `XCOMHISTORY;
	S = class'XComGameState_LWStrategy'.static.Get();
	XComHQ = XComGameState_HeadquartersXCom(History.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (S == none || XComHQ == none)
		return "ERR no campaign";
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2 test: tired");
	foreach XComHQ.Squad(Ref)
	{
		if (Ref.ObjectID <= 0)
			continue;
		Unit = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', Ref.ObjectID));
		if (Unit == none || !Unit.IsSoldier())
			continue;
		Unit.SetUnitFloatValue('LWX2RestedAt', S.Hours + H, eCleanup_Never);
		SetTired(Unit, true);
		n++;
	}
	`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
	return "ok" @ n @ "of the squad tired for" @ H @ "hours";
}

/** At a mission's start: those of the squad still resting go all in. */
static function MarkAllIn()
{
	local XComGameStateHistory History;
	local XComGameState_HeadquartersXCom XComHQ;
	local XComGameState_LWStrategy S;
	local XComGameState_Unit Unit;
	local XComGameState NewGameState;
	local StateObjectReference Ref;

	History = `XCOMHISTORY;
	S = class'XComGameState_LWStrategy'.static.Get();
	XComHQ = XComGameState_HeadquartersXCom(History.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (S == none || XComHQ == none)
		return;
	foreach XComHQ.Squad(Ref)
	{
		Unit = XComGameState_Unit(History.GetGameStateForObjectID(Ref.ObjectID));
		if (Unit == none || !Unit.IsSoldier() || ValueOf(Unit, 'LWX2RestedAt') <= S.Hours || ValueOf(Unit, 'LWX2AllIn') > 0)
			continue;
		if (NewGameState == none)
			NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Long War X2: all in");
		Unit = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', Unit.ObjectID));
		Unit.SetUnitFloatValue('LWX2AllIn', 1, eCleanup_Never);
		`log("LongWarX2: fatigue:" @ Unit.GetFullName() @ "goes all in (still" @ ValueOf(Unit, 'LWX2RestedAt') - S.Hours @ "hours from rested)", , 'LongWarX2');
	}
	if (NewGameState != none)
		History.AddGameStateToHistory(NewGameState);
}

/** The hours the soldier's psi powers and gene mods add. */
/** A power's or gene mod's hours (DetermineTimeOut): Gift of Osiris cuts every one by its share; without it, Call to Arms
 * cuts those whose line has alloys. */
static function int PerkHoursNow(LWPerkHours P)
{
	local int Gift, Call;

	Gift = class'LWBonuses'.static.Has(class'LWBonuses'.const.GIFT_OF_OSIRIS);
	if (Gift > 0)
		return int((1.0 - Gift / 100.0) * P.Hours);
	Call = class'LWBonuses'.static.Has(class'LWBonuses'.const.CALL_TO_ARMS);
	if (Call > 0 && P.Alloys > 0)
		return int((1.0 - Call / 100.0) * P.Hours);
	return P.Hours;
}

static function int PowersHours(XComGameState_Unit Unit)
{
	local LWPerkHours P;
	local name Ability;
	local int H;

	foreach default.PerkHours(P)
	{
		Ability = class'X2Ability_LWStandins'.static.PsiAbilityFor(P.Perk);
		if (Ability == '')
			Ability = class'X2Ability_LWStandins'.static.GeneAbilityFor(P.Perk);
		if (Ability != '' && Unit.HasSoldierAbility(Ability, true))
			H += PerkHoursNow(P);
	}
	return H;
}

/** The hours left of a soldier's healing (its heal project), none if not healing. */
static function int WoundHours(XComGameState_Unit Unit)
{
	local XComGameState_HeadquartersXCom XComHQ;
	local XComGameState_HeadquartersProjectHealSoldier Heal;
	local StateObjectReference Ref;

	XComHQ = XComGameState_HeadquartersXCom(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (XComHQ == none)
		return 0;
	foreach XComHQ.Projects(Ref)
	{
		Heal = XComGameState_HeadquartersProjectHealSoldier(`XCOMHISTORY.GetGameStateForObjectID(Ref.ObjectID));
		if (Heal != none && Heal.ProjectFocus.ObjectID == Unit.ObjectID)
			return Heal.GetCurrentNumHoursRemaining();
	}
	return 0;
}

static function XComGameState_HeadquartersProjectRecoverWill WillProjectOf(XComGameState_HeadquartersXCom XComHQ, XComGameState_Unit Unit)
{
	local XComGameState_HeadquartersProjectRecoverWill Will;
	local StateObjectReference Ref;

	foreach XComHQ.Projects(Ref)
	{
		Will = XComGameState_HeadquartersProjectRecoverWill(`XCOMHISTORY.GetGameStateForObjectID(Ref.ObjectID));
		if (Will != none && Will.ProjectFocus.ObjectID == Unit.ObjectID)
			return Will;
	}
	return none;
}

/**
 * The rest's days shown where XCOM 2 shows a Tired soldier's (XComGameState_Unit.GetMentalStateStringsSeparate: any will
 * recovery project in the history naming the soldier, its completion date): one such project kept for each resting soldier,
 * outside the headquarters' projects (so XCOM 2 neither advances nor completes it), completing at Long War's hour; none
 * once rested (Hours 0).
 */
static function ShowRest(XComGameState NewGameState, XComGameState_Unit Unit, int Hours)
{
	local XComGameState_HeadquartersProjectRecoverWill Will;
	local XComGameState_GameTime TimeState;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_HeadquartersProjectRecoverWill', Will)
		if (Will.ProjectFocus.ObjectID == Unit.ObjectID && NewGameState.GetGameStateForObjectID(Will.ObjectID) == none)
			NewGameState.RemoveStateObject(Will.ObjectID);
	if (Hours <= 0)
		return;
	TimeState = XComGameState_GameTime(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_GameTime'));
	Will = XComGameState_HeadquartersProjectRecoverWill(NewGameState.CreateNewStateObject(class'XComGameState_HeadquartersProjectRecoverWill'));
	Will.ProjectFocus = Unit.GetReference();
	Will.WorkPerHour = 1;
	Will.StartDateTime = TimeState.CurrentTime;
	Will.CompletionDateTime = TimeState.CurrentTime;
	class'X2StrategyGameRulesetDataStructures'.static.AddHours(Will.CompletionDateTime, Hours);
}

/** XCOM 2's will recovery for the soldier taken off (Long War's hours decide when they are ready). */
static function XComGameState_HeadquartersXCom NoWillProject(XComGameState NewGameState, XComGameState_HeadquartersXCom XComHQ, XComGameState_Unit Unit)
{
	local XComGameState_HeadquartersProjectRecoverWill Will;

	Will = WillProjectOf(XComHQ, Unit);
	if (Will == none)
		return XComHQ;
	XComHQ = XComGameState_HeadquartersXCom(NewGameState.ModifyStateObject(class'XComGameState_HeadquartersXCom', XComHQ.ObjectID));
	XComHQ.Projects.RemoveItem(Will.GetReference());
	NewGameState.RemoveStateObject(Will.ObjectID);
	return XComHQ;
}

defaultproperties
{
	BaseHours=96
	RollHours=48
	HardHours=144
	ScalePct=100
	// CB_AIRANDSPACE_BONUS: hours per critical wound suffered in the campaign; the psi armour's item.
	CritWoundHours=24
	PsiArmor=65
}
