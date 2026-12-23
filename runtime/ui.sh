#!/usr/bin/env bash
# Changes the tmux screen. Always runs as root. The keys in tmux call it.
. /opt/deckhand/lib.sh

# Reads what the bar shows: LABEL, MET, ALL, MISSION and MENU, the menu key.
facts() {
  IFS=$'\x1f' read -r LABEL ALL < <(mission '"\(.track) \(.number) of \(if .track == "podman" or .track == "combo" then 10 else 20 end)\u001f\(.goals // [] | length)"')
  LABEL=${LABEL^} MET=0 MISSION=Hide MENU=$(menu_label)
  [ -r "$SC_STATE/goals" ] && IFS=/ read -r MET ALL <"$SC_STATE/goals"
  [ -e "$SC_STATE/hide-mission" ] && MISSION=Show
}

# bar VIEW WIDTH MAP: lays out the bar (VIEW bar) or the menu (VIEW menu) for a
# window that is WIDTH wide. MAP is 1 while the map is open.
# Fills LEFT, and for each label NAME, KEY, TEXT and START, its first column.
bar() {
  local view=$1 width=$2 map=$3 step gap used i n
  # Each step is narrower than the one before it. The first one that fits is used.
  for step in 1 2 3 4 5 6; do
    gap=2 LEFT='' NAME=() KEY=() TEXT=()
    [ $step = 1 ] && gap=3
    if [ "$view" = menu ]; then
      NAME=(help mission briefing map quit close) KEY=('H ' 'M ' 'B ' 'P ' 'Q ' 'Esc ')
      TEXT=(Help "$MISSION mission" Briefing "$([ "$map" = 1 ] && echo Hide map || echo Map)" Quit Close)
      [ $step -ge 3 ] && TEXT[1]=Mission TEXT[3]=Map
      [ $step -ge 4 ] && unset 'NAME[5]'
      [ $step -ge 5 ] && gap=1
      [ $step -ge 6 ] && TEXT=()
    else
      NAME=(close menu) KEY=('Esc ' "$MENU ") TEXT=('Hide map' Menu)
      { [ "$map" = 0 ] || [ $step -ge 6 ]; } && unset 'NAME[0]'
      LEFT="$LABEL  $MET of $ALL goals met"
      [ $step = 1 ] && LEFT="$LABEL    $MET of $ALL goals met"
      [ $step -ge 3 ] && LEFT="$LABEL  $MET/$ALL goals"
      [ $step -ge 4 ] && LEFT=$LABEL
      [ $step -ge 5 ] && LEFT=''
    fi
    used=0
    for i in "${!NAME[@]}"; do
      [ $used -gt 0 ] && used=$((used + gap))
      used=$((used + ${#KEY[i]} + ${#TEXT[i]}))
    done
    n=$((used + 2)); [ -n "$LEFT" ] && n=$((n + ${#LEFT} + 2))
    [ $n -le "$width" ] && break
  done
  START=(); n=$((width - used - 1)); [ "$view" = menu ] && n=1
  [ $n -lt 0 ] && n=0
  for i in "${!NAME[@]}"; do START[i]=$n; n=$((n + ${#KEY[i]} + ${#TEXT[i]} + gap)); done
}

# Writes the bar and the menu, with and without the map, as tmux formats.
bars() {
  local width view map name out at i
  facts
  width=$(tm display -p -t "$(tm show -gv @shell_pane)" '#{window_width}')
  for view in bar menu; do
    for map in 0 1; do
      bar $view "$width" $map
      out=" $LEFT"; at=${#out}
      for i in "${!NAME[@]}"; do
        printf -v out '%s%*s#[bold]%s#[nobold]%s' "$out" $((START[i] - at)) '' "${KEY[i]}" "${TEXT[i]}"
        at=$((START[i] + ${#KEY[i]} + ${#TEXT[i]}))
      done
      name=shell; [ $map = 1 ] && name=map
      tm set -g "@${view}_$name" "$out"
    done
  done
}

# act NAME CLIENT
act() {
  case $1 in
    help|map|briefing) window "$1" ;;
    mission) toggle_mission ;;
    quit)
      # tmux 3.8 leaves the bar visible after the question, so spaces cover it.
      local width ask
      width=$(tm display -p -t "$(tm show -gv @shell_pane)" '#{window_width}')
      printf -v ask '%-*s' $((width - 1)) "Quit this mission? You'll lose everything you changed. (y/n)"
      tm confirm-before -b -t "$2" -p "$ask" \
        "run-shell 'bash $SC_HOME/core.sh quit'"
      ;;
  esac
}

# The menu key shows the menu and sends the next key to the key table deckhand.
configure() {
  local key letter name wait
  key=$(menu_key)
  wait='set -g @menu 1 ; switch-client -T deckhand'
  if ! tm bind -T root "$key" "$wait" 2>/dev/null; then
    rm -f "$SC_STATE/keys.json"; key=C-y
    tm bind -T root C-y "$wait"
  fi
  tm bind -T copy-mode "$key" "send-keys -X cancel ; $wait"
  tm bind -T deckhand Any 'switch-client -T root'
  tm bind -T deckhand Escape 'switch-client -T root'
  tm bind -T deckhand "$key" "send-keys $key"
  for name in help mission briefing map quit; do
    case $name in help) letter=h ;; mission) letter=m ;; briefing) letter=b ;; map) letter=p ;; quit) letter=q ;; esac
    for letter in $letter ${letter^}; do
      tm bind -T deckhand $letter "run-shell 'bash $SC_HOME/ui.sh act $name #{client_name} >/dev/null 2>&1'"
    done
  done
  bars
  tm set-hook -g window-resized "run-shell 'bash $SC_HOME/ui.sh resized >/dev/null 2>&1'"
}

# Gives the mission text the rows it needs. The shell always keeps half of the
# window, and at least 10 rows.
layout() {
  local shell width height max want pane first=''
  shell=$(tm show -gv @shell_pane)
  read -r width height < <(tm display -p -t "$shell" '#{window_width} #{window_height}')
  max=$(( height / 2 )); [ $max -lt 10 ] && max=10
  max=$(( height - 1 - max ))
  want=0
  if [ ! -e "$SC_STATE/hide-mission" ] && [ $max -ge 3 ]; then
    sc_colors 0
    mission_lines "$width" goals
    want=${#LINES_OUT[@]}; [ "$want" -gt $max ] && want=$max
  fi
  for pane in $(tm list-panes -t "$shell" -F '#{pane_id}'); do
    [ "$pane" = "$shell" ] && continue
    if [ $want = 0 ] || [ -n "$first" ]; then tm kill-pane -t "$pane"; else first=$pane; fi
  done
  [ $want = 0 ] && return
  if [ -n "$first" ]; then
    tm resize-pane -t "$first" -y "$want"
    tm send-keys -t "$first" r
  else
    first=$(tm split-window -d -b -v -l "$want" -t "$shell" -P -F '#{pane_id}' "exec bash $SC_HOME/mission.sh goals")
  fi
  tm set -g @mission_pane "$first"
}

# window NAME SCRIPT: shows a full window, or closes it when it is open.
window() {
  local current
  current=$(tm display -p -t deckhand: '#{window_name}')
  close_windows
  [ "$current" = "$1" ] || tm new-window -t deckhand: -n "$1" "exec bash $SC_HOME/$1.sh"
}

close_windows() {
  tm select-window -t deckhand:shell
  tm kill-window -t deckhand:map 2>/dev/null
  tm kill-window -t deckhand:help 2>/dev/null
  tm kill-window -t deckhand:briefing 2>/dev/null
  return 0
}

toggle_mission() {
  if [ -e "$SC_STATE/hide-mission" ]; then rm -f "$SC_STATE/hide-mission"; else : >"$SC_STATE/hide-mission"; fi
  bars
  layout
  close_windows
}

case $1 in
  configure|layout) "$1" ;;
  goals) bars ;;
  resized) layout; bars ;;
  act) "$@" ;;
  scroll)
    if [ "$(tm display -p -t deckhand: '#{window_name}')" = briefing ]; then tm send-keys -t deckhand:briefing "$2"; exit 0; fi
    [ -e "$SC_STATE/hide-mission" ] || tm send-keys -t "$(tm show -gv @mission_pane)" "$2" ;;
esac
# tmux shows a message in the shell when a key returns an error.
exit 0
