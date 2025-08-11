#!/bin/bash
set -e
# date components
month=$(date +%-m)
day=$(date +%d)   # zero-padded if you want consistent spacing
weekday_num=$(date +%w)    # 0=Sunday..6=Saturday
day_of_year=$(date +%j)
year=$(date +%Y)

printf '   %s %s %s %s %s\n' "$weekday_num" "$month" "$day" "$day_of_year" "$year"
