// The Seeker's cloak (X2Ability_LWAliens.SeekerCloak): XCOM 2's Vanish, but shown ending whatever ended it. XCOM 2's
// builds the reveal with the removing context read as an ability's (the Chosen Assassin's Vanish ends by her attacking),
// and Long War's cloak also ends when its five turns run out, removed by a tick: no ability context, the reveal's
// animation added to the visualization with none, and the game crashed ("ScoreVisualizationTreeNodesForPlacement called
// with a NULL PlaceNode->StateChangeContext", the campaign runner's crash, 2026-11-29). Here the removing context itself.
class X2Effect_LWSeekerCloak extends X2Effect_Vanish;

protected function OnAddX2ActionsForVisualization_Removed(XComGameState VisualizeGameState, out VisualizationActionMetadata BuildTrack, const name EffectApplyResult, XComGameState_Effect RemovedEffect)
{
	local X2Action_ForceUnitVisiblity ForceVisiblityAction;
	local X2Action_PlayAdditiveAnim PlayAdditiveAnim;
	local X2Action_PlayAnimation PlayAnim;
	local XComGameState_Unit TestUnit;
	local XComGameStateContext Context;

	TestUnit = XComGameState_Unit(BuildTrack.StateObject_NewState);
	Context = VisualizeGameState.GetContext();
	if (TestUnit == none || TestUnit.bRemovedFromPlay || Context == none)
		return;
	// (What XCOM 2's does first: its persistent stat change's own.)
	super(X2Effect_PersistentStatChange).AddX2ActionsForVisualization_Removed(VisualizeGameState, BuildTrack, EffectApplyResult, RemovedEffect);
	ForceVisiblityAction = X2Action_ForceUnitVisiblity(class'X2Action_ForceUnitVisiblity'.static.AddToVisualizationTree(BuildTrack, Context));
	ForceVisiblityAction.ForcedVisible = eForceVisible;
	ForceVisiblityAction.bMatchToGameStateLoc = true;
	if (VanishRevealAnimName == '' && VanishRevealAdditiveAnimName != '')
	{
		PlayAdditiveAnim = X2Action_PlayAdditiveAnim(class'X2Action_PlayAdditiveAnim'.static.AddToVisualizationTree(BuildTrack, Context));
		PlayAdditiveAnim.AdditiveAnimParams.AnimName = VanishRevealAdditiveAnimName;
	}
	else if (VanishRevealAnimName != '')
	{
		PlayAnim = X2Action_PlayAnimation(class'X2Action_PlayAnimation'.static.AddToVisualizationTree(BuildTrack, Context));
		PlayAnim.Params.AnimName = VanishRevealAnimName;
	}
}
