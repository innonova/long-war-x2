#!/usr/bin/env bash
# One mission played by the mission bot (LWX2AutoPlay, features/autoplay.md), from a new campaign: a council mission made at
# once by its number (data/council.json's ids, e.g. 13 the Street Hurricane extraction), else time run until abductions;
# then squad select, LAUNCH, the briefing, and the bot until the mission ends or a number of its turns pass. Prints the end
# state, the bot's tally, and the units that ended a turn idle with why.
#   tools/test/bot-mission.sh [council id|-] [max turns] [killaliens]   (killaliens: the aliens removed at the start: the
#   mission's own objective alone, for the bot's goals)
set -uo pipefail
cd "$(dirname "$0")/../.."
council=${1:--}
maxturns=${2:-60}
lw() { tools/test/lw.sh "$@" 2>&1 | grep -v '^>'; }
state() { lw state | tail -1; }
timeout 1500 tools/test/new-campaign.sh 1 --begin >/dev/null 2>&1
if [[ "$council" != "-" ]]; then
  lw "council now $council" | tail -1
  n=$(lw decisions | grep "COUNCIL" | head -1 | sed -n 's/^decision \([0-9]*\).*/\1/p')
else
  for i in $(seq 1 30); do lw decisions | grep -q "abductions in" && break; lw "run 12" >/dev/null; done
  n=$(lw decisions | grep "abductions in" | head -1 | sed -n 's/^decision \([0-9]*\).*/\1/p')
fi
[[ -z "$n" ]] && { echo "no mission to take"; exit 1; }
lw "act $n" >/dev/null
for i in $(seq 1 20); do sleep 3; [[ "$(state)" == *screen=UILWSquadSelect* ]] && break; done
sleep 3
tools/test/on.sh 'tools\test\click-label.ps1 "LAUNCH"' >/dev/null 2>&1
for i in $(seq 1 60); do sleep 5; [[ "$(state)" == *DropShipBriefing* ]] && break; done
sleep 20
for i in $(seq 1 40); do tools/test/on.sh 'tools\test\key.ps1 Space 100' >/dev/null 2>&1; sleep 5; [[ "$(state)" == *phase=tactical*ready=1* ]] && break; done
echo "$(state | cut -c1-100)"
[[ "${3:-}" == killaliens ]] && { sleep 10; lw killaliens | tail -1; }
t0=$SECONDS
while (( SECONDS - t0 < 5400 )); do
  sleep 20
  st=$(state)
  [[ "$st" == *ended=1* || "$st" == *phase=strategy* ]] && break
  a=$(lw "autoplay stats")
  [[ "$a" == "autoplay off"* ]] && lw "autoplay on" >/dev/null
  [[ "$a" =~ turns\ ([0-9]+) ]] && (( BASH_REMATCH[1] >= maxturns )) && { echo "stopped at $maxturns turns"; break; }
done
echo "$(state | cut -c1-160)"
lw "autoplay stats" | cut -c1-700
tools/test/on.sh 'Select-String -Path "$env:USERPROFILE\Documents\My Games\XCOM2 War of the Chosen\XComGame\Logs\Launch.log" -Pattern "autoplay: .*(done with|FAILED)|missions: |council VIP" | Select-Object -Last 15 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(220,$_.Line.Length)) }' 2>&1 | tail -15
