#!/usr/bin/env bash
# The root side of every command: core.sh VERB COLOR COLS
. /opt/deckhand/lib.sh
verb=$1 cols=${3:-80}
sc_colors "${2:-0}"
clear=''; [ "${2:-0}" = 1 ] && clear=$'\r\e[K'
export TERM=${TERM:-xterm-256color}
mkdir -p "$SC_STATE"

put() { printf '%s\n' "$2" >"$SC_STATE/$1.new" && mv "$SC_STATE/$1.new" "$SC_STATE/$1"; }
# para FIRST NEXT TEXT: wraps prose and keeps the line breaks of the mission file.
# A paragraph with an indented line in it is code, which is printed exactly.
para() {
  local first=$1 next=$2 line block=() code=0
  local -a lines
  mapfile -t lines <<<"$3"
  lines+=('')
  for line in "${lines[@]}"; do
    if [ -n "$line" ]; then
      block+=("$line"); [[ $line == [[:space:]]* ]] && code=1
      continue
    fi
    for line in "${block[@]}"; do
      if [ $code = 1 ]; then printf '%s%s\n' "$first" "$line"; first=$next
      else wrap "$cols" "$first" "$next" "$line"; printf '%s\n' "${WRAPPED[@]}"; first=$next; fi
    done
    block=() code=0
    printf '\n'
  done | sed '$d'
}
refresh_bar() { bash "$SC_HOME/ui.sh" goals 2>/dev/null; return 0; }
finish() { put result "$1"; tm kill-server 2>/dev/null; exit 0; }

case $verb in
  hints)
    # Each call unlocks one hint and shows it. After the last one, all of them are shown.
    total=$(mission '.hints // [] | length')
    seen=$(cat "$SC_STATE/hints" 2>/dev/null); seen=${seen:-0}
    color=('' "$CYAN" "$YELLOW" "$GREEN")
    hint() {
      para "$BOLD${color[$1]:-}Hint $1:$OFF " '' "$(mission ".hints[$(($1 - 1))] | gsub(\"\r\"; \"\")")"
    }
    if [ "$seen" -ge "$total" ]; then
      for ((i = 1; i <= total; i++)); do hint $i; echo; done
      echo "That's every hint. Type guide to see the steps."
      exit 0
    fi
    seen=$((seen + 1)); put hints $seen
    hint $seen
    echo
    for ((i = 1; i <= total; i++)); do
      [ $i -lt $seen ] && echo "Hint $i: unlocked"
      [ $i -gt $seen ] && echo "Hint $i: locked"
    done
    if [ $seen -lt "$total" ]; then echo 'Type hints again to unlock the next hint.'
    else echo 'Type hints again to see all of them.'; fi
    exit 0
    ;;
  guide)
    total=$(mission '.guide // [] | length')
    for ((i = 0; i < total; i++)); do n="$((i + 1)). "; para "$n" "${n//?/ }" "$(mission ".guide[$i] | gsub(\"\r\"; \"\")")"; done
    ;;
  solution)
    # Not wrapped and not coloured, so that the commands can be copied.
    mission '.solution // [] | .[] | gsub("\r"; "") | sub("\n+$"; "")'
    ;;
  validate)
    mapfile -t results < <(cd / && timeout 20 bash /mission/validate.sh </dev/null 2>"$SC_STATE/validate.log" | tr -d '\r')
    mapfile -t goals < <(mission '.goals // [] | .[] | gsub("[\r\n]+"; " ")')
    met=0
    printf '%s' "$clear"
    for i in "${!goals[@]}"; do
      if [ "${results[i]:-fail}" = pass ]; then
        met=$((met + 1)); para "${GREEN}pass$OFF  " '      ' "${goals[i]}"
      else
        para "${RED}fail$OFF  " '      ' "${goals[i]}"
      fi
    done
    put goals "$met/${#goals[@]}"
    refresh_bar
    if [ "$met" -eq "${#goals[@]}" ] && [ "$met" -gt 0 ]; then
      printf '\n%s\n' "${GREEN}You met every goal.$OFF"
      exit 0
    fi
    seen=$(cat "$SC_STATE/hints" 2>/dev/null)
    [ "${seen:-0}" -lt "$(mission '.hints // [] | length')" ] && printf '\n%s\n' 'Type hints to unlock the next hint.'
    exit 1
    ;;
  restart)
    rm -f "$SC_STATE/goals" "$SC_STATE/hints"
    if (cd / && timeout 300 bash /mission/setup.sh </dev/null >"$SC_STATE/setup.log" 2>&1); then
      refresh_bar
      printf '%s%s\n' "$clear" 'The mission is back at the start.'
    else
      refresh_bar
      printf '%s%s\n' "$clear" "${RED}The mission isn't ready because setup.sh failed.$OFF Here's the end of its output:"
      tail -n 10 "$SC_STATE/setup.log"
      exit 1
    fi
    ;;
  passed)
    IFS=/ read -r met all <"$SC_STATE/goals" || exit 1
    [ "$met" = "$all" ] && [ "$met" -gt 0 ] || exit 1
    finish passed
    ;;
  skip|quit) finish "$verb" ;;
  *) echo "core.sh: unknown command $verb" >&2; exit 2 ;;
esac
