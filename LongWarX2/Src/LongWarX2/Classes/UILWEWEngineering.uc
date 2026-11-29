// Enemy Within's own engineering screen (its BuildItem movie, features/lw-ew-screens.md): what research has unlocked,
// by EW's tabs (weapons, armour, vehicles), with how many XCOM holds, the cost and the item's words and picture; driven as
// EW's UIBuildItem drives the movie (SetLabels, SetTabState, SetSelectedCategory, BatchAddOptions, SetFocus,
// UpdateInfo, SetConfirmButton; clicks 391 select an option or a tab or confirm, 398 select and confirm). Confirmed, the
// quantity is chosen on EW's Manufacturing screen (UILWEWManufacturing). The rules are LWEngineering's.
// With bFoundry, the Foundry's projects on the same movie, as EW's UIFoundry shows them (its tabs off, BEGIN PROJECT).
class UILWEWEngineering extends UILWEWScreen;

/** EW's tabs and Long War's item categories (EItemCategory) on them. */
/** EW's words (UIBuildItem's labels, XGEngineeringUI's cost label and tabs), written by the setup. */
var localized string ItemLabel, BuiltLabel, CostLabel, BuildHeader, TabItems, TabArmor, TabVehicles, TabAll;
/** A SHIV's barracks room as a cost, and the three SHIVs' descriptions (XGFacility_Engineering, XGItemTree: a SHIV is built
 *  as a unit, with no item template to carry them). */
var localized string CostBarracks, ShivSummary[3];
var array<int> Tabs;
var int Tab;
var array<int> Items;
var int Selected;
/** The Foundry's available projects instead of engineering's items (Items holds their ids). */
var bool bFoundry;

/** The screen pushed over the Avenger (EW's screens converted); else the plain engineering screen. */
static function Open(XComHQPresentationLayer HQPres, optional bool bFoundryProjects)
{
	local UILWEWEngineering EWScreen;
	local UILWEngineering Plain;

	if (!class'UILWEWScreen'.static.HasEWScreens())
	{
		Plain = HQPres.Spawn(class'UILWEngineering', HQPres);
		Plain.bFoundry = bFoundryProjects;
		HQPres.ScreenStack.Push(Plain);
		return;
	}
	DynamicLoadObject(default.UIPackage $ ".ewxBuildItem", class'Object', true);
	EWScreen = HQPres.Spawn(class'UILWEWEngineering', HQPres);
	EWScreen.Package = name("/ package/ewxBuildItem/BuildItem");
	EWScreen.MCName = 'theBuildScreen';
	EWScreen.bFoundry = bFoundryProjects;
	Push3D(HQPres, EWScreen);
}

simulated function OnInit()
{
	super.OnInit();
	MC.FunctionString("SetConfirmButton", bFoundry ? "BEGIN PROJECT" : "MANUFACTURE");
	Fill();
}

/** The current tab's items, as EW's UpdateItemTable lists them (the tab with nothing in it disabled). */
function Fill()
{
	local LWGearRules.LWBuildDef B;
	local array<int> All;
	local int i, Item;

	if (bFoundry)
	{
		FillFoundry();
		return;
	}
	All = class'LWEngineering'.static.Buildable();
	MC.BeginFunctionOp("SetLabels");
	MC.QueueString(W(BuildHeader, "BUILD") @ TabName(Tabs[Tab]));
	MC.QueueString(W(ItemLabel, "ITEM"));
	MC.QueueString(W(BuiltLabel, "BUILT"));
	MC.EndOp();
	for (i = 0; i < Tabs.Length; i++)
	{
		MC.BeginFunctionOp("SetTabState");
		MC.QueueNumber(i);
		MC.QueueNumber(i == Tab ? 5 : (CountIn(All, Tabs[i]) == 0 ? 1 : 0));
		MC.EndOp();
	}
	MC.FunctionNum("SetSelectedCategory", Tab);
	Items.Length = 0;
	foreach All(Item)
		if (class'LWGearRules'.static.BuildFor(Item, B) && CategoryOf(B) == Tabs[Tab])
			Items.AddItem(Item);
	MC.FunctionVoid("clear");
	for (i = 0; i < Items.Length; i++)
	{
		class'LWGearRules'.static.BuildFor(Items[i], B);
		// EW's AddOption (index, label, disabled, quantity); its BatchAddOptions took nothing here.
		MC.BeginFunctionOp("AddOption");
		MC.QueueNumber(i);
		// Smaller than EW's own: Long War's names are longer than EW's list was made for.
		MC.QueueString("<font size='20'>" $ class'UIUtilities_Text'.static.GetColoredText(Caps(class'LWEngineering'.static.ItemName(B.Template)), class'LWEngineering'.static.Short(B, 1) != "" ? eUIState_Disabled : eUIState_Normal) $ "</font>");
		MC.QueueBoolean(class'LWEngineering'.static.Short(B, 1) != "");
		MC.QueueNumber(class'LWEngineering'.static.Held(B.Template));
		MC.EndOp();
	}
	`log("LongWarX2: EW engineering: tab" @ TabName(Tabs[Tab]) @ "with" @ Items.Length @ "items", , 'LongWarX2');
	Select(0);
}

/** The Foundry's available projects (EW's UIFoundry.RealizeAvailableProjects: no tabs, no counts). */
function FillFoundry()
{
	local LWGearRules.LWFoundryDef F;
	local int i;

	Items = class'LWEngineering'.static.FoundryAvailable();
	MC.BeginFunctionOp("SetLabels");
	MC.QueueString("FOUNDRY PROJECTS");
	MC.QueueString("");
	MC.QueueString("");
	MC.EndOp();
	MC.FunctionVoid("clear");
	for (i = 0; i < Tabs.Length; i++)
	{
		MC.BeginFunctionOp("SetTabState");
		MC.QueueNumber(i);
		MC.QueueNumber(1);
		MC.EndOp();
	}
	MC.FunctionString("ShowNoProjectMessage", Items.Length == 0 ? "NO PROJECTS AVAILABLE" : "");
	for (i = 0; i < Items.Length; i++)
	{
		class'LWGearRules'.static.FoundryFor(Items[i], F);
		MC.BeginFunctionOp("AddOption");
		MC.QueueNumber(i);
		MC.QueueString("<font size='20'>" $ class'UIUtilities_Text'.static.GetColoredText(Caps(class'LWEngineering'.static.FoundryName(Items[i])), class'LWEngineering'.static.FoundryShort(F) != "" ? eUIState_Disabled : eUIState_Normal) $ "</font>");
		MC.QueueBoolean(false);
		MC.QueueNumber(0);
		MC.EndOp();
	}
	`log("LongWarX2: EW Foundry:" @ Items.Length @ "projects", , 'LongWarX2');
	SelectFoundry(0);
}

/** A Foundry project selected: its name, cost and time, words and picture. */
function SelectFoundry(int Index)
{
	local LWGearRules.LWFoundryDef F;
	local X2TechTemplate Template;
	local XComGameState_LWStrategy S;
	local string Short;

	if (Items.Length == 0)
	{
		MC.BeginFunctionOp("UpdateInfo");
		MC.QueueString("");
		MC.QueueString("");
		MC.QueueString("");
		MC.QueueString("");
		MC.EndOp();
		return;
	}
	Selected = (Index + Items.Length) % Items.Length;
	class'LWGearRules'.static.FoundryFor(Items[Selected], F);
	Template = X2TechTemplate(class'X2StrategyElementTemplateManager'.static.GetStrategyElementTemplateManager().FindStrategyElementTemplate(class'LWGearRules'.static.FoundryTemplateFor(Items[Selected])));
	S = class'XComGameState_LWStrategy'.static.Get();
	Short = class'LWEngineering'.static.FoundryShort(F);
	MC.FunctionString("SetFocus", string(Selected));
	MC.BeginFunctionOp("UpdateInfo");
	MC.QueueString(Caps(class'LWEngineering'.static.FoundryName(Items[Selected])));
	MC.QueueString("PROJECT COST:" @ class'LWEngineering'.static.FoundryCostText(F) $ "<br>"
		$ "TIME:" @ class'LWEngineering'.static.HoursText(class'LWEngineering'.static.HoursFor(class'LWEngineering'.static.FoundryWork(F, S.Credits), F.Engineers, S.Engineers))
		@ "(" $ F.Engineers @ "engineers)"
		$ (Short != "" ? "<br>" $ class'UIUtilities_Text'.static.GetColoredText("Short of" @ Short, eUIState_Bad) : ""));
	MC.QueueString(Template != none ? Template.Summary : "");
	MC.QueueString(class'LWX2Pictures'.static.Project(Items[Selected], Template != none ? Template.strImage : ""));
	MC.EndOp();
}

static function string W(string Localized, string Fallback)
{
	return Localized != "" ? Localized : Fallback;
}

/** An item's cost as EW's build screen lists it (GetCostSummary): the money, "Nx Elerium", "Nx Alloys", "Nx <item>". */
function string CostLines(LWGearRules.LWBuildDef B)
{
	local LWSHIVs.LWSHIVBody Body;
	local string Out;
	local int Cash;

	Out = W(CostLabel, "Cost:") $ " ";
	Cash = class'LWEngineering'.static.CashCost(B);
	if (Cash > 0)
		Out $= class'UIUtilities_Text'.static.GetColoredText(class'LWStrategyRules'.static.Money(Cash), class'LWEngineering'.static.Held('Supplies') < Cash ? eUIState_Bad : eUIState_Cash) $ "<br>";
	if (B.Elerium > 0)
		Out $= class'UIUtilities_Text'.static.GetColoredText(B.Elerium $ "x" @ class'X2Item_LWArtifacts'.static.DisplayName('Elerium'), class'LWEngineering'.static.Held('EleriumDust') < B.Elerium ? eUIState_Bad : eUIState_Psyonic) $ "<br>";
	if (B.Alloys > 0)
		Out $= class'UIUtilities_Text'.static.GetColoredText(B.Alloys $ "x" @ class'X2Item_LWArtifacts'.static.DisplayName('Alloys'), class'LWEngineering'.static.Held('AlienAlloy') < B.Alloys ? eUIState_Bad : eUIState_Highlight) $ "<br>";
	if (B.Meld > 0)
		Out $= class'UIUtilities_Text'.static.GetColoredText(B.Meld $ "x" @ class'X2Item_LWArtifacts'.static.DisplayName('Meld'), eUIState_Warning) $ "<br>";
	if (B.ItemReq != '')
		Out $= class'UIUtilities_Text'.static.GetColoredText(class'LWEngineering'.static.ReqCount(B) $ "x" @ class'LWEngineering'.static.ItemName(B.ItemReq), class'LWEngineering'.static.Held(B.ItemReq) < class'LWEngineering'.static.ReqCount(B) ? eUIState_Bad : eUIState_Normal) $ "<br>";
	if (B.ItemReq2 != '')
		Out $= class'UIUtilities_Text'.static.GetColoredText(B.ItemReq2Count $ "x" @ class'LWEngineering'.static.ItemName(B.ItemReq2), class'LWEngineering'.static.Held(B.ItemReq2) < B.ItemReq2Count ? eUIState_Bad : eUIState_Normal) $ "<br>";
	// (A SHIV takes a place in the barracks, as EW's cost lists it: "1 Barracks Capacity".)
	if (class'LWSHIVs'.static.BodyForItem(B.Item, Body) && CostBarracks != "")
		Out $= class'UIUtilities_Text'.static.GetColoredText(Repl(CostBarracks, "<XGParam:IntValue0/>", "1"), eUIState_Normal) $ "<br>";
	return Out;
}

static function string TabName(int Category)
{
	switch (Category)
	{
	// (EW's tab names: its weapons tab is "ITEMS", XGEngineeringUI.m_strCatWeapons.)
	case 1: return W(default.TabItems, "ITEMS");
	case 2: return W(default.TabArmor, "ARMOR");
	case 3: return W(default.TabVehicles, "VEHICLES");
	}
	return W(default.TabItems, "ITEMS");
}

/** An item's tab: its Long War category (an item with none counts as a weapon, as EW's GetBuildItems lists it). */
static function int CategoryOf(LWGearRules.LWBuildDef B)
{
	return B.Category > 0 ? B.Category : 1;
}

static function int CountIn(array<int> All, int Category)
{
	local LWGearRules.LWBuildDef B;
	local int Item, n;

	foreach All(Item)
		if (class'LWGearRules'.static.BuildFor(Item, B) && CategoryOf(B) == Category)
			n++;
	return n;
}

/** An item selected: its focus and the info panel (name, cost and time, words, picture). */
function Select(int Index)
{
	local LWGearRules.LWBuildDef B;
	local X2ItemTemplate Template;
	local XComGameState_LWStrategy S;
	local string Info;

	if (bFoundry)
	{
		SelectFoundry(Index);
		return;
	}

	if (Items.Length == 0)
	{
		MC.BeginFunctionOp("UpdateInfo");
		MC.QueueString("");
		MC.QueueString("");
		MC.QueueString("Research unlocks what engineering can build here.");
		MC.QueueString("");
		MC.EndOp();
		return;
	}
	Selected = (Index + Items.Length) % Items.Length;
	class'LWGearRules'.static.BuildFor(Items[Selected], B);
	Template = class'X2ItemTemplateManager'.static.GetItemTemplateManager().FindItemTemplate(B.Template);
	S = class'XComGameState_LWStrategy'.static.Get();
	// (As EW writes it, XGEngineeringUI.BuildSummary over XGFacility_Engineering.GetCostSummary: "Cost:" and each requirement
	// on its line in its colour, red when short; no time, which EW shows once ordered.)
	Info = CostLines(B);
	MC.FunctionString("SetFocus", string(Selected));
	MC.BeginFunctionOp("UpdateInfo");
	MC.QueueString(Caps(class'LWEngineering'.static.ItemName(B.Template)));
	MC.QueueString(Info);
	MC.QueueString(Template != none ? Template.GetItemBriefSummary() : ((Items[Selected] >= 100 && Items[Selected] <= 102) ? ShivSummary[Items[Selected] - 100] : ""));
	MC.QueueString(class'LWX2Pictures'.static.Item(Items[Selected], Template != none ? Template.strImage : ""));
	MC.EndOp();
}

/** The selected item's card (EW's "?" beside the back arrow: UIBuildItem.OnMouseAccept, XGItemCards.BuildItemCard). */
function ShowCard()
{
	if (Items.Length == 0 || Selected < 0 || Selected >= Items.Length)
		return;
	if (!class'UILWEWItemCard'.static.OpenGear(XComHQPresentationLayer(Movie.Pres), Items[Selected]))
		`log("LongWarX2: no item card for item" @ Items[Selected], , 'LongWarX2');
}

/** The selected item to the Manufacturing screen, where its quantity is chosen. */
function Accept()
{
	if (Items.Length == 0)
		return;
	class'UILWEWManufacturing'.static.Open(XComHQPresentationLayer(Movie.Pres), Items[Selected], self, bFoundry);
}

simulated function OnRemoved()
{
	class'UILWEWMapBackdrop'.static.HideAll();
	super.OnRemoved();
}

simulated function OnReceiveFocus()
{
	super.OnReceiveFocus();
	if (bIsInited)
		Fill();
}

simulated function OnMouseEvent(int cmd, array<string> args)
{
	local string Target;

	Target = args.Length > 0 ? args[args.Length - 1] : "";
	if (cmd == 391 && Target == "theConfirmButton")
		Accept();
	else if ((cmd == 391 || cmd == 398) && InStr(Target, "option") == 0)
	{
		Select(int(Mid(Target, 6)));
		if (cmd == 398)
			Accept();
	}
	else if (cmd == 391 && InStr(Target, "cat") == 0)
		ToTab(int(Mid(Target, 3)));
	super(UIScreen).OnMouseEvent(cmd, args);
}

function ToTab(int i)
{
	if (bFoundry)
		return;
	if (i < 0 || i >= Tabs.Length || i == Tab)
		return;
	Tab = i;
	Fill();
}

/** The option under the mouse, or -1 (as UILWEWResearch: EW's list items do not report their clicks to XCOM 2). */
function int OptionUnderMouse()
{
	local string Path;
	local float MouseX, MouseY, W, H;
	local int i;

	// (From the last up: a row's clip is 60 high where the rows stand about 22 apart, so the first row's box held the
	// mouse over the second, and every click chose the first; the lowest row whose box holds it is the one under it.)
	for (i = Items.Length - 1; i >= 0; i--)
	{
		Path = MCPath $ ".itemList.theItems." $ i;
		W = Movie.GetVariableNumber(Path $ "._width");
		H = Movie.GetVariableNumber(Path $ "._height");
		MouseX = Movie.GetVariableNumber(Path $ "._xmouse");
		MouseY = Movie.GetVariableNumber(Path $ "._ymouse");
		if (W > 0 && MouseX >= 0 && MouseY >= 0 && MouseX <= W && MouseY <= H)
			return i;
	}
	return -1;
}

simulated function bool OnUnrealCommand(int cmd, int arg)
{
	local int i;

	cmd = ClickNow(cmd, arg);
	if ((cmd == class'UIUtilities_Input'.const.FXS_L_MOUSE_UP_DELAYED || cmd == class'UIUtilities_Input'.const.FXS_L_MOUSE_DOUBLE_UP)
		&& (arg & class'UIUtilities_Input'.const.FXS_ACTION_RELEASE) != 0)
	{
		i = OptionUnderMouse();
		`log("LongWarX2: EW build screen: click on option" @ i, , 'LongWarX2');
		if (i >= 0)
		{
			Select(i);
			if (cmd == class'UIUtilities_Input'.const.FXS_L_MOUSE_DOUBLE_UP)
				Accept();
			return true;
		}
	}
	if ((arg & class'UIUtilities_Input'.const.FXS_ACTION_RELEASE) == 0)
		return super.OnUnrealCommand(cmd, arg);
	switch (cmd)
	{
		case class'UIUtilities_Input'.const.FXS_ARROW_UP:
		case class'UIUtilities_Input'.const.FXS_DPAD_UP:
			Select(Selected - 1);
			return true;
		case class'UIUtilities_Input'.const.FXS_ARROW_DOWN:
		case class'UIUtilities_Input'.const.FXS_DPAD_DOWN:
			Select(Selected + 1);
			return true;
		case class'UIUtilities_Input'.const.FXS_ARROW_LEFT:
		case class'UIUtilities_Input'.const.FXS_BUTTON_LBUMPER:
			ToTab((Tab + Tabs.Length - 1) % Tabs.Length);
			return true;
		case class'UIUtilities_Input'.const.FXS_ARROW_RIGHT:
		case class'UIUtilities_Input'.const.FXS_BUTTON_RBUMPER:
			ToTab((Tab + 1) % Tabs.Length);
			return true;
		case class'UIUtilities_Input'.const.FXS_KEY_ENTER:
		case class'UIUtilities_Input'.const.FXS_BUTTON_A:
			Accept();
			return true;
	}
	return super.OnUnrealCommand(cmd, arg);
}

defaultproperties
{
	// (Over EW's engineering, as EW shows it.)
	BaseCamera = ENGINEERING
	// (EW's: UIBuildItem and UIFoundry on UIDisplay_Engineering through Engineering_UIDisplayCam.)
	EWDisplay = UIDisplay_Engineering
	EWDisplayCamera = Engineering_UIDisplayCam
	Tabs(0) = 1
	Tabs(1) = 2
	Tabs(2) = 3
}
