---
title: A rule-based player for missions, and an unattended campaign run
status: in-progress
priority: 20
dependsOn: [e2e-tests, nav-map]
---

# A rule-based player for missions, and an unattended campaign run

## Why

aek, 2026-11-28: "do the tactical missions have a good enough API that an agent could play them or possibly a small old
school AI could built so we could more deeply exercise the game?" An agent deciding move by move is too slow and costly
for volume; a small player of rules inside the mod plays as fast as the animations allow. It does not need to play well:
it needs to use Long War's abilities and perks in real fights again and again, walk every converted EW map, meet every
alien, and end missions both ways, so that what breaks shows up in the log rather than in the person's play sessions.

## What

1. **`LWX2AutoPlay`** (a test aid, the control port's `autoplay on|off|stats`): XCOM's turns played through XCOM 2's own
   rules, one action at a time once the game is at rest. Each unit's first rule that applies: heal a badly wounded
   squadmate; an area attack catching two aliens or more and no squadmate; reload an empty weapon; the best targeted
   ability at an alien (hit chance, a likely kill, a little more for an ability that is not the plain shot); move (toward
   the nearest alien, or to cover some 8 tiles from it with aliens in sight, near the squad, high cover best); overwatch or
   hunker down. Every decision logged and counted by ability.
2. **An unattended campaign run** (planned): the base's loop and the bot's missions repeated for game months, watching for
   crashes, soft locks, error lines, and abilities that act against Long War's rules.

## Report (2026-11-28, the bot's first missions)

- **Its first mission found a soft lock a player would hit:** the squad died to the last soldier and the mission never
  ended; the turns cycled with no XCOM unit (round 26 to 187). XCOM 2 leaves the squad-wipe loss to each mission's kismet,
  and on an EW map's plot there is none. **Fixed:** no one of XCOM's left standing on the field (dead, bleeding out or
  unconscious, the rest evacuated) ends the mission as lost (`UIScreenListener_LongWarX2Tactical.SquadDown`). Checked: a
  squad at 1 HP each, the bot playing into the aliens; the mission ended, then XCOM 2's mission summary, the flight home,
  EW's debrief with every soldier KIA, and EW's base.
- **The bot played** 9 turns, 41 actions, none refused: moves, rifle and pistol shots, Suppression, a reload. Tuned after:
  it had preferred the pistol over the rifle (an "ability, not the plain shot" bonus); plain shots now score alike, the
  pistol a little lower.

## Report (2026-11-28, a whole mission; the campaign runner)

- **A whole mission won by the bot:** the Highway, 12 aliens, 20 turns, 194 actions, none refused (moves, rifle, pistol and
  sniper shots, Suppression, four grenades at groups, reloads); then XCOM 2's mission summary.
- **`tools/test/campaign-run.sh [months] [hours]`:** a new campaign, then game months of it: the base's time and upkeep
  by the control port's `auto` (now with `-1`: stopping at each decision instead of resolving it), interceptions on EW's
  interception screen (the Geoscape's `act` on a UFO now opens EW's screen with the best ready jet), missions through
  XCOM 2's squad select and LAUNCH with the bot playing, the summary, the flight home, EW's debrief and the base, the
  council's month on EW's screens. Crashes (the game not answering: its log kept, the game restarted, a new campaign),
  soft locks (a screen that does not move, no new round for ten minutes: photographed, Esc), and at the end
  `logs/campaign/<time>/report.md`: soft locks and crashes, the bot's refused actions, the log's errors and script
  warnings without the known noise, the abilities used.

## Report (2026-11-28 evening, the first campaign run; mission goals)

- **The first unattended run** (`logs/campaign/20261128-1840/run.log`): three abduction missions won by the bot and played
  back to the base, three interceptions on EW's screen, then a council rescue (Street Hurricane) where the bot killed every
  alien and then overwatched for 634 turns: it knew nothing of the VIP. The runner then flailed in the pause menu.
- **Mission goals for the bot:** with no alien to go for, a soldier goes to a VIP not yet XCOM's; the VIP goes to XCOM's
  evac zone and evacuates (`Evac`); soldiers evacuate once no alien and no VIP is left; an objective's interaction
  (`Interact…`) is used when nothing is in sight. A unit at its goal stays. Every unit that ends a turn idle says why.
- **Fixed in the bot on the way:** `Evac` matched `PlaceEvacZone` (XCOM 2's flare: the bot moved the zone and chased it);
  ability names compared case-blind (`EVAC`); abilities that do not roll to hit scored as sure shots (15 Suppressions a
  mission); cover outweighed the goal with no alien left (the VIP shuffled between two covered tiles).
- **Checked:** the Street Hurricane rescue (`tools/test/bot-mission.sh 13`) played through: the VIP reached, walked to the
  Skyranger and evacuated, every alien dead, the mission won; with the aliens removed by the test aid the VIP part alone.
- **The runner:** a mission past 60 of the bot's turns is reported as a STALEMATE (photographed) and ended by the test aid;
  no Esc inside a mission.
- **A question for the person:** Long War's soldiers, MECs and SHIVs have XCOM 2's evac flare (`PlaceEvacZone`), which EW
  and Long War do not have (chat #1002).
- `tools/test/bot-mission.sh [council id|-] [max turns] [killaliens]`: one mission with the bot.

## Report (2026-11-29 night, the second campaign run: 6 hours)

`logs/campaign/20261128-2248/` (not committed): 17 missions played by the bot from squad select back to EW's base, 9
interceptions on EW's screen, council requests, the first council report, no crash. Found:
- **XCOM 2's strategy alerts at EW's base:** "LOW ON ENGINEERS" (the Avenger, covert actions, the Resistance Ring) came up
  after four missions; while one stood on the stack squad select no longer opened (the run's last hour). **Fixed:** XCOM 2's
  `UIAlert`s are closed as they open at EW's base, each logged (`UIScreenListener_LWX2NoXCom2Alerts`); EW's own alerts are
  ours (`UILWEWAlert`).
- **War of the Chosen's negative traits:** soldiers acquired them after missions (`eAlert_NegativeTraitAcquired` queued).
  Long War has none. **Fixed:** cured as the strategy layer opens after a mission, with XCOM 2's own cure
  (`LWFatigue.NoTraits`, `RecoverFromAllTraits`), each logged. The will system stays: Long War's fatigue shows as Tired.
- **Stalemates:** a landed UFO, the squad walking toward one alien for 60 turns (the bot now only takes a tile nearer its
  target when hunting, and says "no tile nearer … at x y z" when there is none: the next run tells whether that alien was
  out of reach); an abduction where the bot opened a door 1,140 times (doors toggle: now left out of its interactions).
- **The runner:** a mission whose squad select does not open is reported once (PROBLEM, photographed) and resolved, not
  tried again; the report lists XCOM 2's alerts closed and the traits cured.
- XCOM 2's log: one `MovementBorder: GenerateLoops has an infinite loop at tile 36 59 1` (a map's movement border), noted.
- **2026-11-29, the evac flare removed** (aek: "yes lets remove it i think we should aim towards a faithful reproduction as
  a starting point"): `PlaceEvacZone` taken from XCOM 2's soldier template and no longer added to the MEC and SHIV ones
  (`X2DownloadableContentInfo_LongWarX2.NoEvacFlare`); `Evac` stays for the zone at EW's Skyranger. To be checked in the
  game after the running campaign run.
- **2026-11-29, a crash found by the third run** (`logs/campaign/20261129-0505/crash-1.log`): a Seeker's cloak running out
  after its five turns crashed the game. XCOM 2's Vanish builds its end with the removing context read as an ability's
  (the Chosen Assassin's ends by her attacking); ended by a tick there is none, and the reveal was added to the
  visualization without a context ("ScoreVisualizationTreeNodesForPlacement called with a NULL PlaceNode->StateChangeContext").
  **Fixed (to be built and checked after the run):** `X2Effect_LWSeekerCloak`, XCOM 2's Vanish with its end built on the
  removing context itself, for Long War's Seeker.
- **The landed UFO stalemates:** on `LWX2_LSupplyShip_RockyGorge` XCOM 2's reach report gives every unit, soldiers and
  aliens alike, 1 tile ("Soldier:1/0"): nobody can move. On the test machine that map is converter 96's with a later plot
  (the all-maps reconversion was stopped part-way, 2026-11-28); to be converted again and looked at after the run.

## Report (2026-11-29 morning, the third run: three months)

`logs/campaign/20261129-0505/`: three game months in 4 hours 19 minutes: 20 missions, 14 interceptions, 3 council
reports; no soft lock; XCOM 2's alerts closed as they opened (LOW ON ENGINEERS, LOW ON SCIENTISTS).
- **The Seeker's cloak crash** (one crash, the runner restarting the game and going on): fixed and checked: a Seeker made
  to cloak, five turns passed, the cloak ended and the game went on; no "NULL PlaceNode" in the log.
- **The evac flare** is gone from every soldier (`use * PlaceEvacZone`: none has it); `Evac` is still theirs.
- **The two stalemates** were maps nobody could move on (`LSupplyShip_RockyGorge`, `DLC1_2_CnfndLight`): stale on the
  test machine (older conversions with later plots, the all-maps reconversion stopped part-way). Converted again: the
  soldiers reach 380 to 600 tiles each. Not a player's problem (the download converts every map afresh); the test
  machine's maps are all being converted again so the runs test what players get.

## Notes (2026-11-29, the fourth run's crash: open)

`logs/campaign/20261129-1319/crash-1.log`; XCOM 2's crash folder on wingpu (`…Logs\XCom-HTPC-NUC-CL469133-2026.11.29-15.44.35-Crash`:
minidump and a save of the moment). After a mission lost with the squad wiped (SquadDown), the strategy map loaded and
1.5 s later the game crashed: an access violation reading address 0 at `XCom2.exe+0xccc6a7` (`mov rdx,[rax]` then a
virtual call through it: a function returned no object), under the script interpreter's frames (`+0x12e267`,
`+0x159915`, `+0x12e2bc`). No script or mod line in between. The first second of the strategy map is when EW's base
places its pieces (the earlier campaign-start crash came from there too, but from freed vertex data, not a null object).
Seen once in about 30 returns from missions over the runs; the earlier test of a wiped squad returned cleanly. Next: whether
it recurs, and if so whether always after a wiped squad.

## Report (2026-11-29 evening, the fourth run: 31 missions)

`logs/campaign/20261129-1319/`: 31 missions, 15 interceptions, 2 council reports in 6 hours; the first run on every map
converted afresh, and on the click fix.
- **Both crashes had one cause** (the one recorded above, and a second at 18:52): a mission lost with the squad wiped
  ended the moment the last soldier fell; their ragdoll settled during the move to the strategy layer and submitted a
  tactical game state (`eGameRule_SyncTileLocationToCorpse`) that XCOM 2 never took into its history ("Game State Created
  but Never Added to History", with `eStrategyGameRule_StrategyGameStart` pending), and the strategy map crashed a second
  after loading. **Fixed:** the mission ends, lost or won, only once the game has shown what happened and is at rest
  (`VisualizerIdleAndUpToDateWithHistory`; checked every two seconds).
- **A mission no one can go on:** after four squads lost, every soldier was dead or wounded; the mission's button did
  nothing, "No soldier is able to go." written only on the Geoscape's development panel. **Fixed:** a dialog, NO SOLDIERS
  AVAILABLE, in our words (EW has none: its squad select would open empty). Checked with every soldier wounded by the
  test aid.
- **Landed UFOs:** three stalemates on landed UFO maps with the soldiers moving 2 or 3 times in 60 turns, on fresh
  conversions: next.

## Report (2026-11-30, the fifth campaign run: a rescue that never ended)

The fifth run (`logs/campaign/20261129-2143/`, the first with the squad-wipe fix, the click fix, the sky light and converter
101 maps) played 16 missions in four hours and was stopped by hand on the sixteenth. What it found:
- **A soft lock a player would hit, fixed:** a council rescue where the VIP and then the whole squad evacuated never ended;
  the turns cycled 1,100 rounds with no one of XCOM's on the field. Two causes: the end of a mission with no one left waited
  for the visualizer to be idle, and with no XCOM unit the game is busy at every change of player, so that moment never came
  (now: idle, or eight seconds on); and the mission's own objectives, whose evacuation may be their win, came after that
  check. Now they come first: the VIP out and the squad after them is won, as in EW (checked by test aid on a council rescue:
  the VIP and the six soldiers taken off the field, the mission won, XCOM 2's summary up); else lost.
- **Two "crashes" with no crash dump**: the game had stopped answering mid-mission while loading a unit's animations and
  effects. The runner had restarted it at the first unanswered question; it now asks for a minute and tells a HANG (the game
  running, silent) from a CRASH (gone).
- **Two stalemates.** On the Truckstop council map (`LWX2V_URB_Truckstop_Stream`) a Sectoid stood a tile from a soldier,
  unseen, and neither could reach the other; the aliens there never moved: an enclosed room XCOM 2 knows no way into (a
  door EW has that the plot lacks, only 2 added), open. The bot now goes for the next of the three nearest aliens when it
  can get no nearer to one. The other was a landed UFO.
- The runner also counts rounds past 150 as a stalemate (the bot counts no turn without action points).

## Report (2026-11-30, the sixth campaign run: three months clean)

`logs/campaign/20261130-0155/`: all three game months in 199 minutes, 18 missions, 7 interceptions, three council reports;
no crash, hang, stalemate or soft lock. Six of the 18 missions ended with the squad down, each back through the debrief to
the base with no crash, so the squad-wipe crash fix holds. From the third month every mission met EW's base with the
"NO SOLDIERS AVAILABLE" dialog: the losses had emptied the barracks and the runner never hired. Now it does as a player
replaces losses: six rookies (else fewer, as money and room allow) after each council report and whenever no squad can go,
through a new control-port aid, `hire <n>` (Long War's Hire Soldiers rule: §25 each, the barracks' room, nine days).

## Report (2026-11-30, the seventh campaign run: with hiring)

`logs/campaign/20261130-0520/`: three game months in 295 minutes, 25 missions played to their end, 17 interceptions, three
council reports; again no crash, hang, stalemate or soft lock. The hiring worked but over-ordered: every mission that found
no squad ordered six more while the first six were nine days out (24 in minutes), and the money ran out. Now the runner
hires only when none are on order (`hire <n> ifnone`; checked). The run's own report was written afterwards from its logs:
I had changed the runner's script while it ran, and bash, which reads a script as it goes, failed at its last step.

**The Truckstop stalemate, settled (2026-11-30):** not the map. A soldier put outside the room's door
(`XComInteractiveLevelActor` at tile 10 29) walked through it to 11 30 in three tiles: XCOM 2 paths through that door. It
was the bot: it stepped only to tiles nearer as the crow flies, so an alien a tile off behind the building's wall, the way
round through the door leading away first, was out of its reach for good. Now, with no nearer tile, it takes the way itself
(`WayToward`: the shortest path to a tile beside the goal, cut to one move). The bot then won the Truckstop assault in nine
turns, all ten aliens dead.

## Report (2026-11-30, the eighth campaign run)

`logs/campaign/20261130-1233/` (with the bot's way round walls and hiring only when none are on order): three game months
in 201 minutes, 19 missions, 7 interceptions, no crash, hang or stalemate. Its one soft lock was the runner's: back from a
mission the base had an EW alert over it, which the runner's return did not count as home (it now does; settle takes the
alert). The squads still run out by the third month: the bot loses rookie squads to Long War's aliens faster than nine-day
hires replace them; a runner matter, not the game's.

## Report (2026-11-30, the ninth campaign run: what the bot leaves untried)

`logs/campaign/20261130-1629/`: three game months, 15 missions, 11 interceptions, no crash, hang or soft lock; two
stalemates, both the bot's, both fixed:
- a lone soldier suppressed a wounded Sectoid every turn for sixty turns, Suppression (which does not roll to hit) scoring
  above a 41% shot; an ability that does not roll now scores below any shot the bot takes;
- on a landed UFO the squad chased a cloaked Seeker (species 23) round the map: a cloaked alien is no goal now; with only
  such left the squad holds on overwatch, as a player waits for it to strike.
New in the report: the ability-bar abilities XCOM 2 offered and the bot never used, a mission each. Most missed: pistol and
sniper overwatch, Hunker Down, Carry Unit, Run & Gun, the Battle Scanner; the squads rarely live long enough for more of
Long War's actives to show. Rules for those are next.

## Report (2026-12-01, the tenth campaign run; UFO doors)

`logs/campaign/20261130-2016/`: three game months in 275 minutes, 22 missions, 12 interceptions, no crash, hang or soft
lock; two stalemates:
- **A landed UFO** (LAbductor_FarmOutskirts): no soldier could find any way to tiles beside a Floater. Looked into on that
  map with test aids: **a closed alien door does not let units through.** Its interaction points pair across the doorway
  as XCOM 2 wants (Outside02 with Inside04 and so on, as the Truckstop's swing door, which units do walk through); the
  doorway's tiles are floor, enterable, not blocked; registering the doors with the tile data again changes nothing; yet a
  soldier three tiles from the door finds no path through it, only the long way round through other rooms. XCOM 2 links a
  door's socket pairs for pathing in native code (DestSocket: "connected to for pathing"), so what it wants of a five-tile
  alien door that a one-tile swing door has is not readable; next: what differs between the two placed actors (the alien
  door's AnimTree and states, its sockets' heights, its collision), and whether the aliens inside are as shut in. Matters
  for the player: on a landed or crashed UFO a room behind a closed alien door may be out of reach.
- **A terror mission**: the last soldier fired 52 pistol shots at a Chryssalid (113%) and its health stayed 10. The bot's
  lines for that mission are not in the saved game log (888 MB of XCOM 2's net-index noise); no damage reduction line for
  the Chryssalid either, so not Long War's reduction rounding to nothing. Open.

**The alien door, narrowed (2026-12-01):** opened by hand (a soldier at its socket, `Interact_OpenDoor`), the same door
lets units through at once: three tiles from 57 16 to 54 16, where closed it had no way through. So XCOM 2 paths through a
closed swing door (the Truckstop's) but not through a closed alien door, though both are interactive doors with paired
sockets; what decides that is native. In EW every door, the UFOs' sliding ones too, opens by itself as a unit passes. In
the port a player can still open an alien door by hand; the aliens' AI does not, so aliens can stay shut in a UFO's room
(the stalemates on landed UFOs). Next, in order of faithfulness: find what XCOM 2's pathing wants of a door (compare the
two placed actors field by field, and XCOM 2's own sliding doors, if it has any, in the SDK's content); failing that,
open an alien door as EW does, when a unit of either side moves next to it.

**UFO doors open as EW's do (2026-12-01, `LWX2AlienDoors`):** a closed alien door opens once a unit of either side stands
at one of its sockets, as XCOM 2's own OpenAllDoors cheat opens a door (the object's state interacted with, then, with the
state in the history, the door's animation played with no unit, so it does not wait for a unit's opening animation). The
bot, with no way to its goal, walks to the reachable socket of the closed alien door nearest it. Checked on
LAbductor_FarmOutskirts (the tenth run's stalemate): a soldier beside a door opened it, another then walked through in
three tiles; the bot won the map in its first try, all 14 aliens dead, one door opened by an alien Drone, one by a soldier.
Open: EW's slide into the wall does not pose the converted door (AnimTree and set as the swing doors', which do play), so an
opened alien door is hidden, as EW leaves it. Also fixed: the bot's way round cut its path to mobility tiles where XCOM 2
gives one move mobility ÷ 1.5.

## Report (2026-12-01, the eleventh campaign run)

`logs/campaign/20261201-0130/` (the first with the UFO doors): three game months in 262 minutes, 21 missions, 16
interceptions, no crash, hang or soft lock; a landed UFO played through. Two stalemates:
- a Floater at height 2 with no floor tile beside it: the bot now takes a floor tile within six of the goal when none
  beside it is reachable (`NearWay`);
- a cloaked Seeker one tile from the squad for sixty turns: never seen, never shot, and it never struck (EW's Seeker
  strangles from its cloak). The Seeker's AI in the port is the open question; the bot holds, as a player would.
Found in its log, fixed: **the Seeker's body warned of every missing bone every frame**, three million lines (the 888 MB
logs): EW's Seeker on the Faceless's pawn kept XCOM 2's physics asset (PHYS_Faceless on SM_Seeker). EW's bodies now take
their own physics asset by EW's naming where their package has one (PHYS_Seeker); the species check passes all 23 and
the log has no such warning.

**Open, seen in the same log:** every ~15 s, in one burst, the game loads each EW species' animation set synchronously
("FullyLoading in DynamicLoadObject: GameUnit_Seeker_SF (… AS_SeekerDefault)", the Outsider's, the Mechtoid's …), even with
no such unit on the field; 263 in a ten-minute mission. (Found and fixed the same day: see below.) A likely cause of hitches, and of the fifth run's
"hang" (the game silent while loading the Drone's set mid-mission). And the Seeker's AI: spawned beside the squad and
seen, it struck no one in three alien turns (its tree has Long War's Strangle first); the AI writes nothing to the log, so
that needs XCOM 2's AI debug output.

## Report (2026-12-01, the twelfth campaign run)

`logs/campaign/20261201-0619/`: two game months of three in its six hours, 20 missions, 17 interceptions, no crash or
hang. Its trouble was the bot's and the runner's:
- a council assault where two soldiers turned between two Chryssalids, back and forth over the same tiles for sixty turns:
  each soldier now keeps the alien it hunts until it dies or cannot be got nearer;
- a terror mission still running at the runner's hour (round 59, just short of its stalemate count): the runner left it and
  logged "settling inside a mission" 243 times to the end. A mission still on at the hour is now a stalemate, ended.

## Report (2026-12-01, the thirteenth campaign run; the reloads found)

`logs/campaign/20261201-1223/`: three game months in 282 minutes, 24 missions, 15 interceptions, no crash, hang or soft
lock; its game log 122 MB (888 before the Seeker's physics). Two stalemates, both a soldier unable to see a Floater: once
the last soldier stepped between two tiles beside it, 9 25 and 11 25, for 58 turns; the bot's nearby tile is now only one
nearer the goal than it stands. (A Floater spawned beside the squad is seen; these were somewhere out of sight.)

**The animation sets reloaded every few seconds, found and fixed:** a script call stack at each load showed the mod's own
body check (CheckSwept → ApplyAll → EnsureAnimSet / SeatWeapons), every two seconds for every unit, asking for each body's
animation set and weapon mesh; FindObject never found them (608 asks in a few minutes), and whenever the engine had
dropped them they were read from disk again ("FullyLoading", 3,836 in the run). Now `LWX2ContentCache` loads each once a
map and holds it: after the species check (each of the 23 spawned, all pass) two idle minutes had none; the 45 left are
each species' first load as it appears.

**The Seeker that never strikes, a lead (2026-12-01, not yet tested):** its tree (XCOM 2's Faceless's, `XComAI.ini`) tries
Long War's Strangle, then its cloak, in place of Scything Claws, and keeps the Faceless's move toward a melee target.
Strangle is XCOM 2's Bind, which takes only an adjacent target. If that melee move finds no melee ability on the Seeker
(Scything Claws gone, Strangle not one it counts), the Seeker never walks up to a soldier, so it never has one in reach;
what the campaign runs show (a cloaked Seeker beside the squad, or a tile off, for sixty turns). To test with the `bt` aid
on a Seeker: its melee move's nodes, then a move node of our own toward the nearest soldier before Strangle.

**wingpu after Windows Update's restart (17:48 UTC):** its desktop came back locked, so clicks and screenshots reached the
lock screen and the new download's click tests failed on every step (not the build). Asked the person to unlock it; set
wingpu not to lock when idle (no sign-in on wake, no screen saver, no screen or sleep timeout) and paused its updates for a
week (decision posted).

**The Seeker strikes now (2026-12-01):** the lead held. Its tree (`XComAI.ini`) now strangles a soldier beside it, else
cloaks, else moves in for the Strangle (the Viper's move for its Bind, else XCOM 2's hunt toward the nearest enemy).
Checked with a Seeker spawned six tiles from the squad with Long War's setup (`spawn LWX2Char_23 6 23`; without the species
number the spawn aid gives none of Long War's abilities, which had made an earlier test say nothing): within two alien turns
it had a soldier, whose health went 7, 6, 4 over the next turns.

## Report (2026-12-02, the fourteenth run; UFO ladders, started)

`logs/campaign/20261201-2311/`: three game months in 177 minutes, 14 missions, 11 interceptions, no crash, hang or soft
lock; the Seeker strikes (Strangle 96 times in the log). Its one stalemate, a landed UFO: a Sectoid at height 2 no soldier
had any way to. **EW's ladders, the UFOs' gravity lifts among them, were placed as plain pieces**: EW's maps carry them as
`XComLadder` actors (20 on a supply ship, 4 on the Abductor, 14 on the Trainyard), and XCOM 2 has the class nearly as EW's.
The converter now writes `Ladder=<kind>` and the plot places them as XCOM 2's `XComLadder` (its mesh on the ladder's own
component, EW's kind), registered with the tile data at the battle's start as the doors are. Checked on the Abductor: the
four load as XComLadders; **the climb does not connect yet** (a soldier at a ladder's foot finds no way to the roof beside
its top), and the cheat `ForceRebuildTiles` crashes the game on our plots. Next: the `ladders` aid's top and bottom as XCOM
2 computes them against the floors there, and XCOM 2's own ladders (mesh, collision) beside EW's. Until the climb works the
converter's version stays 101, so no download converts anyone's maps again for it.
The `ladders` aid on the Abductor: XCOM 2 takes ladder 1446's bottom at tile 13 31 0 and its top at 13 30 7 (455 units,
the UFO's wing, a floor units can enter); a soldier put on the bottom tile still finds no way to the top. So the ladder's
link is not in the tile data, though the actor is an XComLadder and is registered at the battle's start; the two mesh-less
ones (1448, 1449, 128 units) are EW's lifts. What XCOM 2 needs to link a ladder is native: next, an XCOM 2 parcel's own
ladder (how it is placed, its mesh's collision) beside ours, and whether the plot's world data, built in the editor with the
template, is what has the links.
XCOM 2's own placed ladder (AdventSecurityTower_3x3_A, read with our package tools) carries only StaticMesh,
StaticMeshComponent, Location, Rotation and CollisionComponent: nothing ours lacks. So it is not the actor's properties; it
is how and when XCOM 2 links a ladder into the tile data (native). Leads left: whether the links are made only as a map's
world data is first built (and our registration at the battle's start comes after, too late for ladders though not for
doors), and the ladder mesh's own collision at its top and bottom.

## Report (2026-12-02, the fifteenth campaign run: the first without a fault)

`logs/campaign/20261202-0224/` (with the Seeker's move for its Strangle): three game months in 213 minutes, 20 missions,
12 interceptions, and for the first time no stalemate, soft lock, crash or hang.

**The ladders climb (2026-12-02):** registered with the tile data alone they linked nothing; taken out of it and added again,
and the tiles at their top and bottom built again (`DebugRebuildTileData`), they do. Done for every ladder at the battle's
start (`LWX2PartPlacer.RegisterDoors`). Checked on the Abductor: both hull ladders go from the ground to the UFO's wing in one
step (13 31 0 to 13 30 7, 13 15 0 to 13 16 7), with no test aid but `put`. The two mesh-less ones (52 37 2 to 52 36 4) do not:
neither end is a floor units enter; likely pieces whose mesh did not come across, open. Converter 102: every map converted
again, so its ladders are XCOM 2's.
Checked on LSupplyShip_RockyGorge after every map was converted again (converter 102): 18 of its 19 ladders climb in one
step from foot to top (the hull's SupplyShipLadder_448s to the roof, the AlienLadderA_256s to the upper deck, the
AlienLadderA_192s, and all five AirLift_192s, the UFO's lifts); one AlienLadderA_192 (46 53 0) does not. The bot's 40 turns
there ended with a Drone at 51 60 0, east of every ladder, that no floor reached: the bot's limit, not the ladders'.

