#!/usr/bin/env bash

## Author  : Aditya Shakya (adi1090x) - adapted for MPRIS by ChatGPT
## Github  : @adi1090x
#
## Applets : MPRIS (music)

# Import Current Theme
source "$HOME"/.config/rofi/applets/shared/theme.bash
theme="$type/$style"

# Theme Elements
status="$(playerctl status 2>/dev/null)"
if [[ -z "$status" ]]; then
	prompt='Offline'
	mesg="No active MPRIS player"
else
	artist="$(playerctl metadata artist 2>/dev/null)"
	title="$(playerctl metadata title 2>/dev/null)"
	album="$(playerctl metadata album 2>/dev/null)"
	pos="$(playerctl position 2>/dev/null | awk '{printf "%0.0f", $1}')"
	len="$(playerctl metadata mpris:length 2>/dev/null | awk '{printf "%0.0f", $1/1000000}')"

	if [[ -n "$len" && "$len" -gt 0 ]]; then
		progress="$((pos/60)):$((pos%60)) / $((len/60)):$((len%60))"
	else
		progress="Playing"
	fi

	prompt="${artist:-Unknown Artist}"
	mesg="${title:-Unknown Title} :: $progress"
fi

# Layout based on theme
if [[ ( "$theme" == *'type-1'* ) || ( "$theme" == *'type-3'* ) || ( "$theme" == *'type-5'* ) ]]; then
	list_col='1'
	list_row='6'
elif [[ ( "$theme" == *'type-2'* ) || ( "$theme" == *'type-4'* ) ]]; then
	list_col='6'
	list_row='1'
fi

# Options
layout=$(grep 'USE_ICON' "${theme}" | cut -d'=' -f2)
if [[ "$layout" == 'NO' ]]; then
	if [[ ${status} == "Playing" ]]; then
		option_1=" Pause"
	else
		option_1=" Play"
	fi
	option_2=" Stop"
	option_3=" Previous"
	option_4=" Next"
	option_5=" Loop"
	option_6=" Shuffle"
else
	if [[ ${status} == "Playing" ]]; then
		option_1=""
	else
		option_1=""
	fi
	option_2=""
	option_3=""
	option_4=""
	option_5=""
	option_6=""
fi

# Toggle Actions
active=''
urgent=''
# Loop
loop="$(playerctl loop 2>/dev/null)"
if [[ "$loop" == "Playlist" || "$loop" == "Track" ]]; then
    active="-a 4"
elif [[ "$loop" == "None" ]]; then
    urgent="-u 4"
else
    option_5=" Parsing Error"
fi
# Shuffle
shuffle="$(playerctl shuffle 2>/dev/null)"
if [[ "$shuffle" == "On" ]]; then
    [ -n "$active" ] && active+=",5" || active="-a 5"
elif [[ "$shuffle" == "Off" ]]; then
    [ -n "$urgent" ] && urgent+=",5" || urgent="-u 5"
else
    option_6=" Parsing Error"
fi

# Rofi CMD
rofi_cmd() {
	rofi -theme-str "listview {columns: $list_col; lines: $list_row;}" \
		-theme-str 'textbox-prompt-colon {str: "";}' \
		-dmenu \
		-p "$prompt" \
		-mesg "$mesg" \
		${active} ${urgent} \
		-markup-rows \
		-theme ${theme}
}

# Pass variables to rofi dmenu
run_rofi() {
	echo -e "$option_1\n$option_2\n$option_3\n$option_4\n$option_5\n$option_6" | rofi_cmd
}

# Execute Command
run_cmd() {
	if [[ "$1" == '--opt1' ]]; then
		playerctl play-pause && notify-send -u low -t 1000 " $(playerctl metadata title)"
	elif [[ "$1" == '--opt2' ]]; then
		playerctl stop
	elif [[ "$1" == '--opt3' ]]; then
		playerctl previous && notify-send -u low -t 1000 " $(playerctl metadata title)"
	elif [[ "$1" == '--opt4' ]]; then
		playerctl next && notify-send -u low -t 1000 " $(playerctl metadata title)"
	elif [[ "$1" == '--opt5' ]]; then
		current_loop="$(playerctl loop)"
		if [[ "$current_loop" == "None" ]]; then
			playerctl loop Playlist
		elif [[ "$current_loop" == "Playlist" ]]; then
			playerctl loop Track
		else
			playerctl loop None
		fi
	elif [[ "$1" == '--opt6' ]]; then
		playerctl shuffle Toggle
	fi
}

# Actions
chosen="$(run_rofi)"
case ${chosen} in
    $option_1)
		run_cmd --opt1
        ;;
    $option_2)
		run_cmd --opt2
        ;;
    $option_3)
		run_cmd --opt3
        ;;
    $option_4)
		run_cmd --opt4
        ;;
    $option_5)
		run_cmd --opt5
        ;;
    $option_6)
		run_cmd --opt6
        ;;
esac
