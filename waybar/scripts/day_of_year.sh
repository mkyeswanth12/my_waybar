#!/bin/bash
set -e

# Seconds since local midnight (with fractional part)
now=$(date +%s.%N)
midnight=$(date -d '00:00' +%s)
seconds_since_midnight=$(awk -v now="$now" -v mid="$midnight" 'BEGIN{
  split(now, a, ".")
  sec = a[1] - mid
  frac = ("0." a[2])
  if (sec < 0) sec += 86400
  printf "%.6f", sec + frac
}')

# Percent of the day elapsed (3 decimals)
percent=$(awk -v sec="$seconds_since_midnight" 'BEGIN{
  printf "%.3f", (sec/86400)*100
}')

# Day of year (001–366)
day_of_year=$(date +%j)

# Print clean output
printf "󱑂  %s - %s%%\n" "$day_of_year" "$percent"
