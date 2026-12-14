#!/bin/bash
# LaunchAgent wrapper: start squeezelite only if its -o output device is present.
# If the device is missing, log that once (not on every launchd retry) and exit;
# launchd tries again after the job's ThrottleInterval.
BIN="$(dirname "$0")/squeezelite"
STATE="$HOME/Library/Logs/.squeezelite-waiting"

device=""
args=("$@")
for ((i = 0; i < ${#args[@]}; i++)); do
	[[ "${args[i]}" == "-o" ]] && device="${args[i+1]:-}"
done

if [[ -n "$device" && "$device" != default* && "$device" != "-" ]]; then
	# "squeezelite -l" lists devices as "  <n> - <name> [<host api>]"; -o is a device number or name prefix
	if [[ "$device" =~ ^[0-9]+$ ]]; then
		pattern="^ *$device - "
	else
		pattern="^ *[0-9]+ - $(printf '%s' "$device" | sed 's/[][\.*^$+?(){}|/]/\\&/g')"
	fi
	if ! "$BIN" -l 2>/dev/null | grep -qE -- "$pattern"; then
		if [[ ! -f "$STATE" ]]; then
			echo "$(date '+%Y-%m-%d %H:%M:%S') output device '$device' not found, waiting for it (checking every 10 minutes)" >&2
			touch "$STATE"
		fi
		exit 0
	fi
	if [[ -f "$STATE" ]]; then
		echo "$(date '+%Y-%m-%d %H:%M:%S') output device '$device' found, starting" >&2
		rm -f "$STATE"
	fi
fi

exec "$BIN" "$@"
