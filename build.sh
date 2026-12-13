#!/bin/bash
set -euo pipefail
python3 icons.py
command -v xcodegen || brew install xcodegen
xcodegen generate
xcodebuild -project WristScript.xcodeproj -scheme WristScript -destination 'generic/platform=iOS' -configuration Release -derivedDataPath out CODE_SIGNING_ALLOWED=NO build
mkdir -p Payload
ditto out/Build/Products/Release-iphoneos/WristScript.app Payload/WristScript.app
watch=Payload/WristScript.app/Watch/WristWatch.app
test -x "$watch/WristWatch"
test -x "$watch/PlugIns/WristWidget.appex/WristWidget"
zip -qry WristScript.ipa Payload
unzip -tq WristScript.ipa
