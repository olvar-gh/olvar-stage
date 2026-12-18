#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-run}"
app="$PWD/dist/Olvar Stage.app"
configuration="${CONFIGURATION:-release}"
if [[ "$mode" != "--build" ]] && pgrep -x OlvarStage >/dev/null; then
  printf '%s\n' '이미 실행 중인 Olvar Stage를 종료한 후 다시 실행해 주세요.' >&2
  exit 1
fi
swift build -c "$configuration"
bin="$PWD/.build/$configuration/Stage"
[[ -x "$bin" ]] || bin="$(swift build -c "$configuration" --show-bin-path)/Stage"
out="$PWD/.build/Staged.app"
rm -rf "$out"
mkdir -p "$out/Contents/"{MacOS,Resources} dist
cp "$bin" "$out/Contents/MacOS/OlvarStage"
cp Info.plist "$out/Contents/"
cp -R Artwork.icns StageWeb RehearsalWeb Licenses "$out/Contents/Resources/"
cp Vendor/SimKit/{LICENSE,NOTICE} "$out/Contents/Resources/"
codesign --force --sign - "$out"
codesign --verify --strict "$out"
rm -rf "$app"
mv "$out" "$app"
if [[ "$mode" == "--build" ]]; then exit 0; fi
open -n "$app"
if [[ "$mode" == "--verify" ]]; then sleep 2; pgrep -x OlvarStage; fi
