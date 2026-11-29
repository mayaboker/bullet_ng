#!/usr/bin/env bash
set -euo pipefail
# Launch bullet-visual and bullet-app in a 2-pane tmux session.
# Each process gets its own pane so you can see output and kill independently.
#
# Usage: run_app_visual.sh <hover-land|target-hit>

launch_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
mission=${1:?Usage: run_app_visual.sh hover-land|target-hit}
if [[ "$mission" != hover-land && "$mission" != target-hit ]]; then
    echo "Unknown mission: $mission" >&2
    exit 2
fi

app_root=$(cd -- "$launch_dir/../../../projects/bullet_app" && pwd)
visual_root=$(cd -- "$launch_dir/../../../projects/bullet_visual" && pwd)
drone_root=$(cd -- "$launch_dir/../../../projects/bullet_drone" && pwd)

config="$launch_dir/${mission//-/_}.app.yaml"
if [[ ! -f "$config" ]]; then
    echo "Config not found: $config" >&2
    exit 1
fi

session="app-visual"

# Kill existing session if any
tmux -L "$session" kill-server 2>/dev/null || true

# Wait for SITL to be ready (MSP 5761 + MAVLink 5762)
echo "Waiting for Betaflight SITL (ports 5761 + 5762)..."
for attempt in {1..120}; do
    if ss -ltn | awk '$4 ~ /:5761$/ { msp=1 } $4 ~ /:5762$/ { mavlink=1 } END { exit !(msp && mavlink) }'; then
        break
    fi
    if (( attempt == 120 )); then
        echo "Timed out waiting for SITL" >&2
        exit 1
    fi
    sleep 0.5
done
echo "SITL ready."

tmux -L "$session" new-session -d -s "$session" -x 200 -y 50

# Pane 0: bullet-visual
tmux -L "$session" send-keys \
    "cd '$drone_root' && uv run --project '$visual_root' --locked bullet-visual --config '$visual_root/config/zmq.yaml'" Enter

# Pane 1: bullet-app
tmux -L "$session" split-window -h
tmux -L "$session" send-keys \
    "cd '$app_root' && uv run --locked bullet-app --mode manual --mission '$mission' --config '$config'" Enter

tmux -L "$session" set-option pane-border-status top
tmux -L "$session" set-option -p -t 0 @bullet_label "Visual"
tmux -L "$session" set-option -p -t 1 @bullet_label "App"
tmux -L "$session" set-option pane-border-format ' #{pane_index}: #{@bullet_label} '

exec tmux -L "$session" attach
