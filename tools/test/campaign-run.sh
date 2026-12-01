#!/usr/bin/env bash
# An unattended campaign (features/autoplay.md): a new campaign at EW's base, then game months of it, its decisions taken
# through the player's screens: the base's time and upkeep by the control port's auto (research kept going, satellites
# bought and launched, interceptors replaced; stopping at each decision), interceptions on EW's interception screen,
# missions through XCOM 2's squad select with the mission bot playing XCOM's turns (LWX2AutoPlay), the debrief and the
# return, the council's month on EW's screens. Watched for crashes (the game gone), soft locks (no progress on a screen),
# and the log's errors; written to logs/campaign/<time>/ (run.log, report.md, screenshots of what stuck, the game's log).
#   tools/test/campaign-run.sh [months] [hours]      (default 3 game months, at most 8 hours of real time)
# The game must be up (it is restarted after a crash, in a new campaign).
set -uo pipefail
cd "$(dirname "$0")/../.."
months=${1:-3}
limit=$(( ${2:-8} * 3600 ))
out=logs/campaign/$(date -u +%Y%m%d-%H%M)
mkdir -p "$out"
log() { echo "$(date -u +%H:%M:%S) $*" | tee -a "$out/run.log"; }
lw() { tools/test/lw.sh "$@" 2>&1 | grep -v '^>'; }
state() { lw state | tail -1; }
field() { sed -n "s/.* $1=\([^ ]*\).*/\1/p" <<< " $2"; }
key() { tools/test/on.sh "tools\\test\\key.ps1 $1 100" >/dev/null 2>&1; }
click() { tools/test/on.sh "tools\\test\\click-label.ps1 \"$1\"" 2>&1 | tail -1; }
shot() { tools/test/shot.sh "$out/$1.png" >/dev/null 2>&1; }
start=$SECONDS; reports=0; missions=0; intercepts=0; stuck=0; stalemates=0; crashes=0; days=0

fresh() {
  log "new campaign"
  timeout 1500 tools/test/new-campaign.sh 1 --begin >/dev/null 2>&1
}

# Wait until the state line has a screen in the list (|-separated) or the time passes; prints the state.
waitscreen() {
  local want=$1 secs=$2 t0=$SECONDS st
  while (( SECONDS - t0 < secs )); do
    st=$(state)
    [[ "$st" =~ screen=($want)[[:space:]] ]] && { echo "$st"; return 0; }
    sleep 3
  done
  echo "$st"; return 1
}

# A soft lock: logged, photographed, then Esc and a right click to get out.
softlock() {
  stuck=$((stuck+1))
  log "SOFT LOCK $1 ($(state | cut -c1-200))"
  shot "stuck-$stuck"
  tools/test/on.sh 'tools\test\esc.ps1' 'tools\test\click.ps1 960 540 -Right' >/dev/null 2>&1
}

# The game answering, else restarted in a new campaign. (Asked again for a minute first: loading a unit's animations
# in a mission can hold the game a while, and one unanswered question had a live game restarted as a crash, the fifth
# run's first; a game still running and silent is a HANG, one gone a CRASH.)
alive() {
  local k
  for k in 1 2 3 4 5 6; do
    [[ "$(state)" == *phase=* ]] && return 0
    sleep 10
  done
  crashes=$((crashes+1))
  if tools/test/on.sh 'if (Get-Process XCom2 -ErrorAction SilentlyContinue) { "running" } else { "gone" }' 2>/dev/null | grep -q running; then
    log "HANG: the game is running but has not answered for a minute"
  else
    log "CRASH: the game is gone"
  fi
  tools/test/on.sh 'Copy-Item "$env:USERPROFILE\Documents\My Games\XCOM2 War of the Chosen\XComGame\Logs\Launch.log" C:\Users\aekms\lwx2-crash.log -Force' >/dev/null 2>&1
  scp -q wingpu:lwx2-crash.log "$out/crash-$crashes.log" 2>/dev/null
  tools/test/on.sh 'tools\test\stop-game.ps1' 'tools\test\start-game.ps1' >/dev/null 2>&1
  fresh
  return 1
}

# The screens a decision leaves up (council reports, dialogs, alerts) taken as a player would.
settle() {
  local st scr n=0
  while (( n++ < 12 )); do
    st=$(state); scr=$(field screen "$st")
    # (In a mission nothing here is the strategy layer's to settle: Esc would only open the pause menu.)
    [[ "$st" == *phase=tactical* && "$scr" != UIMissionSummary ]] && { softlock "settling inside a mission"; return; }
    case "$scr" in
      UILWEWHub|UILWGeoscape|UILWEWMissionControl) return 0 ;;
      UILWEWWorldReport) key Enter; sleep 3; click NEXT >/dev/null; sleep 2 ;;
      UILWEWEndOfMonth) reports=$((reports+1)); log "council report $reports"; shot "month-$reports"; key Enter; sleep 3; hire ;;
      UIDialogueBox|UILWEWAlert|UILWEWCouncilRequest) key Enter; sleep 3; [[ "$(field screen "$(state)")" == "$scr" ]] && { tools/test/on.sh 'tools\test\esc.ps1' >/dev/null 2>&1; sleep 2; } ;;
      *) tools/test/on.sh 'tools\test\esc.ps1' >/dev/null 2>&1; sleep 3 ;;
    esac
  done
  softlock "settling on $scr"
}

# Rookies ordered as a player replaces losses, when none are on order already (Hire Soldiers' rule: Long War's cost, room, nine days): six, else as many as
# money and room allow. (The sixth run's squads ran out in its third month and every mission after showed "no soldiers".)
hire() {
  local n r
  for n in 6 4 2 1; do
    r=$(lw "hire $n ifnone" | tail -1)
    [[ "$r" == *"on order already"* ]] && { log "hired none: $r"; return 0; }
    [[ "$r" == ok* ]] && { log "hired: $r"; return 0; }
  done
  log "hired none: $r"
}

interception() {
  local n=$1 t0=$SECONDS
  intercepts=$((intercepts+1))
  lw "act $n" >/dev/null
  if ! waitscreen 'UILWEWInterception' 20 >/dev/null; then log "interception $intercepts: EW's screen did not open"; settle; return; fi
  while (( SECONDS - t0 < 120 )); do
    sleep 5
    [[ "$(field screen "$(state)")" != UILWEWInterception ]] && break
    key Enter
  done
  [[ "$(field screen "$(state)")" == UILWEWInterception ]] && softlock "interception $intercepts never ended"
  log "interception $intercepts: $(lw hangar | head -1 | cut -c1-120)"
  settle
}

mission() {
  local n=$1 label=$2 st t0 lastround=-1 since
  missions=$((missions+1))
  log "mission $missions: $label"
  lw "act $n" >/dev/null
  if ! waitscreen 'UILWSquadSelect' 40 >/dev/null; then
    # (Logged as a problem, photographed, and the decision resolved so the campaign goes on: it had been tried again and
    # again, 83 times in the second run.)
    log "PROBLEM mission $missions ($label): no squad select ($(state | cut -c1-120))"
    shot "no-squad-select-$missions"
    hire
    missions=$((missions-1))
    settle
    lw "resolve $n won" >/dev/null
    return
  fi
  sleep 3
  click "LAUNCH" >/dev/null
  if ! waitscreen 'UILWDropShipBriefing' 300 >/dev/null; then softlock "mission $missions: no briefing after LAUNCH"; return; fi
  sleep 20; key Space
  t0=$SECONDS
  until [[ "$(state)" == *phase=tactical*ready=1* ]] || (( SECONDS - t0 > 300 )); do sleep 5; key Space; done
  lw "autoplay on" >/dev/null
  t0=$SECONDS; since=$SECONDS
  while (( SECONDS - t0 < 3600 )); do
    sleep 20
    alive || return
    st=$(state)
    [[ "$st" == *ended=1* || "$st" == *phase=strategy* ]] && break
    # (Again each time: a map loaded again, a restart, leaves a new world without the bot's actor on.)
    [[ "$(lw 'autoplay stats')" == "autoplay off"* ]] && lw "autoplay on" >/dev/null
    # (Sixty of the bot's turns without an end: a stalemate (an objective it does not see, aliens out of reach) reported,
    # photographed, and the mission ended by the test aid so the campaign goes on.)
    # (Or the rounds running on past 150 with the bot not counting them: no one of XCOM's left to act, the fifth run's
    # council rescue cycling 1,100 rounds after the squad evacuated.)
    if { [[ "$(lw 'autoplay stats')" =~ turns\ ([0-9]+) ]] && (( BASH_REMATCH[1] > 60 )); } || (( $(field round "$st" | grep -E "^[0-9]+$" || echo 0) > 150 )); then
      stalemates=$((stalemates+1))
      log "STALEMATE mission $missions ($label): 60 turns; $(lw 'autoplay stats' | cut -c1-200)"
      shot "stalemate-$stalemates"
      lw "autoplay off" >/dev/null; lw "win" >/dev/null
      sleep 10
      break
    fi
    # (No new round for ten minutes: stuck.)
    if [[ "$(field round "$st")" != "$lastround" ]]; then lastround=$(field round "$st"); since=$SECONDS; fi
    if (( SECONDS - since > 600 )); then softlock "mission $missions: no new round for 10 minutes"; since=$SECONDS; fi
  done
  # (Still in the mission at the hour: a stalemate too, ended so the campaign goes on; left running, the twelfth run's terror
  # mission had the runner settle "inside a mission" 243 times for its last two hours.)
  st=$(state)
  if [[ "$st" == *phase=tactical* && "$st" != *ended=1* ]] && ! [[ "$(field screen "$st")" == UIMissionSummary ]]; then
    stalemates=$((stalemates+1))
    log "STALEMATE mission $missions ($label): an hour; $(lw 'autoplay stats' | cut -c1-200)"
    shot "stalemate-$stalemates"
    lw "autoplay off" >/dev/null; lw "win" >/dev/null
    sleep 10
  fi
  log "mission $missions: $(lw 'autoplay stats' | cut -c1-300)"
  lw "autoplay off" >/dev/null
  shot "mission-$missions-end"
  # The return: XCOM 2's summary, the flight home, EW's debrief, the loot, the base.
  t0=$SECONDS
  while (( SECONDS - t0 < 600 )); do
    st=$(state)
    case "$(field screen "$st")" in
      UIMissionSummary) click CONTINUE >/dev/null; sleep 5 ;;
      UILWDropShipBriefingEnd) sleep 10; key Space; sleep 5 ;;
      UILWEWDebrief) shot "mission-$missions-debrief"; click CONTINUE >/dev/null; sleep 4 ;;
      UILWEWHub|UILWGeoscape|UILWEWMissionControl) break ;;
      # (Back at the base with an alert or dialog over it (research done, a council request): home; settle takes it.)
      UILWEWAlert|UIDialogueBox|UILWEWCouncilRequest|UILWEWWorldReport|UILWEWEndOfMonth) [[ "$st" == *phase=strategy* ]] && break; sleep 5 ;;
      *) sleep 5 ;;
    esac
  done
  if [[ "$(field screen "$(state)")" =~ ^(UILWEWHub|UILWGeoscape|UILWEWMissionControl|UILWEWAlert|UIDialogueBox|UILWEWCouncilRequest|UILWEWWorldReport|UILWEWEndOfMonth)$ ]]; then
    log "mission $missions: back at the base"
  else
    softlock "mission $missions: the return did not reach the base"
  fi
  settle
}

fresh
while (( reports < months && SECONDS - start < limit )); do
  alive || continue
  settle
  d=$(lw decisions | grep '^decision' | head -1)
  if [[ -z "$d" ]]; then
    r=$(lw "auto 24 -1 1 sats" | tail -2 | head -1)
    [[ "$r" == *"stopped for decision"* ]] || days=$((days+1))
    continue
  fi
  n=$(sed -n 's/^decision \([0-9]*\) kind \([0-9]*\).*/\1/p' <<< "$d"); kind=$(sed -n 's/^decision [0-9]* kind \([0-9]*\).*/\1/p' <<< "$d")
  label=${d#*| }
  case "$kind" in
    1) interception "$n" ;;
    2|3|4|5|6|7|9|11) mission "$n" "$label" ;;
    *) log "decision: $label (kind $kind): resolved"; lw "resolve $n won" >/dev/null; settle ;;
  esac
done

# The game's log: errors and warnings that are not the known noise, the bot's refused actions.
tools/test/on.sh 'Copy-Item "$env:USERPROFILE\Documents\My Games\XCOM2 War of the Chosen\XComGame\Logs\Launch.log" C:\Users\aekms\lwx2-campaign.log -Force' >/dev/null 2>&1
scp -q wingpu:lwx2-campaign.log "$out/Launch.log" 2>/dev/null
{
  echo "# Campaign run $(basename "$out")"
  echo
  echo "$reports council reports of $months, $missions missions, $intercepts interceptions, $stalemates stalemates, $stuck soft locks, $crashes crashes or hangs, in $(( (SECONDS - start) / 60 )) minutes."
  echo
  echo "## Stalemates, soft locks, problems, hangs and crashes"; grep -E "STALEMATE|SOFT LOCK|PROBLEM|HANG|CRASH" "$out/run.log" || echo "none"
  echo; echo "## The bot's refused actions"; grep -h "autoplay: .*FAILED" "$out"/Launch.log 2>/dev/null | sed 's/^\[[0-9.]*\] LongWarX2: LongWarX2: //' | sort | uniq -c | sort -rn | head -30 || true
  echo; echo "## XCOM 2's alerts closed, War of the Chosen traits cured"; grep -hE "XCOM 2's alert closed|traits taken off|popup queued" "$out"/Launch.log 2>/dev/null | sed -E 's/^\[[0-9.]+\] LongWarX2: LongWarX2: //' | sort | uniq -c | sort -rn | head -20 || true
  echo; echo "## Errors and script warnings (the known noise left out)"
  grep -hE "Error:|ScriptWarning|Accessed None|Assertion" "$out"/Launch.log 2>/dev/null | grep -vE "NetIndex|Redscreen|Corrupt texture|LoadAnIniFile|Missing bulk" | sed -E 's/^\[[0-9.]+\] //' | sort | uniq -c | sort -rn | head -40 || true
  echo; echo "## Abilities offered and never used by the bot (how many missions left each untried)"; grep -h "autoplay: offered, never used:" "$out"/Launch.log 2>/dev/null | tr -d '\r' | sed 's/.*never used://' | tr ' ' '\n' | grep -v '^$' | sort | uniq -c | sort -rn | head -40 || true
  echo; echo "## Abilities the bot used"; grep -h "autoplay: " "$out"/Launch.log 2>/dev/null | grep -v FAILED | sed -nE 's/.*autoplay: [^:]*: ([A-Za-z_0-9]+) .*/\1/p' | sort | uniq -c | sort -rn | head -60 || true
} > "$out/report.md"
log "done: $out/report.md"
