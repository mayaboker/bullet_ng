#!/usr/bin/env bash
set -euo pipefail
# Stop the app-visual tmux session and ensure all child processes are terminated.

session="app-visual"

if ! tmux -L "$session" has-session -t "$session" 2>/dev/null; then
    echo "No $session tmux session running."
    exit 0
fi

# Collect PIDs of all processes inside the tmux panes
pids=$(tmux -L "$session" list-panes -s -F '#{pane_pid}' -t "$session" 2>/dev/null || true)

# Kill the tmux session first (sends SIGHUP to pane shells)
tmux -L "$session" kill-session -t "$session" 2>/dev/null || true

# Give children a moment to exit from SIGHUP, then SIGTERM any survivors
sleep 0.5
for pid in $pids; do
    # Kill the process group rooted at each pane shell
    kill -- -"$pid" 2>/dev/null || true
done

# Clean up any orphaned bullet processes not in tmux
for pattern in bullet-app bullet-visual; do
    pkill -f "bin/$pattern " 2>/dev/null || true
done

echo "Stopped $session session and child processes."
