#!/bin/bash

month=$(date +%-m)
day=$(date +%d)               # zero-padded if you want consistent spacing
weekday_num=$(date +%w)       # 0=Sunday..6=Saturday
day_of_year=$(date +%j)
year=$(date +%Y)

# Create the main text display
main_text="📅   $weekday_num $day $month $year"

# Get current date for tooltip
current_date=$(date +'%A, %d %B, %Y')

# Get full month calendar, remove header line, escape for JSON
calendar=$(cal | sed '1d' | sed 's/"/\\"/g' | sed ':a;N;$!ba;s/\n/\\n/g')

# Output as single-line JSON
echo "{\"text\":\"$main_text\",\"tooltip\":\"$current_date\\n\\n$calendar\"}"