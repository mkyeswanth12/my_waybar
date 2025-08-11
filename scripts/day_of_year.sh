#!/bin/bash
set -e
# compute seconds since local midnight (local time) with fractional part
now=$(date +%s.%N)
midnight=$(date -d '00:00' +%s)
seconds_since_midnight=$(awk -v now="$now" -v mid="$midnight" 'BEGIN{
  split(now, a, ".")
  sec = a[1] - mid
  frac = ("0." a[2])
  if (sec < 0) sec += 86400
  printf "%.6f", sec + frac
}')

# percent of the day elapsed (three decimals)
percent=$(awk -v sec="$seconds_since_midnight" 'BEGIN{
  printf "%.3f", (sec/86400)*100
}')

printf '󱑂  %s%% %s\n' "$percent"
