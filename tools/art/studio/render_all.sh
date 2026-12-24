#!/bin/bash
# Renders every figure and lays them out in the art pack: about five minutes
# on four cores. Needs the kits (fetch_kits.sh), a display (xvfb-run), and
# Python with Pillow and numpy. Usage: render_all.sh [--only=<glob>,<glob>]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
RAW="$(mktemp -d)"
trap 'rm -rf "${RAW:?}"' EXIT
godot --headless --path "${HERE}" --import >/dev/null 2>&1 || true
CORES="$(nproc)"
for ((k = 0; k < CORES; k++)); do
  xvfb-run -a godot --path "${HERE}" -s studio.gd -- --out="${RAW}" --part="${k}/${CORES}" "$@" >"${RAW}/log${k}" 2>&1 &
done
wait
grep -h 'SCRIPT ERROR\|No kit piece\|No prop' "${RAW}"/log* || true
python3 "${HERE}/pack.py" "${RAW}" "${HERE}/../../../art/packs/riftkit"
