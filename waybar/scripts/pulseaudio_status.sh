#!/usr/bin/env bash
# ~/.config/waybar/scripts/pulseaudio_status.sh
# Streams JSON for Waybar when called without args.
# When called with args (toggle-mute|vol-up|vol-down) it performs the action on the
# active sink (prefers Bluetooth 'bluez' sink) and exits.

set -u

PACTL="$(command -v pactl || true)"
if [ -z "$PACTL" ]; then
  echo "pactl not found" >&2
  exit 1
fi

get_bluetooth_sink() {
  # return first sink name that contains 'bluez'
  "$PACTL" list short sinks 2>/dev/null | awk '/[Bb][Ll][Uu][Ee][Zz]/{print $2; exit}'
}

get_default_sink() {
  # fallback: read pactl info Default Sink
  "$PACTL" info 2>/dev/null | awk -F': ' '/Default Sink/ {print $2; exit}'
}

get_first_sink() {
  "$PACTL" list short sinks 2>/dev/null | awk '{print $2; exit}'
}

get_active_sink() {
  bsink="$(get_bluetooth_sink)"
  if [ -n "$bsink" ]; then
    printf "%s" "$bsink"
    return
  fi
  dsink="$(get_default_sink)"
  if [ -n "$dsink" ]; then
    printf "%s" "$dsink"
    return
  fi
  # final fallback
  fsink="$(get_first_sink)"
  printf "%s" "$fsink"
}

perform_action() {
  action="$1"
  sink="$(get_active_sink)"
  if [ -z "$sink" ]; then
    echo "no sink found" >&2
    return 1
  fi

  case "$action" in
    toggle-mute)
      "$PACTL" set-sink-mute "$sink" toggle
      ;;
    vol-up)
      "$PACTL" set-sink-volume "$sink" +5%
      ;;
    vol-down)
      "$PACTL" set-sink-volume "$sink" -5%
      ;;
    *)
      echo "unknown action: $action" >&2
      return 2
      ;;
  esac
}

# If called with an argument -> perform action and exit (used by Waybar on-click/scroll)
if [ $# -ge 1 ]; then
  perform_action "$1"
  exit $?
fi

# ---------- streaming JSON for Waybar ----------
while true; do
  sink="$(get_active_sink)"
  # Get volume line and parse percentage (first number)
  vol_line="$("$PACTL" get-sink-volume "$sink" 2>/dev/null | head -n1)"
  vol="$(echo "$vol_line" | grep -o '[0-9]\+%' | head -n1 | tr -d '%')"
  [ -z "$vol" ] && vol=0
  # Cap display volume at 100 (real volume can be >100 in PulseAudio)
  if [ "$vol" -gt 143 ]; then
    vol=143
  fi

  # muted?
  if "$PACTL" get-sink-mute "$sink" 2>/dev/null | grep -qi yes; then
    muted=1
  else
    muted=0
  fi

  # choose icon
  if echo "$sink" | grep -qi "bluez"; then
    icon="󰋋"
  else
    if [ "$vol" -le 33 ]; then
      icon="󰕿"
    elif [ "$vol" -le 66 ]; then
      icon="󰖀"
    else
      icon="󰕾"
    fi
  fi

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
    text="$icon  ${pct}%"
  fi

  printf '{"text":"%s","percentage":%s,"class":%s}\n' "$text" "$pct" "$cls"
  sleep 1
done
