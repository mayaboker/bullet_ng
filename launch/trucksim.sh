#!/usr/bin/env bash
set -euo pipefail
# Launch Isaac Sim with the CT680 truck target on the rivermark world.
# Usage: launch/trucksim.sh [extra run_target_scene.sh args...]

cd "$(dirname "$0")/../../../projects/bullet_drone"
exec tools/run_target_scene.sh \
    --isaac-physics \
    --world ~/ov/rivermark.usd \
    --image-transport jpeg \
    --target-usd ~/ov/vehicles/caterCT680.usd \
    --target-scale 2.0 \
    "$@"
