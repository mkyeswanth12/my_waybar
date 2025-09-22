#!/usr/bin/env bash
# ~/.config/waybar/scripts/disk-usage-io.sh

# ===============================
# SETTINGS
# ===============================
DEVICE="nvme0n1"   # Change for your drive (e.g., sda)
MOUNT="/"          # Main mount point
INTERVAL=1         # Seconds to measure I/O
SEP=$' '

# ===============================
# Function: Get I/O stats (MB/s)
# ===============================
read_io() {
  cat /sys/block/"$DEVICE"/stat | awk '{read=$3; write=$7; print read, write}'
}

IFS=' ' read -r read1 write1 < <(read_io)
sleep $INTERVAL
IFS=' ' read -r read2 write2 < <(read_io)

read_diff=$((read2 - read1))
write_diff=$((write2 - write1))

read_mb=$(awk "BEGIN { printf \"%.1f\", $read_diff * 512 / 1024 / 1024 }")
write_mb=$(awk "BEGIN { printf \"%.1f\", $write_diff * 512 / 1024 / 1024 }")



# ===============================
# Build icons
# ===============================
icon_read=""
icon_write=""
disk_space="󰋊"  # Disk space icon

# ===============================
# Text output (two main icons)
# ===============================
text_output="${icon_read} ${SEP} ${read_mb}M  ${disk_space} ${icon_write} ${SEP} ${write_mb}M"

# ===============================
# Tooltip
# ===============================
tooltip="I/O Speeds:\n"
tooltip+="Read: ${read_mb} MB/s\n"
tooltip+="Write: ${write_mb} MB/s\n"


# ===============================
# JSON output for Waybar
# ===============================
echo "{\"text\": \"$text_output\", \"tooltip\": \"$tooltip\"}"
