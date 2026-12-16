#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app='MATLAB Icon Toggle.app'
icon="${1:-}"
if [[ -z "$icon" ]]; then
  for candidate in /Applications/MATLAB_R*.app/toolbox/compiler/deploy/maca64/MATLABWebAppServerSetup/MATLABWebAppServerSetup.app/Contents/Resources/installer.icns; do
    if [[ -f "$candidate" ]]; then icon="$candidate"; break; fi
  done
fi
if [[ ! -f "$icon" ]]; then
  echo 'Installer icon not found. Pass the path to MATLAB installer membrane.icns or installer.icns as an argument.' >&2
  exit 1
fi
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp resources/Info.plist "$app/Contents/Info.plist"
rm -f "$app/Contents/Resources/installer.icns"
cp "$icon" "$app/Contents/Resources/installer.icns"
xcrun swiftc matlab_icon_toggle.swift -o "$app/Contents/MacOS/MATLAB Icon Toggle"
echo "Built $app"
