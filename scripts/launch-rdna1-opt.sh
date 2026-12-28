#!/usr/bin/env bash
set -euo pipefail

# Generic optimized PengVIn launcher for RDNA 1 (Navi 12 / gfx1011 / BC-160).
# Does NOT modify ~/.config/PengVIn/config.toml, system Mesa, or game files/saves.
#
# Required:
#   PENGVIN_GAME_DIR=/path/to/game
# Optional:
#   PENGVIN_BIN=/path/to/pengvin                 (default: pengvin from PATH)
#   PENGVIN_ICD=/path/to/radeon_icd.x86_64.json  (optional isolated Mesa ICD)
#   PENGVIN_DRI_PRIME=pci-...                    (optional GPU selection)
#   PENGVIN_RECORDING_THREADS=7                  (default: 7)
#   PENGVIN_FRAME_INTERVAL=10.0                  (default: 10.0)
#   PENGVIN_RDNA1_PR95_SPLIT=0|1                 (optional upstream pool-7 split)

BIN="${PENGVIN_BIN:-pengvin}"
GAME_DIR="${PENGVIN_GAME_DIR:?Set PENGVIN_GAME_DIR to your game directory}"
REC_THREADS="${PENGVIN_RECORDING_THREADS:-7}"
FRAME_INTERVAL="${PENGVIN_FRAME_INTERVAL:-10.0}"

DRY_RUN=0
PASS_ARGS=()
for arg in "$@"; do
  if [[ "$arg" == "--dry-run" ]]; then
    DRY_RUN=1
  else
    PASS_ARGS+=("$arg")
  fi
done

if ! command -v "$BIN" >/dev/null 2>&1 && [[ ! -x "$BIN" ]]; then
  echo "ERROR: pengvin binary not found or not executable: $BIN" >&2
  exit 2
fi

if [[ -n "${PENGVIN_DRI_PRIME:-}" ]]; then
  export DRI_PRIME="$PENGVIN_DRI_PRIME"
fi

CMD=(
  "$BIN" run
  --game "$GAME_DIR"
  --set "display.frame_interval=$FRAME_INTERVAL"
  --set "experiments.recording_threads=$REC_THREADS"
  --set "display.fast_shaders=true"
  --set "dev.fast_bcpack=true"
  --set "driver.env.RADV_PERFTEST=localbos,gewave32"
  --set "driver.env.RADV_DIRECTMESH=0"
  --set "driver.env.RADV_BC250_HYBRID_TASK=false"
)

if [[ -n "${PENGVIN_ICD:-}" ]]; then
  if [[ ! -r "$PENGVIN_ICD" ]]; then
    echo "ERROR: Isolated Mesa ICD not found: $PENGVIN_ICD" >&2
    exit 2
  fi
  export VK_DRIVER_FILES="$PENGVIN_ICD"
  CMD+=(--set "driver.env.VK_DRIVER_FILES=$PENGVIN_ICD")
fi

if (( DRY_RUN )); then
  CMD+=(--dry-run)
fi
CMD+=("${PASS_ARGS[@]}")

exec "${CMD[@]}"
