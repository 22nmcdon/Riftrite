#!/bin/bash
# Fetches the free 3D kits the studio renders from (all CC0, by Kay Lousberg,
# from the author's own GitHub) into kits/, at pinned commits. Only models and
# textures are copied; no script from a kit is ever run.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP:?}"' EXIT
fetch() { # <repo> <commit> <kit>
  git init -q "${TMP}/$3"
  git -C "${TMP}/$3" fetch -q --depth 1 "https://github.com/KayKit-Game-Assets/$1" "$2"
  git -C "${TMP}/$3" -c advice.detachedHead=false checkout -q FETCH_HEAD
  mkdir -p "${HERE}/kits/$3"
  find "${TMP}/$3" -path '*gltf*' \( -name '*.glb' -o -name '*.gltf' -o -name '*.bin' -o -name '*.png' \) -exec cp {} "${HERE}/kits/$3/" \;
  cp "${TMP}/$3/LICENSE.txt" "${HERE}/kits/$3/"
}
fetch KayKit-Character-Pack-Adventures-1.0 672074b73ba276876a19e8816ecdc5241817ab47 adventures
fetch KayKit-Character-Pack-Skeletons-1.0 15b62b9bad122f72926c10fb14d622c73819fa54 skeletons
fetch KayKit-Dungeon-Remastered-1.0 b0ca9bd96a8072ab36a3a5464f00ed1e06a16d07 dungeon
fetch KayKit-Medieval-Hexagon-Pack-1.0 84fa4e91af6a88989be7c99e0891cede11f2ca38 hexagon
fetch KayKit-Halloween-Bits-1.0 6dc69bf6b2fa766a985754f35ec6a0324090e6c6 halloween
godot --headless --path "${HERE}" --import >/dev/null 2>&1 || true
ls "${HERE}/kits"
