#!/usr/bin/env bash

print_error() {
  cat <<"EOF"
Usage: ./volumecontrol.sh -[device] <actions> or -O <actions> (all outputs)
...valid devices are...
    o   -- output device (default sink)
    O   -- all output sinks (including Bluetooth)
...valid actions are...
    i   -- increase volume [+2]
    d   -- decrease volume [-2]
    m   -- toggle mute
    s N -- set volume to N% (only for all sinks: uppercase O)
EOF
  exit 1
}

# Get first percentage of default sink
get_default_vol() {
  pactl get-sink-volume @DEFAULT_SINK@ | grep -oP '\d+%' | head -1 | tr -d '%'
}

# Determine icon and global vol/icon_name
icon() {
  vol=$(get_default_vol)
  vol=${vol:-0}
  mute=$(pactl get-sink-mute @DEFAULT_SINK@ | awk '{print $2}')

  if [ "$mute" = "yes" ] || [ "$vol" -eq 0 ]; then
    icon_name="volume-level-muted"
  elif [ "$vol" -lt 33 ]; then
    icon_name="volume-level-low"
  elif [ "$vol" -lt 66 ]; then
    icon_name="volume-level-medium"
  else
    icon_name="volume-level-high"
  fi

  printf '%s' "$icon_name"
}

# Toggle mute state for all sinks
toggle_all_sinks_mute() {
  # If any sink is unmuted, mute all; else unmute all
  any_unmuted=false
  while IFS= read -r sink; do
    muted=$(pactl get-sink-mute "$sink" | awk '{print $2}')
    if [ "$muted" != "yes" ]; then
      any_unmuted=true
      break
    fi
  done < <(pactl list short sinks | awk '{print $2}')

  if $any_unmuted; then
    while IFS= read -r sink; do
      pactl set-sink-mute "$sink" true
    done < <(pactl list short sinks | awk '{print $2}')
  else
    while IFS= read -r sink; do
      pactl set-sink-mute "$sink" false
    done < <(pactl list short sinks | awk '{print $2}')
  fi
}

# Set volume to N% on all sinks
set_all_sinks_volume() {
  local target=$1
  [ -z "$target" ] && return
  [ "$target" -gt 100 ] && target=100
  [ "$target" -lt 0 ] && target=0
  while IFS= read -r sink; do
    pactl set-sink-volume "$sink" "${target}%"
  done < <(pactl list short sinks | awk '{print $2}')
}

# Adjust volume by delta on all sinks
adjust_all_sinks_volume() {
  local delta=$1
  while IFS= read -r sink; do
    # get current volume of this sink (first channel)
    cur=$(pactl get-sink-volume "$sink" | grep -oP '\d+%' | head -1 | tr -d '%')
    cur=${cur:-0}
    new=$((cur + delta))
    [ "$new" -gt 100 ] && new=100
    [ "$new" -lt 0 ] && new=0
    pactl set-sink-volume "$sink" "${new}%"
  done < <(pactl list short sinks | awk '{print $2}')
}

send_notification() {
  icon_output=$(icon)
  notify-send -a "state" -r 91190 -i "$icon_output" -h int:value:"$vol" "Volume: ${vol}%" -u low
}

notify_mute() {
  mute=$(pactl get-sink-mute @DEFAULT_SINK@ | awk '{print $2}')
  if [ "$mute" = "yes" ]; then
    notify-send -a "state" -r 91190 -i "volume-level-muted" "Volume: Muted" -u low
  else
    icon_output=$(icon)
    notify-send -a "state" -r 91190 -i "$icon_output" "Volume: Unmuted" -u low
  fi
}

action_single_sink_volume() {
  case "${1}" in
    i)
      current_vol=$(get_default_vol)
      current_vol=${current_vol:-0}
      if [ "$current_vol" -lt 100 ]; then
        new_vol=$((current_vol + 2))
        [ "$new_vol" -gt 100 ] && new_vol=100
        pactl set-sink-volume @DEFAULT_SINK@ "${new_vol}%"
      fi
      ;;
    d)
      current_vol=$(get_default_vol)
      current_vol=${current_vol:-0}
      new_vol=$((current_vol - 2))
      [ "$new_vol" -lt 0 ] && new_vol=0
      pactl set-sink-volume @DEFAULT_SINK@ "${new_vol}%"
      ;;
    m)
      pactl set-sink-mute @DEFAULT_SINK@ toggle
      ;;
    *)
      print_error
      ;;
  esac
}

# Parse options
ALL_OUTPUTS=false
while getopts "oO" opt; do
  case "$opt" in
    o) TARGET="single" ;;
    O) TARGET="all" ;;
    *) print_error ;;
  esac
done
shift $((OPTIND -1))

# If no output flag given, default to single sink
TARGET=${TARGET:-single}

# Execute action(s)
case "$TARGET" in
  single)
    case "${1}" in
      i) action_single_sink_volume i ;;
      d) action_single_sink_volume d ;;
      m)
        action_single_sink_volume m
        notify_mute
        exit 0
        ;;
      *) print_error ;;
    esac
    ;;
  all)
    case "${1}" in
      i) adjust_all_sinks_volume 2 ;;
      d) adjust_all_sinks_volume -2 ;;
      m)
        toggle_all_sinks_mute
        notify_mute
        exit 0
        ;;
      s)
        shift
        percentage=$1
        if [[ "$percentage" =~ ^[0-9]+$ ]]; then
          set_all_sinks_volume "$percentage"
        else
          echo "Invalid percentage: $percentage"
          exit 1
        fi
        ;;
      *) print_error ;;
    esac
    ;;
  *)
    print_error
    ;;
esac

send_notification
