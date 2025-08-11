#!/bin/bash
standard_time=$(date '+%I:%M %p')
weekday=$(date '+%a')
month=$(date '+%-m')
day=$(date '+%-d')
year=$(date '+%Y')
notify-send "Standard Time" "🕒 ${standard_time}\n${weekday} ${month}/${day}/${year}"
