#!/usr/bin/env bash
set -euo pipefail
# Launch bullet-visual, bullet-app, and optionally an SSH tunnel in a tmux session.
# Each process gets its own pane so you can see output and kill independently.
#
# Usage: run_app_visual.sh <hover-land|target-hit> [--remote <host>]
#
# Without --remote: 2 panes (visual + app), waits for local SITL ports.
# With --remote:    3 panes (tunnel + visual + app), tunnel forwards SITL
#                   and ZMQ ports from the remote simulation machine.

launch_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

mission=""
remote=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --remote) [[ $# -lt 2 ]] && { echo "Usage: run_app_visual.sh <mission> [--remote <host>]" >&2; exit 2; }
                  remote="$2"; shift 2 ;;
        -*) echo "Unknown option: $1" >&2; exit 2 ;;
        *) mission="$1"; shift ;;
    esac
done

if [[ -z "$mission" ]]; then
    echo "Usage: run_app_visual.sh <hover-land|target-hit> [--remote <host>]" >&2
    exit 2
fi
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

if tmux -L "$session" has-session -t "$session" 2>/dev/null; then
    socket_path=$(tmux -L "$session" display-message -p -t "$session" '#{socket_path}')
    current_socket=${TMUX:-}
    current_socket=${current_socket%%,*}
    if [[ "$current_socket" == "$socket_path" ]]; then
        echo "Already inside the $session tmux session."
        exit 0
    fi
    exec tmux -L "$session" attach -t "$session"
fi

if [[ -n "$remote" ]]; then
    # Remote mode: start SSH tunnel first, then wait for forwarded ports
    tunnel_pane=$(tmux -L "$session" new-session -d -P -F '#{pane_id}' -s "$session" -x 200 -y 50)

    # SSH tunnel pane
    tmux -L "$session" send-keys -t "$tunnel_pane" \
        "ssh -o ExitOnForwardFailure=yes -NL 5555:127.0.0.1:5555 -L 5556:127.0.0.1:5556 -L 5557:127.0.0.1:5557 -L 5561:127.0.0.1:5561 -L 5761:127.0.0.1:5761 -L 5762:127.0.0.1:5762 $remote" Enter

    # bullet-visual pane (wait for tunnel to come up)
    visual_pane=$(tmux -L "$session" split-window -h -P -F '#{pane_id}' -t "$tunnel_pane")
    tmux -L "$session" send-keys -t "$visual_pane" \
        "echo 'Waiting for SSH tunnel (port 5556)...'; until ss -ltn | grep -q ':5556 '; do sleep 0.5; done; echo 'Tunnel up.'; cd '$drone_root' && uv run --project '$visual_root' --locked bullet-visual --config '$visual_root/config/zmq.yaml'" Enter

    # bullet-app pane (wait for SITL ports via tunnel)
    app_pane=$(tmux -L "$session" split-window -v -P -F '#{pane_id}' -t "$visual_pane")
    tmux -L "$session" send-keys -t "$app_pane" \
        "echo 'Waiting for SITL via tunnel (ports 5761+5762)...'; for i in \$(seq 1 120); do if ss -ltn | awk '\$4 ~ /:5761\$/ { msp=1 } \$4 ~ /:5762\$/ { mavlink=1 } END { exit !(msp && mavlink) }'; then break; fi; sleep 0.5; done; echo 'SITL ready.'; cd '$app_root' && uv run --locked bullet-app --mode manual --mission '$mission' --config '$config'" Enter

    tmux -L "$session" set-option pane-border-status top
    tmux -L "$session" set-option -p -t "$tunnel_pane" @bullet_label "SSH Tunnel → $remote"
    tmux -L "$session" set-option -p -t "$visual_pane" @bullet_label "Visual"
    tmux -L "$session" set-option -p -t "$app_pane" @bullet_label "App"
    tmux -L "$session" set-option pane-border-format ' #{pane_index}: #{@bullet_label} '
else
    # Local mode: wait for SITL ports directly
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

    visual_pane=$(tmux -L "$session" new-session -d -P -F '#{pane_id}' -s "$session" -x 200 -y 50)

    # bullet-visual pane
    tmux -L "$session" send-keys -t "$visual_pane" \
        "cd '$drone_root' && uv run --project '$visual_root' --locked bullet-visual --config '$visual_root/config/zmq.yaml'" Enter

    # bullet-app pane
    app_pane=$(tmux -L "$session" split-window -h -P -F '#{pane_id}' -t "$visual_pane")
    tmux -L "$session" send-keys -t "$app_pane" \
        "cd '$app_root' && uv run --locked bullet-app --mode manual --mission '$mission' --config '$config'" Enter

    tmux -L "$session" set-option pane-border-status top
    tmux -L "$session" set-option -p -t "$visual_pane" @bullet_label "Visual"
    tmux -L "$session" set-option -p -t "$app_pane" @bullet_label "App"
    tmux -L "$session" set-option pane-border-format ' #{pane_index}: #{@bullet_label} '
fi

exec tmux -L "$session" attach -t "$session"
