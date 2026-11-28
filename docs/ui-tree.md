# The port's screens, as a player meets them

Every screen of Long War X2, where each is reached from, what is on it and where each entry leads, how it is left, whose
screen it is, and which click journeys check it. Checked against the code and the journeys by
`node tools/docs/ui-tree-check.mjs` (each node's **Journeys** line is written by it with `--fix`); the check runs with
every development build (`tools/test/sync-build.sh`). A screen added, a way between two screens added in the code, or a
journey's check changed: this file is changed with it.

**Kinds:**
- **EW**: Enemy Within's own screen, its Flash movie converted from the player's install (`tools/convert/ew-ui.ts`),
  driven by our class as EW's script drove it.
- **XCOM2**: XCOM 2's own screen, used as it is or with Long War's rules behind it (squad select, loadout, customization).
- **ours**: a screen of our own on XCOM 2's widgets, where neither game has one.
- **fallback**: shown only where the player's setup did not convert EW's screens; not on the player's path.

**Ways out, unless a node says otherwise:** every EW screen closes with Esc, a pad's B, a right click (on the press only,
one level per click) and EW's corner back arrow (on EW's strategy HUD), back to the screen it was opened from. Dialogs
close with their own CANCEL or BACK too.

Words in CAPITALS are the labels the player sees (EW's, from the player's install).

## Before a campaign

### `UILWEWMainMenu`
- **Kind:** EW (EW's Shell movie), over EW's Mission Control room converted as the menu's scene.
- **From:** the game's start; Exit to Main Menu in the pause menu.
- **Entries:**
  - LONG WAR → `UILWEWDifficulty`
  - CHARACTER POOL → XCOM 2's character pool (in MULTIPLAYER's place: the port has no multiplayer)
  - LOAD GAME → XCOM 2's load screen
  - OPTIONS → XCOM 2's options
  - EXIT TO DESKTOP
- **Out:** none (the root).
- **Journeys:** first-mission

### `UILWEWDifficulty`
- **Kind:** EW (EW's DifficultyMenu movie). XCOM 2's new-campaign screen stays under it, hidden, and starts the campaign.
- **From:** `UILWEWMainMenu` (LONG WAR).
- **Entries:**
  - the four difficulties (checkboxes), each with its description
  - ADVANCED OPTIONS → the same screen's second page (tutorial, Operation Progeny, Ironman …); Esc back to the first
  - SECOND WAVE → `UILWEWSecondWave`
  - START GAME (taken once) → `UILWStartSelect`
  - BACK → `UILWEWMainMenu`
- **Journeys:** first-mission

### `UILWEWSecondWave`
- **Kind:** EW (EW's GameplayToggles movie): Long War's 31 second-wave options in two columns, the description of the one
  under the mouse.
- **From:** `UILWEWDifficulty` (SECOND WAVE).
- **Out:** the back arrow, Esc → `UILWEWDifficulty`.
- **Journeys:** none

### `UILWStartSelect`
- **Kind:** EW (EW's ContinentSelect movie, as Long War's XGContinentUI drives it): SELECT BASE LOCATION, a country and
  its starting bonus per option.
- **From:** `UILWEWDifficulty` (START GAME), before the first mission, as in EW.
- **Entries:**
  - a country → its bonus in the info panel
  - Begin Game → the first mission's squad select (→ `UILWSquadSelect`, an abduction in the home continent), and after it
    the base; without the first mission (a setting) → `UILWEWHub` at once
  - where EW's base is not converted → `UILWGeoscape` instead of the hub
- **Journeys:** first-mission

## The base

### `UILWFacilityGrid`
- **Kind:** XCOM2, replaced (a ModClassOverride of XCOM 2's facility grid): the bottom of XCOM 2's screen stack, drawing
  nothing and taking no input, so that XCOM 2's "back to base" paths land under `UILWEWHub`. Where the hub is not up yet
  (a campaign's start) → `UILWStartSelect`.
- **Journeys:** none

### `UILWEWHub`
- **Kind:** EW (EW's StrategyHUD movie: the room tabs, MISSION CONTROL, the room menus) over EW's base converted from the
  player's install. EW's "!" marks a tab or Mission Control that wants the player.
- **From:** `UILWStartSelect` (Begin Game); the return after a mission (`UILWLootRecovered`); every screen below, closed.
- **Entries:** a room tab: the camera flies to the room and its menu opens under the tab.
  - RESEARCH:
    - START NEW / CHANGE RESEARCH PROJECT → `UILWEWResearch`
    - ACCESS RESEARCH ARCHIVES (greyed until two techs are done) → `UILWEWScienceLabs`
    - VISIT THE GENE LAB (once the Genetics Lab is built) → `UILWEWGeneLab`
    - REVIEW RESEARCH CREDITS (once one is held) → `UILWEWResearch` (its credits view)
    - (On entering after research is done: EW's research report first, `UILWEWScienceLabs`.)
  - ENGINEERING:
    - BUILD/BUY ITEMS → `UILWEWEngineering`
    - BUILD FACILITIES → `UILWEWBuildFacilities`
    - THE FOUNDRY (once built) → `UILWEWEngineering` (its Foundry view)
    - REPAIR BAY (once the Cybernetics Lab is built) → `UILWEWRepairBay`
    - AUGMENT SOLDIERS (and its research done) → `UILWEWCyberneticsLab`
    - (The three labs open through their common screen: → `UILWEWSoldierSlots`.)
  - BARRACKS:
    - VIEW SOLDIERS → `UILWEWSoldierList`
    - OFFICER TRAINING SCHOOL (once built) → `UILWEWOTS`
    - VISIT THE PSI LABS (once built) → `UILWEWPsiLabs`
    - VIEW THE MEMORIAL → `UILWEWMemorial`
    - HIRE SOLDIERS → `UILWEWHiring`
    - OFFICER PROMOTIONS (once an officer project is bought) → `UILWEWOfficers`
  - HANGAR:
    - VIEW AIRCRAFT LIST → `UILWEWHangar`
  - SITUATION ROOM (its wall live behind the menu):
    - LAUNCH SATELLITE → `UILWEWSituationRoom` (its satellites view)
    - BONUSES → `UIDialogueBox` (EW's satellite bonus dialog)
    - COVERT OPERATIONS (once EXALT is active) → `UILWEWSituationRoom` (EXALT's view)
    - VIEW XCOM FINANCES → `UILWEWFinances`
    - VISIT THE GRAY MARKET → `UILWEWGreyMarket`
    - PENDING REQUESTS (n) → `UILWEWPendingRequests`
  - MISSION CONTROL (above the clock) → `UILWGeoscape` with `UILWEWMissionControl` over it
- **Out:** Esc, a right click or the corner arrow leave a room for the base's view; at the base's view Esc opens the pause
  menu (`UIPauseMenu`).
- **Parts it keeps up:** `UILWEWStrategyHUD` (resources, clock, events, the back arrow), `UILWEWMovieKeeper`.
- **Fallbacks:** without EW's screens the same entries open → `UILWBase`, → `UILWOfficers`, → `UILWPsiLabs`,
  → `UIPersonnel_LWAugment`.
- **Journeys:** aek-repro, base-building, base-menus, first-mission, foundry, gene-mods, gray-market, hangar, officers, psi-labs, room-screens, satellite, soldier-and-rooms, strategy-actions

### Research

### `UILWEWResearch`
- **Kind:** EW (EW's ChooseTech movie on its 3D panel in the research lab, through EW's camera): CHOOSE RESEARCH, Long
  War's techs in its order, the selected one's time (FAST / NORMAL / SLOW), requirements and credits; or (REVIEW RESEARCH
  CREDITS) the credits held.
- **From:** `UILWEWHub` (RESEARCH); EW's RESEARCH COMPLETE alert (Assign New Research, `UILWEWAlert`); `UILWEWScienceLabs`
  (after a report).
- **Entries:** a tech → selected; a double click or BEGIN PROJECT → research begun, the screen closed.
- **Journeys:** base-menus, strategy-actions

### `UILWEWScienceLabs`
- **Kind:** EW (EW's ScienceLabs movie): the archives (every tech done) and EW's research report (codename, date, Long
  War's text, what it opened).
- **From:** `UILWEWHub` (ACCESS RESEARCH ARCHIVES, or on entering RESEARCH after a tech is done).
- **Entries:** a tech → its report alone; back → the list. After a new report: → `UILWEWResearch` (the next project).
- **Journeys:** none

### Engineering

### `UILWEWEngineering`
- **Kind:** EW (EW's BuildItem movie on its 3D panel in engineering): BUILD ITEMS by EW's tabs (weapons, armour,
  vehicles), how many XCOM holds, the cost, the item's words and picture. With the Foundry: its projects, BEGIN PROJECT.
- **From:** `UILWEWHub` (BUILD/BUY ITEMS, THE FOUNDRY).
- **Entries:**
  - a tab → its items; an item → selected (a click), its info shown
  - MANUFACTURE / BEGIN PROJECT, or a double click → `UILWEWManufacturing`
  - "?" → `UILWEWItemCard` (the item's card)
- **Fallback:** → `UILWEngineering` without EW's screens.
- **Journeys:** aek-repro, base-menus, foundry, strategy-actions

### `UILWEWManufacturing`
- **Kind:** EW (EW's Manufacturing movie): a dialog over engineering or the facility chooser. For an item: Project
  Duration, Requirements, ENGINEERS NEEDED, the quantity on EW's spinner (its arrows, the arrow keys, the wheel), EW's
  note, SUBMIT ORDER. For a Foundry project: BEGIN PROJECT, no quantity. For a facility: Time to Build, Requirements,
  its upkeep, BEGIN CONSTRUCTION.
- **From:** `UILWEWEngineering` (MANUFACTURE), `UILWEWChooseFacility` (a facility chosen).
- **Entries:** SUBMIT ORDER / BEGIN PROJECT → the project begun, back to the list; BEGIN CONSTRUCTION → the facility
  begun, this and the chooser closed (→ `UILWEWBuildFacilities`); BACK.
- **Out:** BACK, Esc; no corner arrow (its own BACK, as EW's).
- **Journeys:** base-building, foundry, strategy-actions

### `UILWEWItemCard`
- **Kind:** EW (EW's ItemCards movie): one card over the screen that asked for it: a craft weapon's (to hit at the three
  stances, range, rate, damage, penetration), a craft's, an item's.
- **From:** `UILWEWShipSummary` (WEAPON INFO, SHIP INFO), `UILWEWEngineering` ("?").
- **Out:** CLOSE, Esc, a right click; the screen under it stays in view.
- **Journeys:** none

### `UILWEWBuildFacilities`
- **Kind:** EW (EW's BuildFacilities movie over EW's base, through EW's Expansion camera): the base's tiles, the cursor.
- **From:** `UILWEWHub` (BUILD FACILITIES).
- **Entries:**
  - a rock tile → EXCAVATING (Long War's cost) at once
  - the shaft → an access lift
  - an empty tile → `UILWEWChooseFacility`
  - a facility → its removal (EW's confirmation)
- **Journeys:** aek-repro, base-building, base-menus

### `UILWEWChooseFacility`
- **Kind:** EW (EW's ChooseFacility movie, the camera on the tile): the facilities Long War allows there, "Required to
  Build" in EW's colours, each one's description, EW's holographic blueprint of the selected one.
- **From:** `UILWEWBuildFacilities` (an empty tile).
- **Entries:** a facility → selected (a click; a double click goes on); BEGIN CONSTRUCTION → `UILWEWManufacturing`
  (the facility's dialog); BACK → `UILWEWBuildFacilities`.
- **Journeys:** base-building

### `UILWEWRepairBay`
- **Kind:** EW (EW's MECInventory movie, as Long War made it the Repair Bay): REPAIR ALL, each damaged item, each repair
  under way.
- **From:** `UILWEWHub` (REPAIR BAY).
- **Entries:** a damaged item → EW's question, REPAIR / NOT NOW (a `UIDialogueBox`); REPAIR ALL likewise.
- **Journeys:** none

### `UILWEWCyberneticsLab`
- **Kind:** EW (EW's SoldierSlots movie, the lab's room; a kind of `UILWEWSoldierSlots`): the places, each soldier being
  augmented with the time left, (EMPTY) with ADD SOLDIER.
- **From:** `UILWEWHub` (AUGMENT SOLDIERS).
- **Entries:** ADD SOLDIER → `UILWEWSoldierList` (the lab's list), a soldier → Long War's price and days (a
  `UIDialogueBox`) → into the lab.
- **Fallback:** → `UIPersonnel_LWAugment`.
- **Journeys:** none

### Barracks

### `UILWEWSoldierList`
- **Kind:** EW (Long War's own SoldierList movie): Long War's rows (stats with icons, class in its colour, status with
  days, experience, psi XP), the per-class tally. For a lab: those who cannot go greyed.
- **From:** `UILWEWHub` (VIEW SOLDIERS); a lab's ADD SOLDIER (`UILWEWSoldierSlots`); the debrief's promotions
  (`UILWEWDebrief`).
- **Entries:** a soldier → `UILWEWSoldierSummary`; for a lab: a soldier → back to the lab with them. A soldier due
  officer promotion → `UILWEWOfficers`.
- **Journeys:** base-menus, gene-mods, psi-labs, soldier-and-rooms

### `UILWEWSoldierSummary`
- **Kind:** EW (EW's SoldierSummary movie on EW's summary panel in EW's armory, the soldier on EW's pad, through EW's
  camera): the soldier's header, stats (Long War's damage reduction among them), perks in EW's icons; previous/next
  soldier.
- **From:** `UILWEWSoldierList` (a soldier).
- **Entries (Long War's menu, in its order):**
  - ABILITIES → `UILWEWSoldierPromotion`
  - PSI-ABILITIES (a psi soldier, or the psi XP for one) → `UILWEWPsiPromotion`
  - GENE MODS (once the Genetics Lab is built; not MECs, SHIVs) → `UILWEWGeneMods`
  - LOADOUT → XCOM 2's loadout, `UIArmory_Loadout`, in EW's armory
  - CUSTOMIZE → XCOM 2's customization, `UICustomize_Menu`, through EW's customize camera
  - DISMISS → EW's confirmation (a `UIDialogueBox`)
  - an officer's insignia → `UILWEWOfficers`
- **Journeys:** gene-mods, soldier-and-rooms

### `UILWEWSoldierPromotion`
- **Kind:** EW (EW's SoldierPromotion movie on its panel in EW's armory): Long War's ranks (Specialist to Master
  Sergeant), three perks each in EW's icons; the rank to choose highlighted.
- **From:** `UILWEWSoldierSummary` (ABILITIES).
- **Entries:** a perk → EW's NEW TRAINING (a `UIDialogueBox`) → the perk and Long War's stat bonus.
- **Journeys:** soldier-and-rooms

### `UILWEWPsiPromotion`
- **Kind:** EW (the promotion movie in its psi mode): PSIONIC ABILITIES, Long War's psi ranks (Awakened to Master) and
  powers; the ranks the psi XP reaches open.
- **From:** `UILWEWSoldierSummary` (PSI-ABILITIES), `UILWEWPsiLabs` (a soldier added).
- **Entries:** a power → NEW TRAINING (a `UIDialogueBox`) → training begun in the Psi Labs.
- **Journeys:** psi-labs

### `UILWEWGeneMods`
- **Kind:** EW (EW's SoldierGeneMods movie, the soldier on the Genetics Lab's plinth): five body parts, two mods each,
  locked until their autopsy; CONFIRM GENE IMPLANTS.
- **From:** `UILWEWSoldierSummary` (GENE MODS), `UILWEWGeneLab` (a soldier added).
- **Entries:** a mod → chosen (CLICK TO REMOVE); CONFIRM GENE IMPLANTS → EW's confirmation (a `UIDialogueBox`) → the
  soldier into a tank. Without a soldier given → `UIPersonnel_LWGene` (XCOM 2's list of those who can go).
- **Journeys:** gene-mods

### `UILWEWPsiLabs`
- **Kind:** EW (a kind of `UILWEWSoldierSlots`): Current Psionic Training, each trainee's power, chance and time left,
  REMOVE SOLDIER, (EMPTY) with ADD SOLDIER.
- **From:** `UILWEWHub` (VISIT THE PSI LABS).
- **Entries:** ADD SOLDIER → `UILWEWSoldierList` (the lab's) → `UILWEWPsiPromotion`; REMOVE SOLDIER → Long War's
  confirmation (a `UIDialogueBox`).
- **Fallback:** → `UILWPsiLabs`.
- **Journeys:** psi-labs

### `UILWEWGeneLab`
- **Kind:** EW (a kind of `UILWEWSoldierSlots`): the tanks, each soldier's time left, (EMPTY) with ADD SOLDIER.
- **From:** `UILWEWHub` (VISIT THE GENE LAB, in the research room's menu, as in EW).
- **Entries:** ADD SOLDIER → `UILWEWSoldierList` (the lab's) → `UILWEWGeneMods`.
- **Journeys:** none

### `UILWEWSoldierSlots`
- **Kind:** EW: the labs' common screen (EW's SoldierSlots movie); shown as `UILWEWPsiLabs`, `UILWEWGeneLab`,
  `UILWEWCyberneticsLab`.
- **Entries:** ADD SOLDIER → `UILWEWSoldierList`.
- **Journeys:** none

### `UILWEWOTS`
- **Kind:** EW (EW's OfficerTrainingSchool movie): Long War's seven projects (Squad Size I and II, the officer
  projects), cost, description; PURCHASE.
- **From:** `UILWEWHub` (OFFICER TRAINING SCHOOL).
- **Entries:** a project → PURCHASE → EW's CONFIRM UPGRADE (a `UIDialogueBox`) → bought.
- **Journeys:** officers

### `UILWEWOfficers`
- **Kind:** EW (EW's Medals movie, as Long War made it Officer Billets): the five officer ranks and their open billets.
- **From:** `UILWEWHub` (OFFICER PROMOTIONS), `UILWEWSoldierList`, `UILWEWSoldierSummary`.
- **Entries:** a rank → `UIPersonnel_LWOfficer` (those who can be promoted to it) → a soldier → the rank's two powers →
  promoted.
- **Fallback:** → `UILWOfficers`.
- **Journeys:** none

### `UILWEWMemorial`
- **Kind:** EW (EW's Memorial movie, through EW's memorial camera): the fallen, their kills, missions, last operation,
  date and cause.
- **From:** `UILWEWHub` (VIEW THE MEMORIAL).
- **Journeys:** room-screens

### `UILWEWHiring`
- **Kind:** EW (EW's Hiring movie): a dialog over the barracks: the count on its spinner, the cost (§25 each), the
  barracks' room; HIRE, CANCEL.
- **From:** `UILWEWHub` (HIRE SOLDIERS); `UILWEWHangar` (ORDER INTERCEPTORS: the same movie as EW's order dialog).
- **Out:** CANCEL, Esc; no corner arrow (as EW's).
- **Journeys:** room-screens

### `UIArmory_LWMainMenu`
- **Kind:** XCOM2 (XCOM 2's armory menu, with Long War's Commander's Choice), in EW's armory room.
- **From:** squad select's EDIT on a soldier's card (`UILWSquadSelect`).
- **Entries:** PROMOTE (a rookie, Commander's Choice) → `UILWChooseClass`; LOADOUT → `UIArmory_Loadout`; CUSTOMIZE →
  `UICustomize_Menu`.
- **Out:** its back arrow → `UILWSquadSelect` (it leaves straight back: EW's hangar has no scene for XCOM 2's).
- **Journeys:** geoscape-mission

### `UILWChooseClass`
- **Kind:** XCOM2 (its class chooser) with Long War's eight classes (second wave: Commander's Choice).
- **From:** `UIArmory_LWMainMenu` (PROMOTE).
- **Journeys:** none

### `UIArmory_Loadout`
- **Kind:** XCOM2, in EW's armory room (the soldier on EW's pad): Long War's items in XCOM 2's slots.
- **From:** `UILWEWSoldierSummary` (LOADOUT), `UIArmory_LWMainMenu`.
- **Out:** its own back arrow (EW's corner arrow hidden over it).
- **Journeys:** soldier-and-rooms

### `UICustomize_Menu`
- **Kind:** XCOM2, through EW's customize camera, its menu on EW's panel: Character Info, Head, Body, Weapon, Save to
  Character Pool; the head and legs views nearer (per-view camera shifts).
- **From:** `UILWEWSoldierSummary` (CUSTOMIZE), `UIArmory_LWMainMenu`.
- **Entries:** its sub-views (XCOM 2's); previous/next soldier (the soldier on EW's pad).
- **Out:** its own back arrow (the HUD's navigation, as in XCOM 2's armory), Esc, a right click.
- **Journeys:** soldier-and-rooms

### Hangar

### `UILWEWHangar`
- **Kind:** EW (EW's ShipList movie): XCOM's craft by continent, weapons and status, interceptors on order, empty bays.
- **From:** `UILWEWHub` (VIEW AIRCRAFT LIST).
- **Entries:**
  - a craft → `UILWEWShipSummary`
  - ORDER INTERCEPTORS → `UILWEWHiring` (EW's order dialog, the hiring movie: initial and monthly cost; ORDER, CANCEL ORDER)
  - an empty bay elsewhere → CONFIRM TRANSFER
  - a transfer refused → `UILWEWAlert` (EW's alert)
- **Fallback:** → `UILWHangar`.
- **Journeys:** base-menus, hangar, soldier-and-rooms

### `UILWEWShipSummary`
- **Kind:** EW (EW's ShipSummary movie; the chosen jet alone on bay 1's pad through EW's camera): callsign, status, kills,
  its weapon.
- **From:** `UILWEWHangar` (a craft).
- **Entries:** EDIT LOADOUT → `UILWEWShipLoadout` (refused while a retaliation UFO flies: `UILWEWAlert`); WEAPON INFO,
  SHIP INFO → `UILWEWItemCard`; RENAME (one of Long War's pilots); DISMISS SHIP → confirmation.
- **Journeys:** hangar

### `UILWEWShipLoadout`
- **Kind:** EW (EW's ShipLoadout movie): CHOOSE LOADOUT, the craft weapons held, the first selected with EW's
  description.
- **From:** `UILWEWShipSummary` (EDIT LOADOUT).
- **Entries:** a weapon → fitted, back → `UILWEWShipSummary`.
- **Journeys:** hangar

### Situation Room

### `UILWEWSituationRoom`
- **Kind:** EW (EW's SituationRoom movie on EW's wall in the room): the council's countries with panic, funding and
  satellites, the map; WORLD NEWS. Three views: the wall (always up while at the base), the satellites' view (LAUNCH
  SATELLITE, with `UILWEWSituationRoomHUD`), EXALT's covert operations.
- **From:** `UILWEWHub` (LAUNCH SATELLITE, COVERT OPERATIONS); the hub keeps the wall up.
- **Entries:**
  - LAUNCH SATELLITE's view → `UILWEWSituationRoomHUD` over it; a country → EW's confirmation (a `UIDialogueBox`) →
    Launch Satellite
  - EXALT's view: a cell → `UIPersonnel_LWCovert` (who may go)
- **Parts:** `UILWEWMapBackdrop`, `UILWEWObjectives`.
- **Journeys:** none

### `UILWEWSituationRoomHUD`
- **Kind:** EW (EW's SituationRoomHUD movie) over the satellites' view: the continent's panel, the satellites'
  AVAILABLE / IN ORBIT counters, "+" on the countries without a satellite.
- **From:** `UILWEWSituationRoom` (its satellites' view).
- **Journeys:** satellite, soldier-and-rooms

### `UILWEWFinances`
- **Kind:** EW (EW's BaseFinances movie): XCOM's cash flow statement: gross funding, craft and facility upkeep in EW's
  order, net.
- **From:** `UILWEWHub` (VIEW XCOM FINANCES).
- **Journeys:** room-screens

### `UILWEWGreyMarket`
- **Kind:** EW (EW's GreyMarket movie): what the grey market buys, how many in storage, the price, how many to sell.
- **From:** `UILWEWHub` (VISIT THE GRAY MARKET).
- **Entries:** an item's arrows → how many to sell; SELL → sold.
- **Journeys:** gray-market

### `UILWEWPendingRequests`
- **Kind:** EW (EW's PendingRequests movie): the council's open requests, EW's statuses, hours left.
- **From:** `UILWEWHub` (PENDING REQUESTS).
- **Entries:** an item request → `UILWEWCouncilRequest`.
- **Out:** its own CANCEL, Esc; no corner arrow.
- **Journeys:** room-screens

### `UILWEWCouncilRequest`
- **Kind:** EW (EW's FundingCouncilRequests movie): REQUEST FROM a country, the items asked for and in storage, the
  rewards; GIVE / REFUSE.
- **From:** `UILWEWPendingRequests`; a new request at once from Mission Control (`UILWEWAlert`, `UILWEWMissionControl`).
- **Journeys:** none

## Mission Control

### `UILWGeoscape`
- **Kind:** ours: Long War's Geoscape (its state: decisions, events, the council, the clock), beneath
  `UILWEWMissionControl`, which shows it in EW's form. Its own panel shows only in development (test aids).
- **From:** `UILWEWHub` (MISSION CONTROL).
- **Entries:**
  - on opening → `UILWEWMissionControl` over it
  - each decision → `UILWEWAlert`: a UFO to intercept → `UILWEWInterception` (fallback → `UILWInterception`); a
    mission → `UILWSquadSelect`
  - the council's month → `UILWEWWorldReport`
  - its development panel: → `UILWEWEngineering`, → `UILWEWHangar`, → `UILWEWGreyMarket`, → `UILWEWSituationRoom`,
    → `UILWBase`
- **Journeys:** none

### `UILWEWMissionControl`
- **Kind:** EW (EW's MissionControl movie): MISSIONS (the missions waiting), SCAN FOR ACTIVITY (the clock runs, the
  scan shown), UPCOMING EVENTS, EW's notices (an item built, soldiers arrived …).
- **From:** `UILWEWHub` (MISSION CONTROL), over `UILWGeoscape`.
- **Entries:** SCAN FOR ACTIVITY → the clock runs until something wants a decision → `UILWEWAlert`; a mission in the
  list → its alert (`UILWEWAlert`); a council request → `UILWEWCouncilRequest`.
- **Journeys:** month-end, strategy-actions

### `UILWEWAlert`
- **Kind:** EW (EW's alerts in the MissionControl movie). The kinds: UFO CONTACT (RadarContact), UFO crashed, UFO
  landed, ALIEN ABDUCTIONS, terror, alien base, temple ship, EXALT, RESEARCH COMPLETE.
- **From:** `UILWEWMissionControl` (a scan's event, a mission in the list), `UILWGeoscape`.
- **Entries:**
  - UFO CONTACT: SCRAMBLE INTERCEPTORS → the jets (stance DEF / BAL / AGG) → `UILWEWInterception`; IGNORE CONTACT
  - abductions: VIEW ABDUCTION SITE → the site chosen (EW's site selection) → Confirm → `UILWSquadSelect`
  - crash site, landed UFO, terror, alien base, temple ship: SEND SKYRANGER → `UILWSquadSelect`; IGNORE
  - RESEARCH COMPLETE: ASSIGN NEW RESEARCH → `UILWEWHub` (the research room) → `UILWEWResearch`; CARRY ON
  - a new council request → `UILWEWCouncilRequest` at once, as EW's Mission Control opens it
- **Part:** `UILWEWAlertTarget` takes the alert's clicks.
- **Journeys:** geoscape-mission

### `UILWEWInterception`
- **Kind:** EW (EW's Interception movie on its panel in Mission Control, through EW's camera), Long War's air war behind
  it: the contact-loss countdown, the fight, AIM, DODGE, TRACK, ABORT, EW's STATUS REPORT.
- **From:** `UILWEWAlert` (UFO CONTACT, a jet launched).
- **Out:** ABORT (or Esc, B, a right click) breaks off; on the report LEAVE REPORT (or Enter, Esc) → `UILWEWMissionControl`.
  Nothing closes it mid-fight.
- **Journeys:** interception, interception-abort, interception-modules

### `UILWEWWorldReport`
- **Kind:** EW (EW's WorldReport movie): the council's transmission, countries withdrawn; then the month's report.
- **From:** `UILWGeoscape` (the month's end).
- **Entries:** on → `UILWEWEndOfMonth`.
- **Journeys:** month-end

### `UILWEWEndOfMonth`
- **Kind:** EW (EW's EndOfMonthReport movie): the council's grade, each continent's specialists and bonus, the funding.
- **From:** `UILWEWWorldReport`.
- **Journeys:** month-end

## A mission

### `UILWSquadSelect`
- **Kind:** XCOM2 (its squad select) in EW's hangar, the soldiers over their cards; the mission's name and objective
  Long War's.
- **From:** `UILWEWAlert` (a mission sent), `UILWStartSelect` (the first mission).
- **Entries:** a soldier's card → EDIT (shown while the mouse is over the card) → `UIArmory_LWMainMenu`; REMOVE; an
  empty card → XCOM 2's soldier list; LAUNCH MISSION → `UILWDropShipBriefing`.
- **Out:** its own back arrow → `UILWGeoscape` (the mission waits where it was).
- **Journeys:** geoscape-mission

### `UILWDropShipBriefing`
- **Kind:** XCOM2 (its dropship briefing while the map loads), with Long War's country, objective and EW's situation
  text.
- **From:** `UILWSquadSelect` (LAUNCH).
- **Entries:** a key → the mission (XCOM 2's tactical HUD, `UITacticalHUD`).
- **Journeys:** first-mission, geoscape-mission

### `UITacticalHUD`
- **Kind:** XCOM2, with Long War's abilities on its bar (EW's names and help), EW's radar (`UILWEWRadar`) for the Motion
  Tracker and Bioelectric Skin.
- **From:** `UILWDropShipBriefing`.
- **Entries:** Esc → `UIPauseMenu`; the mission won or lost → `UIMissionSummary`.
- **Journeys:** none

### `UIMissionSummary`
- **Kind:** XCOM2: the mission's summary (the result, kills, the turns), as XCOM 2 shows it.
- **From:** `UITacticalHUD` (the mission over).
- **Entries:** CONTINUE → `UILWDropShipBriefingEnd` (the flight home) → `UILWEWDebrief`.
- **Journeys:** first-mission

### `UIPauseMenu`
- **Kind:** XCOM2: Return to Game, Save, Load, Options, Restart Mission (in a mission), Exit to Main Menu, Quit.
- **From:** `UITacticalHUD` (Esc), `UILWEWHub` (Esc at the base's view).
- **Journeys:** geoscape-mission

### `UIDialogueBox`
- **Kind:** XCOM2's dialog, for EW's confirmations (NEW TRAINING, CONFIRM UPGRADE, Launch Satellite, gene implants …);
  the EW screen beneath stays in view.
- **From:** the screens whose entries say so.
- **Journeys:** gene-mods, geoscape-mission, officers, psi-labs, room-screens, satellite

### `UILWDropShipBriefingEnd`
- **Kind:** XCOM2 (its dropship home), without XCOM 2's strategy tips.
- **From:** `UIMissionSummary` (CONTINUE).
- **Journeys:** first-mission

### `UILWAfterAction`
- **Kind:** XCOM2 replaced (a ModClassOverride of its After Action screen): EW's debrief in its place; XCOM 2's own
  bookkeeping kept.
- **From:** the return from a mission.
- **Entries:** → `UILWEWDebrief`, then → `UILWLootRecovered`.
- **Journeys:** none

### `UILWEWDebrief`
- **Kind:** EW (EW's Debrief movie through EW's Cargo camera on the hangar): After Action Report (each soldier's Long
  War status, promotions due), Artifacts Recovered; after council missions EW's council debrief.
- **From:** `UILWAfterAction`.
- **Entries:** a soldier due promotion → `UILWEWSoldierList` / `UILWEWSoldierSummary`; on → `UILWLootRecovered`.
- **Journeys:** first-mission

### `UILWLootRecovered`
- **Kind:** XCOM2 (its loot screen), ending straight in the return to EW's base.
- **From:** `UILWAfterAction`.
- **Entries:** on → `UILWEWHub`.
- **Journeys:** none

## Fallbacks

Shown only where the player's setup did not convert EW's screens, or for development.

### `UILWBase`
- **Kind:** fallback: Long War's base on XCOM 2's widgets (tiles, facilities).
- **Entries:** → `UILWHeadquarters`.

### `UILWEngineering`
- **Kind:** fallback: engineering on XCOM 2's widgets.

### `UILWHangar`
- **Kind:** fallback: the hangar on XCOM 2's widgets.

### `UILWHeadquarters`
- **Kind:** fallback: the first headquarters screen of our own (an experiment), the Geoscape's base class.
- **Entries:** → `UILWInterception`.

### `UILWInterception`
- **Kind:** fallback: the air war on XCOM 2's widgets (also the demo from the main menu in development).

### `UILWOfficers`
- **Kind:** fallback: officer promotions on XCOM 2's widgets.
- **Entries:** → `UIPersonnel_LWOfficer`.

### `UILWPsiLabs`
- **Kind:** fallback: the Psi Labs on XCOM 2's widgets.
- **Entries:** → `UIPersonnel_LWPsi`.

### `UIPersonnel_LWAugment`
- **Kind:** fallback: XCOM 2's soldier list for the Cybernetics Lab.
- **Entries:** → `UILWPsiLabs`.

## XCOM 2's soldier lists with Long War's rules

### `UIPersonnel_LWOfficer`
- **Kind:** XCOM2 (its soldier list): those Long War lets be promoted to an officer rank.
- **From:** `UILWEWOfficers`.
- **Journeys:** none

### `UIPersonnel_LWGene`
- **Kind:** XCOM2 (its soldier list): those who can go into a gene tank.
- **From:** `UILWEWGeneMods`.
- **Journeys:** none

### `UIPersonnel_LWPsi`
- **Kind:** XCOM2 (its soldier list): those the Psi Labs take.
- **From:** `UILWPsiLabs`.
- **Journeys:** none

### `UIPersonnel_LWCovert`
- **Kind:** XCOM2 (its soldier list): those Long War lets go as a covert operative.
- **From:** `UILWEWSituationRoom` (EXALT's view).
- **Journeys:** none

## Parts

Parts of screens, not screens of their own:

- `UILWEWScreen`: the base class of every EW screen (loading its movie, EW's stage on XCOM 2's, the ways out).
- `UILWEWStrategyHUD`: EW's strategy HUD under the base's screens: resources, clock, events, the corner back arrow.
- `UILWEWMovieKeeper`: a hidden copy of Mission Control's movie kept loaded (Flash's classes are global).
- `UILWEWMapBackdrop`: the black behind the Situation Room.
- `UILWEWObjectives`: the objectives panel on the Situation Room's view.
- `UILWEWAlertTarget`: takes an EW alert's clicks at its Flash path.
- `UILWEWRadar`: EW's radar on XCOM 2's tactical HUD.
- `UILWClassListItem`: a row of the class chooser.
- `UIPersonnel_LWSoldierListItem`: a row of XCOM 2's soldier lists with Long War's stats.
- `UISoldierHeader_LW`: XCOM 2's soldier header with Long War's stats.
