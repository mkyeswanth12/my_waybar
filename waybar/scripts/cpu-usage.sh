#!/usr/bin/env bash
# ~/.config/waybar/scripts/cpu-usage-temp.sh

s=' '

# ===============================
# Get CPU model (cleaned)
# ===============================
model=$(awk -F ': ' '/model name/{print $2}' /proc/cpuinfo | head -n 1 | \
    sed 's/@.*//; s/ *\((R)\|(TM)\)//g; s/^[ \t]*//; s/[ \t]*$//')

# ===============================
# CPU usage %
# ===============================
load=$(vmstat 1 2 | tail -1 | awk '{print 100 - $15}')

# ===============================
# CPU frequency
# ===============================
get_cpu_frequency() {
    freqlist=$(awk '/cpu MHz/ {print $4}' /proc/cpuinfo)
    maxfreq=$(sed 's/...$//' /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq 2>/dev/null)
    if [ -z "$freqlist" ] || [ -z "$maxfreq" ]; then
        echo "--"
        return
    fi
    average_freq=$(echo "$freqlist" | tr ' ' '\n' | \
        awk "{sum+=\$1} END {printf \"%.0f/%s MHz\", sum/NR, $maxfreq}")
    echo "$average_freq"
}

cpu_frequency=$(get_cpu_frequency)

# ===============================
# CPU temperature
# ===============================
get_cpu_temperature() {
    temp=$(sensors | awk '/Package id 0/ {print $4}' | awk -F '[+.]' '{print $2}')
    if [[ -z "$temp" ]]; then
        temp=$(sensors | awk '/Tctl/ {print $2}' | tr -d '+°C')
    fi
    if [[ -z "$temp" ]]; then
        temp="--"
        temp_f="--"
    else
        temp=${temp%.*}
        temp_f=$(awk "BEGIN {printf \"%.1f\", ($temp * 9 / 5) + 32}")
    fi
    echo "${temp:---} ${temp_f:---}"
}

get_temperature_icon() {
    temp_value=$1
    if [ "$temp_value" = "--" ]; then
        icon="󱔱"
    elif [ "$temp_value" -ge 80 ]; then
        icon="󰸁"
    elif [ "$temp_value" -ge 70 ]; then
        icon="󱃂"
    elif [ "$temp_value" -ge 60 ]; then
        icon="󰔏"
    else
        icon="󱃃"
    fi
    echo "$icon"
}

read -r temp temp_f <<< "$(get_cpu_temperature)"
thermo_icon=$(get_temperature_icon "$temp")

# ===============================
# Choose icons for usage
# ===============================
if [ "$load" -ge 80 ]; then
    usage_icon="󰀩"
elif [ "$load" -ge 50 ]; then
    usage_icon=""
else
    usage_icon=""
fi

# ===============================
# Build text output (two icons)
# ===============================
if [ "$load" -ge 80 ]; then
    text_output="<span color='#f38ba8'>${usage_icon} ${s} ${load}% ${thermo_icon} ${temp}°C</span>"
elif [ "$temp" != "--" ] && [ "$temp" -ge 80 ]; then
    text_output="<span color='#f38ba8'>${usage_icon} ${s} ${load}%  ${thermo_icon} ${temp}°C</span>"
else
    text_output="${usage_icon} ${s} ${load}%  ${thermo_icon} ${temp}°C"
fi

# ===============================
# Tooltip
# ===============================
tooltip=":: ${model}\n"
tooltip+="Usage: ${load}%\n"
tooltip+="Clock: ${cpu_frequency}\n"
tooltip+="Temp: ${temp}°C (${temp_f}°F)"

# ===============================
# Output JSON for Waybar
# ===============================
echo "{\"text\": \"$text_output\", \"tooltip\": \"$tooltip\"}"
