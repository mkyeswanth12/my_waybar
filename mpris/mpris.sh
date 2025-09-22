#!/usr/bin/env bash


cover_path="/tmp/cover.jpg"

# Get cover URL from MPRIS
url=$(playerctl metadata mpris:artUrl 2>/dev/null)

# If no URL, exit silently
if [[ -z "$url" ]]; then
  echo ""
  
fi

# Handle local file:// URLs
if [[ "$url" == file://* ]]; then
  file_path="${url#file://}"
  if [[ -f "$file_path" ]]; then
    cp "$file_path" "$cover_path"
    echo "$cover_path"
    
  fi
fi

# Handle raw local Chrome temp paths
if [[ -f "$url" ]]; then
  cp "$url" "$cover_path"
  echo "$cover_path"
  
fi

# Handle http(s) URLs
if [[ "$url" =~ ^https?:// ]]; then
  curl -sL "$url" -o "$cover_path"
  if [[ -s "$cover_path" ]]; then
    echo "$cover_path"
    
  fi
fi

## Author  : Aditya Shakya (adi1090x) - adapted for MPRIS by ChatGPT
## Github  : @adi1090x
#
## Applets : MPRIS (music)

# Force theme path
theme="/home/xyris-brain/.config/mpris/mpris.rasi"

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

# Layout fixed to vertical style (adjust if needed)
list_col='1'
list_row='6'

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
        playerctl play-pause 2>/dev/null && notify-send -u low -t 1000 " $(playerctl metadata title 2>/dev/null)"
    elif [[ "$1" == '--opt2' ]]; then
        playerctl stop 2>/dev/null
    elif [[ "$1" == '--opt3' ]]; then
        playerctl previous 2>/dev/null && notify-send -u low -t 1000 " $(playerctl metadata title 2>/dev/null)"
    elif [[ "$1" == '--opt4' ]]; then
        playerctl next 2>/dev/null && notify-send -u low -t 1000 " $(playerctl metadata title 2>/dev/null)"
    elif [[ "$1" == '--opt5' ]]; then
        current_loop="$(playerctl loop 2>/dev/null)"
        if [[ "$current_loop" == "None" ]]; then
            playerctl loop Playlist 2>/dev/null
        elif [[ "$current_loop" == "Playlist" ]]; then
            playerctl loop Track 2>/dev/null
        else
            playerctl loop None 2>/dev/null
        fi
    elif [[ "$1" == '--opt6' ]]; then
        playerctl shuffle Toggle 2>/dev/null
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
