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
