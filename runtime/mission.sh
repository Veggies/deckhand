#!/usr/bin/env bash
# mission.sh goals: the name and the goals at the top of the shell.
# mission.sh full: the whole briefing in its own window.
# ui.sh sends r after a resize. Shift+Up and Shift+Down send k and j.
. /opt/deckhand/lib.sh
mode=${1:-goals}
sc_colors 1
stty -echo 2>/dev/null
printf '\e[?25l\e[?7l'
top=0 old=''

draw() {
  local rows cols count room i out foot=''
  local -a view
  read -r rows cols < <(stty size)
  [ "$rows $cols" = "$old" ] && [ "$1" != now ] && return
  if [ "$rows $cols" != "$old" ]; then mission_lines "$cols" "$mode"; old="$rows $cols"; fi
  count=${#LINES_OUT[@]}
  [ "$count" -gt "$rows" ] && foot='Scroll with Shift+Up and Shift+Down.'
  if [ "$mode" = full ]; then
    foot='Press Esc to go back.'
    [ "$count" -ge "$rows" ] && foot+=' Scroll with the arrow keys.'
  fi
  room=$rows; [ -n "$foot" ] && room=$((rows - 1))
  [ $top -gt $((count - room)) ] && top=$((count - room))
  [ $top -lt 0 ] && top=0
  view=("${LINES_OUT[@]:top:room}")
  [ -n "$foot" ] && view[room]=$'\e[7m'"${foot:0:cols}"$'\e[0m'
  # Erase before the text. After a full line the cursor is still on the last
  # character, so erasing there would remove it.
  out=$'\e[H'
  for ((i = 0; i < rows; i++)); do
    [ $i -gt 0 ] && out+=$'\r\n'
    out+=$'\e[K'"${view[i]:-}"
  done
  printf '%s' "$out"
}

draw now
trap : WINCH
quick=0
while :; do
  # tmux tells this pane its new size a moment after it sends r, so look again
  # a few times after each r.
  wait=1; [ $quick -gt 0 ] && { wait=0.1; quick=$((quick - 1)); }
  if IFS= read -rsn1 -t $wait key; then
    if [ "$mode" = full ] && [ "$key" = $'\e' ]; then
      # Escape alone closes the briefing. Arrow and page keys send more characters.
      IFS= read -rsn2 -t 0.05 key
      case $key in
        '') exit 0 ;;
        '[A'|OA) key=k ;; '[B'|OB) key=j ;;
        '[5') read -rsn1 -t 0.05; top=$((top - ${old% *} + 2)) ;;
        '[6') read -rsn1 -t 0.05; top=$((top + ${old% *} - 2)) ;;
      esac
    fi
    case $key in j) top=$((top + 1)) ;; k) top=$((top - 1)) ;; r) quick=8 ;; esac
    draw now
  elif [ $? -gt 128 ]; then
    draw
  else
    exit 0
  fi
done
