# Shared by every script in /opt/deckhand. Source it, do not run it.

SC_HOME=/opt/deckhand
SC_STATE=/run/deckhand
SC_BUS=$SC_STATE/bus
SC_SOCK=$SC_STATE/tmux.sock
SC_JSON=/mission/mission.json

case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
  *[Uu][Tt][Ff]*) ;;
  *) unset LC_ALL LC_CTYPE; export LANG=C.UTF-8 ;;
esac

shopt -s extglob

tm() { tmux -u -S "$SC_SOCK" "$@"; }

# Turns the colours on or off. Only the 16 ANSI colours are used.
sc_colors() {
  if [ "$1" = 1 ]; then
    BOLD=$'\e[1m' RED=$'\e[31m' GREEN=$'\e[32m' YELLOW=$'\e[33m' CYAN=$'\e[36m' OFF=$'\e[0m'
  else
    BOLD='' RED='' GREEN='' YELLOW='' CYAN='' OFF=''
  fi
}

mission() { jq -r "$1" "$SC_JSON"; }

# wrap WIDTH FIRST_INDENT NEXT_INDENT TEXT
# Fills the array WRAPPED. Text between backticks is shown in cyan.
wrap() {
  local width=$1 first=$2 next=$3 text=$4
  local ticks=${text//[^\`]/} code=0 marks=0 line used=0 word plain out room rest
  WRAPPED=()
  [ $(( ${#ticks} % 2 )) -eq 0 ] && marks=1
  line=$first
  # Colour codes in the indent take no space on the screen.
  first=${first//$'\e'\[+([0-9;])m/}; used=${#first}
  local start=$used
  local -a words
  read -r -d '' -a words <<<"$text"
  for word in "${words[@]}"; do
    while :; do
      plain=$word
      [ $marks = 1 ] && plain=${word//\`/}
      rest=''
      room=$(( width - ${#next} )); [ $room -lt 1 ] && room=1
      if [ ${#plain} -gt $room ]; then
        # A word longer than the line is cut into pieces.
        rest=${word:room}; word=${word:0:room}
        plain=$word
        [ $marks = 1 ] && plain=${word//\`/}
      fi
      if [ $used -gt $start ]; then
        if [ $(( used + 1 + ${#plain} )) -gt $width ]; then
          [ $code = 1 ] && line+=$OFF
          WRAPPED+=("$line")
          line=$next; used=${#next}; start=$used
          [ $code = 1 ] && line+=$CYAN
        else
          line+=' '; used=$(( used + 1 ))
        fi
      fi
      out=$word
      if [ $marks = 1 ]; then
        out=''
        while [[ $word == *\`* ]]; do
          out+=${word%%\`*}; word=${word#*\`}
          if [ $code = 0 ]; then code=1; out+=$CYAN; else code=0; out+=$OFF; fi
        done
        out+=$word
      fi
      line+=$out; used=$(( used + ${#plain} ))
      [ -z "$rest" ] && break
      word=$rest
    done
  done
  WRAPPED+=("$line")
}

# mission_lines WIDTH goals|full
# Fills the array LINES_OUT with the name and the goals, or with the whole briefing.
mission_lines() {
  local width=$1 para='' line goal
  LINES_OUT=()
  flush() {
    [ -n "$para" ] || return 0
    case $para in
      '- '*) wrap "$width" '- ' '  ' "${para#- }" ;;
      *) wrap "$width" '' '' "$para" ;;
    esac
    LINES_OUT+=("${WRAPPED[@]}"); para=''
  }
  if [ "$2" = full ]; then
    wrap "$width" '' '' "$(mission '.name')"
    for line in "${WRAPPED[@]}"; do LINES_OUT+=("$BOLD$line$OFF"); done
    LINES_OUT+=('')
    while IFS= read -r line; do
      case $line in
        '') flush; LINES_OUT+=('') ;;
        '- '*) flush; para=$line ;;
        *) para+="${para:+ }$line" ;;
      esac
    done < <(mission '.briefing // "" | gsub("\r"; "") | sub("\\s+$"; "")')
    flush
    LINES_OUT+=('' "${BOLD}Goals$OFF")
  else
    wrap "$width" '' '' "$(mission '.name')  Goals:"
    for line in "${WRAPPED[@]}"; do LINES_OUT+=("$BOLD$line$OFF"); done
  fi
  while IFS= read -r goal; do
    wrap "$width" '- ' '  ' "$goal"; LINES_OUT+=("${WRAPPED[@]}")
  done < <(mission '.goals // [] | .[] | gsub("[\r\n]+"; " ")')
}

# menu_key: the key that opens the menu, in tmux notation. Uses C-y when keys.json
# has no usable key. Enter, Tab and Escape are not usable: C-m, C-j, C-i and C-[.
menu_key() {
  local key=''
  [ -r "$SC_STATE/keys.json" ] &&
    key=$(jq -r '.menu // "" | strings' "$SC_STATE/keys.json" 2>/dev/null)
  [[ $key =~ ^C-[A-Z]$ ]] && key=${key,,} && key=C${key:1}
  case $key in C-m|C-j|C-i|C-\[) key='' ;; esac
  [[ $key =~ ^([CMS]-)+([A-Za-z0-9]|[A-Z][A-Za-z0-9]+)$ || $key =~ ^F[0-9]+$ ]] || key=C-y
  printf '%s' "$key"
}

# menu_label: the same key as the player reads it, such as Ctrl+Y.
menu_label() {
  local key
  key=$(menu_key)
  key=${key//C-/Ctrl+}; key=${key//M-/Alt+}; key=${key//S-/Shift+}
  [[ $key =~ ^(.*\+)([a-z])$ ]] && key=${BASH_REMATCH[1]}${BASH_REMATCH[2]^}
  printf '%s' "$key"
}
