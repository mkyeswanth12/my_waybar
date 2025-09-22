#!/bin/bash

# Kill existing Waybar
killall waybar 2>/dev/null

# Start Waybar detached
waybar >/dev/null 2>&1 &
disown
