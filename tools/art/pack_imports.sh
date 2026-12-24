#!/bin/bash
# Imports the art packs' pictures compressed (WebP, lossy at 0.85), so the
# game downloads as small as the packs are: the project's default keeps
# pictures lossless. Run it after adding pictures to a pack.
set -euo pipefail
cd "$(dirname "$0")/../.."
godot --headless --path . --import >/dev/null 2>&1 || true
find art/packs -name '*.import' -exec sed -i 's#^compress/mode=0#compress/mode=1#; s#^compress/lossy_quality=0.7$#compress/lossy_quality=0.85#' {} +
godot --headless --path . --import >/dev/null 2>&1 || true
