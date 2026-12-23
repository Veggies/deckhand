#!/usr/bin/env bash
# The Help screen.
. /opt/deckhand/lib.sh
sc_colors 1
stty -echo 2>/dev/null
key=$(menu_label)
width=$((${#key} + 8)); [ $width -lt 15 ] && width=15
row() { printf '%s%-*s%s%s\n' "$CYAN" $width "$1" "$OFF" "$2"; }
draw() {
  local rows
  read -r rows _ < <(stty size)
  # Blank lines go first when the terminal is short.
  gap() { [ "$rows" -ge 23 ] && echo; return 0; }
  printf '\e[?25l\e[H\e[2J'
  printf '%s\n' "${BOLD}Commands$OFF"
  row hints 'Shows the next hint'
  row guide 'Shows the steps'
  row solution 'Shows the answer'
  row validate 'Tests your fix'
  row restart 'Resets the mission'
  row skip 'Moves to the next mission without XP'
  row quit 'Leaves the mission'
  gap
  printf '%s\n' "${BOLD}Keys$OFF"
  row "$key then H" 'Help'
  row "$key then M" 'Hides or shows the goals at the top'
  row "$key then B" 'Shows the whole briefing'
  row "$key then P" 'Shows or hides the map'
  row "$key then Q" 'Leaves the mission'
  row 'Shift+Page Up' 'Scrolls up in the shell. Type to go back.'
  row "$key twice" "Sends $key to the program in the shell"
  gap
  echo "Hints don't cost XP."
  gap
  printf 'Press Esc to go back.'
}
draw
old=$(stty size)
while :; do
  IFS= read -rsn1 -t 1 && exit 0
  [ $? -gt 128 ] || exit 0
  now=$(stty size)
  [ "$now" = "$old" ] || { old=$now; draw; }
done
