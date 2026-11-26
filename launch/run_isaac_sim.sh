#!/usr/bin/env bash
set -euo pipefail

launch_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
export BULLET_NG_ROOT=$(cd -- "$launch_dir/.." && pwd)
export BULLET_DRONE_ROOT=$(cd -- "$launch_dir/../../../projects/bullet_drone" && pwd)
export MISSION=${1:?Usage: run_isaac_sim.sh hover-land|target-hit}
socket_name=isaac-sim
session_name=isaac-sim

if [[ "$MISSION" != hover-land && "$MISSION" != target-hit ]]; then
    echo "Unknown mission: $MISSION" >&2
    exit 2
fi

for required in tmux tmuxp uv ss; do
    if ! command -v "$required" >/dev/null 2>&1; then
        echo "Missing required command: $required" >&2
        exit 1
    fi
done

if tmux -L "$socket_name" has-session -t "$session_name" 2>/dev/null; then
    exec tmux -L "$socket_name" attach-session -t "$session_name"
fi

if [[ -z ${DISPLAY:-} ]]; then
    echo 'DISPLAY is unset; start this task from the graphical desktop.' >&2
    exit 1
fi

if [[ ! -t 0 || ! -t 1 ]]; then
    echo 'This launcher needs an interactive terminal so tmux can attach.' >&2
    exit 1
fi

exec tmuxp load -L "$socket_name" --yes "$launch_dir/isaac_sim.tmuxp.yaml"
