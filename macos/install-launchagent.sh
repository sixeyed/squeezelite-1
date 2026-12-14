#!/bin/bash
# Install squeezelite as a per-user LaunchAgent so it runs at login and is restarted if it exits.
#
#   make -f Makefile.brew
#   macos/install-launchagent.sh -o "<device>" -n "<player name>" -s <lms-host> -m <mac> -V
#
# All arguments are passed to squeezelite. Run again to update; use --uninstall to remove.
# The service starts through squeezelite-launch.sh: if the output device is missing it logs
# that once and exits, and launchd tries again every THROTTLE seconds until it is present.
set -euo pipefail

LABEL=com.github.squeezelite
BIN_DIR="$HOME/.local/bin"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/squeezelite.log"
THROTTLE=600
REPO="$(cd "$(dirname "$0")/.." && pwd)"
DOMAIN="gui/$(id -u)"

# bootout returns before the job is gone, and bootstrapping too soon fails with error 5
if launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null; then
	for _ in $(seq 1 30); do
		launchctl print "$DOMAIN/$LABEL" >/dev/null 2>&1 || break
		sleep 1
	done
fi

if [[ "${1:-}" == "--uninstall" ]]; then
	rm -f "$PLIST" "$BIN_DIR/squeezelite" "$BIN_DIR/squeezelite-launch.sh" "$HOME/Library/Logs/.squeezelite-waiting"
	echo "removed $LABEL"
	exit 0
fi

[[ -x "$REPO/squeezelite" ]] || { echo "build first: make -f Makefile.brew" >&2; exit 1; }
[[ $# -gt 0 ]] || { echo "usage: $0 <squeezelite args...> | --uninstall" >&2; exit 1; }

# copy the binary so rebuilding in the repo doesn't affect the running service
mkdir -p "$BIN_DIR" "$(dirname "$PLIST")" "$(dirname "$LOG")"
cp "$REPO/squeezelite" "$BIN_DIR/squeezelite"
cp "$REPO/macos/squeezelite-launch.sh" "$BIN_DIR/squeezelite-launch.sh"
rm -f "$HOME/Library/Logs/.squeezelite-waiting"

xml() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' <<<"$1"; }
args="		<string>$BIN_DIR/squeezelite-launch.sh</string>"
for a in "$@"; do args+=$'\n'"		<string>$(xml "$a")</string>"; done

cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$LABEL</string>
	<key>ProgramArguments</key>
	<array>
$args
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<true/>
	<key>ThrottleInterval</key>
	<integer>$THROTTLE</integer>
	<key>ProcessType</key>
	<string>Interactive</string>
	<key>StandardOutPath</key>
	<string>$LOG</string>
	<key>StandardErrorPath</key>
	<string>$LOG</string>
</dict>
</plist>
PLIST

plutil -lint "$PLIST" >/dev/null
launchctl bootstrap "$DOMAIN" "$PLIST"
echo "installed $LABEL -> $PLIST"
echo "logs: $LOG"
