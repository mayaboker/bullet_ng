# QuickIsaacSim

## Contents

- [Version contact-zmq](#version-contact-zmq)
  - [Problems found and fixes applied](#summary-of-problems-found-and-fixes-applied)
  - [Changes from contact-alice](#changes-from-contact-alice)
- [Version contact-alice](#version-contact-alice)
  - [Changes from 0.2-alice](#changes-from-02-alice)
- [Version 0.2-alice](#version-02-alice)
  - [Changes from 0.1-alice](#changes-from-01-alice)
  - [Known limitations](#known-limitations)
- [Version 0.1-alpha](#version-01-alpha)
- [Run locally](#how-to-run)
- [Run across two machines](#remote-setup)
- [Reset the simulation](#how-to-reset-simulation)

## VERSION contact-zmq

JPEG-over-ZMQ image transport for cross-machine rendering. Renderer
encodes frames as JPEG and embeds them directly in the ZMQ message;
viewer and visual auto-detect the transport from the descriptor.
SHM path unchanged — JPEG activates via `--image-transport jpeg`.

| Repository         | Commit    | contact-zmq |
|--------------------|-----------|-------------|
| bullet_ng          | 68eb870   | *           |
| bullet_drone       | 80153e9   | *           |
| bullet_render      | 7ecf3e5   | *           |
| bullet_view        | 057d30f   | *           |
| bullet_visual      | ef1627b   | *           |
| bullet_app         | 2a5adcc   |             |
| beta_client        | 4131d88   |             |
| los_tracking       | 4d7fbfc   |             |
| bullet_perception  | 0122041   |             |

### Summary of problems found and fixes applied

**Problem 1: bullet-visual couldn't read JPEG frames.**
`capture.py` imported `FrameReader` from `shm` (SHM-only). With JPEG
transport, frames arrived but `captured=0`. Fixed by switching to
unified `FrameReader` from `transport` module. Added Pillow dependency.

**Problem 2: Duplicate bullet-visual launches → "Address already in use".**
Three scripts all launched bullet-visual: `run_target_scene.sh`,
`run_app_after_sitl.sh`, and the viewer's `--app-launch-script`. The
second/third instances failed with ZMQ bind conflict. Fixed by removing
bullet-visual from `run_target_scene.sh` and `run_app_after_sitl.sh`.
Created `run_app_visual.sh` — a tmux session with two panes (visual +
app) for independent visibility and control.

**Problem 3: Pillow not installed in Isaac's Python.**
The Isaac renderer runs under `isaacsim6.2/kit/python/bin/python3` which
had no Pillow. JPEG encoding failed. Fixed with `pip install Pillow`.

**Problem 4: `--image-transport` flag didn't reach the renderer.**
The flag was only on `bullet_render/isaac/main.py`. The shell → launcher
→ subprocess chain didn't forward it. Fixed by threading the flag through
`run_target_scene.sh` → `launcher/cli.py` → `isaac_renderer.py` →
subprocess args.

**Problem 5: Launcher's FrameReader was SHM-only.**
`isaac_renderer.py` imported `FrameReader` from `shm` module. Switched
to unified reader from `transport` module.

### Changes from contact-alice

- **bullet_drone**: new `jpeg.py` JPEG-over-ZMQ transport, `transport.py`
  unified facade (auto-detect SHM/JPEG), 17 new tests; `--image-transport`
  CLI flag threaded through launcher CLI, IsaacRenderer, and
  `run_target_scene.sh`; bullet-visual removed from `run_target_scene.sh`.
- **bullet_render**: `Publisher` accepts `image_transport` param;
  `main.py` reads transport mode from config/CLI; added
  `transport_jpeg.json` local testing config.
- **bullet_view**: switched to unified `FrameReader`; added Pillow
  dependency; updated `quick_view.py`.
- **bullet_visual**: switched to unified `FrameReader`; added Pillow
  dependency.
- **bullet_ng**: new `run_app_visual.sh` (tmux: visual + app panes);
  `run_app_after_sitl.sh` stripped of bullet-visual (app-only now).

## VERSION contact-alice

Target contact detection working end-to-end in Isaac Sim. Drone
descends in LOS, enters commit when target clips the camera frame,
and sphere-sweep physics detects the truck hit.

| Repository         | Commit    | contact-alice |
|--------------------|-----------|---------------|
| bullet_ng          | b98d05a   | *             |
| bullet_drone       | 9ac8589   | *             |
| bullet_render      | d86e420   |               |
| bullet_app         | 2a5adcc   | *             |
| beta_client        | 4131d88   | *             |
| bullet_view        | 8f130dc   | *             |
| los_tracking       | 4d7fbfc   | *             |
| bullet_perception  | 0122041   | *             |
| bullet_visual      | 867a4a8   | *             |

### Changes from 0.2-alice

- **bullet_drone**: sphere-sweep `target_contact()` with AABB truck
  parts in Isaac physics; publisher uses wire_sequence for fid so idle
  poses stream correctly to the renderer; target Z set to ground plane
  (0.0) instead of world-space offset; renderer startup timeout raised
  to 360s for heavy worlds; restored stdin reset handler lost during
  bob merge.
- **bullet_app**: allow 100ms clock tolerance in prearm altitude check
  to prevent spurious fault on first tick.
- **los_tracking**: allow LOS commit from `clipped_target` recovery
  using the last processed frame; lowered `commit_coverage_fraction`
  from 0.25 to 0.02 to match actual truck size in camera.
- **beta_client**, **bullet_view**, **bullet_visual**, **bullet_perception**:
  updated uv.lock for 0.2.0.

## VERSION 0.2-alice

Merged bob (mission refactor) and relax (tuning) branches. Fixed attitude
timing regression and spawn geometry for rivermark.usd.

| Repository         | Commit    | 0.2-alice |
|--------------------|-----------|-----------|
| bullet_ng          | 2dafb06   | *         |
| bullet_drone       | f79d986   | *         |
| bullet_render      | d86e420   | *         |
| bullet_app         | db674a6   | *         |
| beta_client        | 3fbc039   | *         |
| bullet_view        | f4659fe   | *         |
| los_tracking       | b5fd6d8   | *         |
| bullet_perception  | 37acc3f   |           |
| bullet_visual      | 542f74e   |           |

### Changes from 0.1-alice

- **bullet_app**: merged bob (blackboard, StepContext, YAML config, 20 commits);
  re-applied attitude_at fix for Isaac Sim TIMESYNC timing.
- **bullet_view**: merged bob (MAVLink flight protocol, status display, 9 commits).
- **bullet_render**: aligned rivermark spawn with truck for straight-ahead approach.
- **bullet_drone**: fixed isaacSimKillAll.bash killing Firefox (`omni\.` → `omni\.kit`).
- **los_tracking**: merged relax tuning (wider timing/deviation tolerances).
- **beta_client**: merged bob (MSP board identity).
- **bullet_ng**: merged bob (tmux pane labels, log ignores).

### Known limitations

- `target_contact()` stubbed to `False` in Isaac physics — truck hit detection
  not yet implemented.

## VERSION 0.1-alpha

Base commits before Isaac Sim integration changes.

| Repository         | Commit    | 0.1-alice |
|--------------------|-----------|-----------|
| bullet_ng          | 1eaedba   | *         |
| bullet_drone       | 2405ebf   | *         |
| bullet_render      | 359868b   | *         |
| bullet_app         | 6741a1c   | *         |
| beta_client        | f7849e4   |           |
| bullet_view        | 3a57335   | *         |
| bullet_perception  | 37acc3f   |           |
| los_tracking       | 069f3b8   |           |
| bullet_visual      | 542f74e   |           |

## How to run

### Terminal #1 — Scene + SITL + Isaac renderer

**Default (red boxes):**

```bash
cd ~/projects/bullet_drone
tools/run_target_scene.sh --isaac-physics --world ~/ov/rivermark.usd --image-transport jpeg
```

**CT680 truck target:**

```bash
cd ~/workspaces/bullet_ng
bash launch/trucksim.sh
```

This runs `run_target_scene.sh --isaac-physics --world ~/ov/rivermark.usd --image-transport jpeg --target-usd ~/ov/vehicles/caterCT680.usd`.
The truck auto-snaps to the road surface. Extra flags (e.g. `--isaac-headless`) can be appended.

### Terminal #2 — Visual + App (tmux, after SITL is ready)

```bash
cd ~/workspaces/bullet_ng
bash launch/run_app_visual.sh target-hit
```

Two panes: visual (left) and app (right). To stop cleanly:
`bash launch/stop_app_visual.sh`
(This kills the tmux session and all child processes including orphans.)

### Terminal #3 — View (arm & start)

```bash
cd ~/projects/bullet_view
uv run --locked bullet-view --image-endpoint tcp://127.0.0.1:5556 \
  --app-launch-script ~/workspaces/bullet_ng/launch/run_app_after_sitl.sh \
  --app-mission target-hit
```

### SHM mode (same machine, no JPEG)

Omit `--image-transport jpeg` from Terminal #1. The viewer and visual
auto-detect the transport — no config change needed on the reader side.

<a id="remote-setup"></a>
## How to run — remote setup (10.0.0.16 → 10.0.0.17)

Simulation runs headless on 10.0.0.16 (GPU machine). Viewer, app, and
visual run on 10.0.0.17 (local machine). An SSH tunnel forwards the
ZMQ and SITL ports.

### Terminal #1 on 10.0.0.16 — Headless simulation

```bash
ssh 10.0.0.16
cd ~/projects/bullet_drone
tools/run_target_scene.sh --isaac-physics --world ~/ov/rivermark.usd \
  --image-transport jpeg --isaac-headless
```

### Terminal #2 on 10.0.0.17 — Tunnel + Visual + App

```bash
cd ~/workspaces/bullet_ng
bash launch/run_app_visual.sh target-hit --remote 10.0.0.16
```

Three panes: SSH tunnel (left), visual (top-right), app (bottom-right).
The tunnel forwards ports 5555, 5556, 5557, 5761, 5762. Visual and app
wait for the tunnel before starting. To stop cleanly:
`bash launch/stop_app_visual.sh`

### Terminal #3 on 10.0.0.17 — View (arm & start)

```bash
cd ~/projects/bullet_view
uv run --locked bullet-view --image-endpoint tcp://127.0.0.1:5556 \
  --app-launch-script ~/workspaces/bullet_ng/launch/run_app_after_sitl.sh \
  --app-mission target-hit
```

The viewer connects to `127.0.0.1:5556` — the SSH tunnel forwards it
to the renderer on 10.0.0.16. No config changes needed.

## How to reset simulation

After a mission completes (or to restart mid-flight), use the View
buttons to reset without restarting Terminal #1:

1. Stop Terminal #2: `bash launch/stop_app_visual.sh`
2. In the View: **Stop Simulation** → **Reset Simulation** → **Start Simulation**.
3. Rerun Terminal #2:
   ```bash
   cd ~/workspaces/bullet_ng
   bash launch/run_app_visual.sh target-hit          # local
   bash launch/run_app_visual.sh target-hit --remote 10.0.0.16  # remote
   ```
4. ARM and start the mission from the View.

Terminal #1 (Isaac Sim + SITL) stays running throughout. Only restart
Terminal #1 when you change physics or renderer code on disk.
