#!/usr/bin/env bash

# OBS WebSocket connection settings
WEBSOCKET_URL="obsws://localhost:4455/secret123"

# Enable debug mode (set to 1 to enable)
DEBUG=0

debug_log() {
    if [[ $DEBUG -eq 1 ]]; then
        echo "[DEBUG] $1" >&2
    fi
}

# Check if obs-cmd is installed
if ! command -v obs-cmd &> /dev/null; then
    notify-send "❌ Error" "obs-cmd not found. Install with: yay -S obs-cmd"
    exit 1
fi

# Set WebSocket URL environment variable
export OBS_WEBSOCKET_URL="$WEBSOCKET_URL"

# Get current recording status
debug_log "Getting recording status..."
STATUS_OUTPUT=$(obs-cmd recording status 2>&1)
EXIT_CODE=$?

debug_log "obs-cmd exit code: $EXIT_CODE"
debug_log "obs-cmd output: $STATUS_OUTPUT"

# Check if command was successful
if [[ $EXIT_CODE -ne 0 ]]; then
    if [[ "$STATUS_OUTPUT" == *"connection refused"* ]] || [[ "$STATUS_OUTPUT" == *"Connection refused"* ]]; then
        notify-send "⚠️ OBS Connection Failed" "Make sure OBS is running and WebSocket server is enabled"
    elif [[ "$STATUS_OUTPUT" == *"authentication"* ]] || [[ "$STATUS_OUTPUT" == *"Authentication"* ]]; then
        notify-send "⚠️ Authentication Failed" "Check WebSocket password in OBS settings"
    else
        notify-send "⚠️ OBS Error" "Failed to get recording status: $STATUS_OUTPUT"
    fi
    exit 1
fi

# Parse recording status
# obs-cmd returns different formats, we need to check for common patterns
if echo "$STATUS_OUTPUT" | grep -qi "recording.*true\|active.*true\|recording.*started\|recording.*on\|status.*active"; then
    RECORDING=true
elif echo "$STATUS_OUTPUT" | grep -qi "recording.*false\|active.*false\|recording.*stopped\|recording.*off\|status.*inactive\|not.*recording"; then
    RECORDING=false
else
    # If we can't determine status, show the output for debugging
    notify-send "⚠️ Status Unknown" "Could not determine recording status. Output: $STATUS_OUTPUT"
    exit 1
fi

debug_log "Current recording status: $RECORDING"

# Toggle recording based on current status
if [[ "$RECORDING" == "true" ]]; then
    debug_log "Currently recording, stopping..."
    STOP_OUTPUT=$(obs-cmd recording stop 2>&1)
    STOP_EXIT_CODE=$?
    
    debug_log "Stop command exit code: $STOP_EXIT_CODE"
    debug_log "Stop command output: $STOP_OUTPUT"
    
    if [[ $STOP_EXIT_CODE -eq 0 ]]; then
        notify-send "⏹ OBS Recording Stopped" "Recording has been stopped successfully"
    else
        notify-send "❌ Stop Failed" "Could not stop recording: $STOP_OUTPUT"
        exit 1
    fi
else
    debug_log "Not recording, starting..."
    START_OUTPUT=$(obs-cmd recording start 2>&1)
    START_EXIT_CODE=$?
    
    debug_log "Start command exit code: $START_EXIT_CODE"
    debug_log "Start command output: $START_OUTPUT"
    
    if [[ $START_EXIT_CODE -eq 0 ]]; then
        notify-send "⏺ OBS Recording Started" "Recording has been started successfully"
    else
        notify-send "❌ Start Failed" "Could not start recording: $START_OUTPUT"
        exit 1
    fi
fi
