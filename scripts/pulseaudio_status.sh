#!/usr/bin/env bash
# ~/.config/waybar/scripts/pulseaudio_status.sh
# Thresholds: 0–74 green, 75–86 orange, 87–100 red
# Shows headset icon if Bluetooth device is active

set -u

get_volume_and_mute() {
  if command -v pactl >/dev/null 2>&1; then
    sink_info=$(pactl get-default-sink)
    vol_line=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | head -n1)
    vol=$(echo "$vol_line" | grep -o '[0-9]\+%' | head -n1 | tr -d '%')
    mute=$(pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null | grep -qi yes && echo 1 || echo 0)
    echo "${vol:-0}|${mute}|${sink_info}"
    return
  fi

  if command -v wpctl >/dev/null 2>&1; then
    sink_info=$(wpctl status | awk '/\* / && /Sink/ {print $0; exit}')
    wp_out=$(wpctl get-volume @DEFAULT_SINK@ 2>/dev/null)
    vol_float=$(echo "$wp_out" | grep -o '[0-9]*\.[0-9]\+' | head -n1)
    if [ -n "$vol_float" ]; then
      vol=$(awk -v v="$vol_float" 'BEGIN{printf "%d", v*100}')
    else
      vol=$(echo "$wp_out" | grep -o '[0-9]\+' | head -n1)
    fi
    mute=$(wpctl get-mute @DEFAULT_SINK@ 2>/dev/null | grep -qi yes && echo 1 || echo 0)
    echo "${vol:-0}|${mute}|${sink_info}"
    return
  fi

  if command -v amixer >/dev/null 2>&1; then
    vol=$(amixer get Master | grep -m1 -o '[0-9]\+%' | tr -d '%')
    mute=$(amixer get Master | grep -m1 '\[off\]' >/dev/null && echo 1 || echo 0)
    echo "${vol:-0}|${mute}|"
    return
  fi

  echo "0|0|"
}

while true; do
  IFS='|' read -r vol muted sink_info <<< "$(get_volume_and_mute)"
  vol=${vol:-0}
  muted=${muted:-0}
  sink_info=${sink_info:-""}

  # Detect Bluetooth device → set headset icon
  if echo "$sink_info" | grep -qi "bluez"; then
    icon="󰋋"  # Headset/headphone icon
  else
    # Volume-based icons
    if [ "$vol" -le 33 ]; then
      icon="󰕿"
    elif [ "$vol" -le 66 ]; then
      icon="󰖀"
    else
      icon="󰕾"
    fi
  fi

  # Build JSON for Waybar
  if [ "$muted" -eq 1 ]; then
    cls='["muted"]'
    text="󰝟 muted"
    pct=0
  else
    pct=$((vol))
    if [ "$pct" -le 74 ]; then
      cls='["vol-low"]'
    elif [ "$pct" -le 86 ]; then
      cls='["vol-mid"]'
    else
      cls='["vol-high"]'
    fi
    text="$icon ${pct}%"
  fi

  printf '{"text":"%s","percentage":%s,"class":%s}\n' "$text" "$pct" "$cls"
  sleep 1
done
