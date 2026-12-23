#!/bin/sh
# Builds the version without subscription and, with "upload", sends it to TestFlight for internal testing only:
# App Store Connect refuses to publish such a build. Needs an Apple account in Xcode.
set -eu
folder="$(cd "$(dirname "$0")" && pwd)"
output="${OUTPUT:-$(mktemp -d)}"
[ "${1:-}" = upload ] && destination=upload || destination=export

(cd "$folder/.." && npm ci && npm run build && npx cap sync ios)
xcodebuild archive -project "$folder/App/App.xcodeproj" -scheme App -configuration Release \
    -destination 'generic/platform=iOS' -archivePath "$output/Pulse.xcarchive" -derivedDataPath "$output/build" \
    -allowProvisioningUpdates SWIFT_ACTIVE_COMPILATION_CONDITIONS='$(inherited) PERSONAL_BUILD'

cat > "$output/options.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>destination</key>
	<string>$destination</string>
	<key>testFlightInternalTestingOnly</key>
	<true/>
	<key>manageAppVersionAndBuildNumber</key>
	<false/>
</dict>
</plist>
PLIST
xcodebuild -exportArchive -archivePath "$output/Pulse.xcarchive" -exportOptionsPlist "$output/options.plist" \
    -exportPath "$output/export" -allowProvisioningUpdates
echo "Done: $output"
