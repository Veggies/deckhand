#!/usr/bin/env bash
# The map screen. Runs /mission/map.sh every second and draws the result.
. /opt/deckhand/lib.sh
sc_colors 1
stty -echo 2>/dev/null
printf '\e[?25l\e[?7l'

GOOD='32' BAD='31' UNUSED='39'
style() { case $1 in 1) REPLY=$GOOD ;; 0) REPLY=$BAD ;; *) REPLY=$UNUSED ;; esac; }

# parse DATA: ids, states and results go into arrays indexed by node number.
parse() {
  local kind a b c d
  N=0 E=0 ID=() STATE=() OK=() FROM=() TO=() EOK=() LABEL=()
  unset NUM; declare -gA NUM=()
  while IFS=$'\x1f' read -r kind a b c d; do
    if [ "$kind" = n ]; then
      [ -n "${NUM[x$a]:-}" ] && continue
      NUM[x$a]=$N; ID[N]=$a; OK[N]=$b; STATE[N]=$c; N=$((N + 1))
    elif [ "$kind" = e ] && [ -n "${NUM[x$a]:-}" ] && [ -n "${NUM[x$b]:-}" ]; then
      FROM[E]=${NUM[x$a]}; TO[E]=${NUM[x$b]}; EOK[E]=$c; LABEL[E]=$d; E=$((E + 1))
    fi
  done <<<"$1"
}

# Gives every node a column. An edge that would close a loop is drawn backwards.
walk() {
  local node=$1 e
  VISIT[node]=1
  for ((e = 0; e < E; e++)); do
    [ "${FROM[e]}" = "$node" ] || continue
    case ${VISIT[TO[e]]:-0} in 0) walk "${TO[e]}" ;; 1) BACK[e]=1 ;; esac
  done
  VISIT[node]=2
}

columns() {
  local e i a b moved=1
  VISIT=() BACK=() COL=() L=() R=()
  for ((i = 0; i < N; i++)); do COL[i]=0; [ -z "${VISIT[i]:-}" ] && walk "$i"; done
  for ((e = 0; e < E; e++)); do
    if [ -n "${BACK[e]:-}" ]; then L[e]=${TO[e]}; R[e]=${FROM[e]}; else L[e]=${FROM[e]}; R[e]=${TO[e]}; fi
  done
  while [ $moved = 1 ]; do
    moved=0
    for ((e = 0; e < E; e++)); do
      a=${L[e]} b=${R[e]}
      [ "$a" = "$b" ] && continue
      if [ "${COL[b]}" -le "${COL[a]}" ]; then COL[b]=$((COL[a] + 1)); moved=1; fi
    done
  done
  # An edge that passes a column gets a place there, so it does not cross a box.
  T=$N SEG=() NCOL=0
  for ((i = 0; i < N; i++)); do [ "${COL[i]}" -ge $NCOL ] && NCOL=$((COL[i] + 1)); done
  for ((e = 0; e < E; e++)); do
    a=${L[e]} b=${R[e]}
    [ "$a" = "$b" ] && continue
    while [ $((COL[a] + 1)) -lt "${COL[b]}" ]; do
      COL[T]=$((COL[a] + 1))
      SEG+=("$a $T $e 0"); a=$T; T=$((T + 1))
    done
    SEG+=("$a $b $e 1")
  done
  # Order each column by the average place of the nodes to its left.
  local c s sum count from to rest order
  POS=() SLOTS=()
  for ((c = 0; c < NCOL; c++)); do
    order=''
    for ((i = 0; i < T; i++)); do
      [ "${COL[i]}" = "$c" ] || continue
      sum=0 count=0
      for s in "${SEG[@]}"; do
        read -r from to rest <<<"$s"
        [ "$to" = "$i" ] && { sum=$((sum + POS[from] * 100)); count=$((count + 1)); }
      done
      [ $count -gt 0 ] && sum=$((sum / count))
      order+="$sum $i"$'\n'
    done
    SLOTS[c]=0
    while read -r sum i; do
      [ -n "$i" ] || continue
      POS[i]=${SLOTS[c]}; SLOTS[c]=$((SLOTS[c] + 1))
    done < <(printf '%s' "$order" | sort -n -k1,1 -k2,2)
  done
}

# line_cell X Y BITS STYLE. Bits: 1 up, 2 down, 4 left, 8 right.
line_cell() {
  local k=$(($2 * W + $1))
  MASK[k]=$((${MASK[k]:-0} | $3)); ST[k]=$4
}
put_text() {
  local x=$1 y=$2 text=$3 s=$4 i
  for ((i = 0; i < ${#text}; i++)); do CH[y * W + x + i]=${text:i:1}; ST[y * W + x + i]=$s; done
}

# graph WIDTH HEIGHT STATE_WIDTH: fills FRAME. Fails when the drawing does not fit.
graph() {
  local height=$2 limit=$3 c i s y x w seg from to e last lines=1 tall used=0 most=0
  local -a WIDE=() GUT=() AT=() SRC=() TEXT=()
  W=$1
  for ((i = 0; i < T; i++)); do
    c=${COL[i]}
    [ "${WIDE[c]:-0}" -ge 3 ] || WIDE[c]=3
    [ $i -ge $N ] && continue
    wrap "$limit" '' '' "${STATE[i]//\`/}"
    [ ${#WRAPPED[@]} -gt $lines ] && lines=${#WRAPPED[@]}
    TEXT[i]=$(printf '%s\n' "${WRAPPED[@]}")
    for s in "${ID[i]}" "${WRAPPED[@]}"; do
      [ $((${#s} + 4)) -gt "${WIDE[c]}" ] && WIDE[c]=$((${#s} + 4))
    done
  done
  tall=$((lines + 3))
  # The space between two columns holds one upright line per start, and the labels.
  local -A LANE=()
  for seg in "${SEG[@]}"; do
    read -r from to e last <<<"$seg"
    c=${COL[from]}
    [ -n "${LANE[$from]:-}" ] || { LANE[$from]=${SRC[c]:-0}; SRC[c]=$((${SRC[c]:-0} + 1)); }
  done
  for ((c = 0; c < NCOL - 1; c++)); do GUT[c]=$((${SRC[c]:-0} + 3)); done
  for seg in "${SEG[@]}"; do
    read -r from to e last <<<"$seg"
    c=${COL[from]} i=$((${#LABEL[e]} + ${SRC[c]} + 3))
    [ "$last" = 1 ] && [ -n "${LABEL[e]}" ] && [ $i -gt "${GUT[c]}" ] && GUT[c]=$i
  done
  for ((c = 0; c < NCOL; c++)); do
    used=$((used + WIDE[c] + ${GUT[c]:-0}))
    [ "${SLOTS[c]}" -gt $most ] && most=${SLOTS[c]}
  done
  [ $used -le "$W" ] && [ $((most * (tall + 1) - 1)) -le "$height" ] || return 1

  # Use spare width for the connections, up to 12 cells each.
  local spare=$((W - used)) grew=1
  while [ $grew = 1 ]; do
    grew=0
    for ((c = 0; c < NCOL - 1; c++)); do
      if [ $spare -gt 0 ] && [ "${GUT[c]}" -lt 12 ]; then
        GUT[c]=$((GUT[c] + 1)); spare=$((spare - 1)); grew=1
      fi
    done
  done
  x=0
  for ((c = 0; c < NCOL; c++)); do AT[c]=$x; x=$((x + WIDE[c] + ${GUT[c]:-0})); done

  CH=() ST=() MASK=()
  local -a TOP=()
  for ((i = 0; i < T; i++)); do
    TOP[i]=$(((height - SLOTS[COL[i]] * (tall + 1) + 1) / 2 + POS[i] * (tall + 1)))
  done
  local mid=$(((tall - 1) / 2)) pass y1 y2 x0 x1 up step bits
  # Working connections are drawn last, so a shared piece shows as working.
  for pass in 2 0 1; do
    for seg in "${SEG[@]}"; do
      read -r from to e last <<<"$seg"
      [ "${EOK[e]}" = $pass ] || continue
      style $pass; s=$REPLY; c=${COL[from]}
      x0=$((AT[c] + WIDE[c])) x1=$((AT[c + 1] - 1)); up=$((x0 + 1 + LANE[$from]))
      y1=$((TOP[from] + mid)) y2=$((TOP[to] + mid))
      if [ "$from" -ge $N ]; then
        for ((x = AT[c]; x < x0; x++)); do line_cell $x $y1 12 "$s"; done
      fi
      if [ $y1 = $y2 ]; then
        for ((x = x0; x <= x1; x++)); do line_cell $x $y1 12 "$s"; done
      else
        for ((x = x0; x < up; x++)); do line_cell $x $y1 12 "$s"; done
        for ((x = up + 1; x <= x1; x++)); do line_cell $x $y2 12 "$s"; done
        if [ $y2 -gt $y1 ]; then step=1 bits=2; else step=-1 bits=1; fi
        line_cell $up $y1 $((4 | bits)) "$s"
        for ((y = y1 + step; y != y2; y += step)); do line_cell $up $y 3 "$s"; done
        line_cell $up $y2 $((8 | (3 - bits))) "$s"
      fi
    done
  done
  for seg in "${SEG[@]}"; do
    read -r from to e last <<<"$seg"
    [ "$last" = 1 ] && [ -n "${LABEL[e]}" ] || continue
    c=${COL[from]} y=$((TOP[to] + mid - 1)) x=$((AT[c + 1] - 1 - ${#LABEL[e]}))
    # A second label for the same box goes below the line.
    [ -n "${CH[y * W + x + ${#LABEL[e]} - 1]:-}" ] && y=$((y + 2))
    style "${EOK[e]}"; put_text $x $y "${LABEL[e]}" "$REPLY"
  done

  local line bar pad n
  for ((i = 0; i < N; i++)); do
    c=${COL[i]}; w=${WIDE[c]} x=${AT[c]} y=${TOP[i]}
    style "${OK[i]}"; s=$REPLY
    printf -v pad '%*s' $((w - 2)) ''
    bar=${pad// /─}
    if [ "${OK[i]}" = 1 ]; then
      s="$s;7"
      for ((n = 0; n < tall; n++)); do put_text $x $((y + n)) " $pad " "$s"; done
    else
      put_text $x $y "┌$bar┐" "$s"
      for ((n = 1; n < tall - 1; n++)); do put_text $x $((y + n)) "│$pad│" "$s"; done
      put_text $x $((y + tall - 1)) "└$bar┘" "$s"
    fi
    put_text $((x + (w - ${#ID[i]}) / 2)) $((y + 1)) "${ID[i]}" "$s;1"
    n=2
    while IFS= read -r line; do
      put_text $((x + (w - ${#line}) / 2)) $((y + n)) "$line" "$s"
      n=$((n + 1))
    done <<<"${TEXT[i]}"
  done

  local -a glyph=(' ' '│' '│' '│' '─' '┘' '┐' '┤' '─' '└' '┌' '├' '─' '┴' '┬' '┼')
  local k now cell
  FRAME=()
  for ((y = 0; y < height; y++)); do
    line='' now=''
    for ((x = 0; x < W; x++)); do
      k=$((y * W + x))
      cell=${CH[k]:-}
      s=${ST[k]:-}
      if [ -z "$cell" ]; then
        cell=${glyph[${MASK[k]:-0}]}
        # A connection that does not work is a dashed line.
        if [ "$s" != "$GOOD" ]; then
          case $cell in '─') cell='╌' ;; '│') cell='╎' ;; esac
        fi
      fi
      if [ "$s" != "$now" ]; then line+=$'\e[0'"${s:+;$s}m"; now=$s; fi
      line+=$cell
    done
    FRAME+=("$line$OFF")
  done
}

# The list for terminals that are too small for the drawing.
list() {
  local width=$1 height=$2 i e wide=0 mark
  FRAME=()
  for ((i = 0; i < N; i++)); do [ ${#ID[i]} -gt $wide ] && wide=${#ID[i]}; done
  for ((i = 0; i < N; i++)); do
    style "${OK[i]}"; mark=□; [ "${OK[i]}" = 1 ] && mark=■
    printf -v line '\e[%sm%s %-*s%s  %s' "$REPLY" $mark $wide "${ID[i]}" "$OFF" "${STATE[i]}"
    FRAME+=("$line")
  done
  [ $E -gt 0 ] && FRAME+=('')
  for ((e = 0; e < E; e++)); do
    style "${EOK[e]}"; mark=□; [ "${EOK[e]}" = 1 ] && mark=■
    FRAME+=($'\e['"${REPLY}m$mark ${ID[FROM[e]]} to ${ID[TO[e]]}$OFF${LABEL[e]:+  ${LABEL[e]}}")
  done
  if [ ${#FRAME[@]} -gt "$height" ]; then
    i=$((${#FRAME[@]} - height + 1))
    FRAME=("${FRAME[@]:0:height - 1}" "$i more lines do not fit in this window.")
  fi
}

show() {
  local rows=$1 cols=$2 height i out
  wrap "$cols" '' '' 'Solid: working. Outline: not working or not used.'
  local -a legend=("${WRAPPED[@]}")
  height=$((rows - 4 - ${#legend[@]})); [ $height -lt 1 ] && height=1
  if [ -z "$DATA" ]; then
    FRAME=("$NOTE")
  elif [ $N = 0 ]; then
    FRAME=('There is nothing to show yet.')
  else
    graph "$cols" $height 24 || graph "$cols" $height 12 || graph "$cols" $height 8 || list "$cols" $height
  fi
  # Erase before the text. After a full line the cursor is still on the last
  # character, so erasing there would remove it.
  out=$'\e[H\e[K'"${BOLD}Map$OFF"$'\r\n\e[KUpdates every second.\r\n\e[K\r\n'
  for ((i = 0; i < height; i++)); do out+=$'\e[K'"${FRAME[i]:-}"$'\r\n'; done
  out+=$'\e[K'
  for i in "${legend[@]}"; do out+=$'\r\n\e[K'$i; done
  printf '%s' "$out"
}

DATA='' NOTE='Reading the state of the system...' last='' last_data='' old=''
trap : WINCH
read -r rows cols < <(stty size)
show "$rows" "$cols"
while :; do
  new=$(cd / && timeout 5 bash /mission/map.sh </dev/null 2>/dev/null | jq -r '
    def text: (. // "") | tostring | gsub("[[:cntrl:]]"; " ");
    def ok: if . == true then "1" elif . == false then "0" else "2" end;
    (.nodes[] | ["n", (.id | text), (.ok | ok), (.state | text)] | join("\u001f")),
    ((.edges // [])[] | ["e", (.from | text), (.to | text), (.ok | ok), (.label | text)] | join("\u001f")),
    "end"' 2>/dev/null)
  # Keep the last good drawing when one reading fails.
  if [[ $new == *end ]]; then DATA=$new
  elif [ -z "$DATA" ]; then NOTE='map.sh did not return a map. Deckhand tries again every second.'; fi
  read -r rows cols < <(stty size)
  if [ "$DATA$NOTE" != "$last" ] || [ "$rows $cols" != "$old" ]; then
    if [ "$DATA" != "$last_data" ]; then parse "$DATA"; columns; last_data=$DATA; fi
    show "$rows" "$cols"
    last="$DATA$NOTE" old="$rows $cols"
  fi
  IFS= read -rsn1 -t 1 key
  code=$?
  if [ $code = 0 ]; then
    # Escape and q close the map. Other keys do nothing.
    rest=''; [ "$key" = $'\e' ] && IFS= read -rsn8 -t 0.05 rest
    if [ "$key" = q ] || { [ "$key" = $'\e' ] && [ -z "$rest" ]; }; then exit 0; fi
  elif [ $code -le 128 ]; then exit 0
  fi
done
