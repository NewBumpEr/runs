#!/bin/bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
version=${1:-1.0.1}
repository=${2:-${GITHUB_REPOSITORY:-NewBumpEr/Runs}}
output=${RUNS_OUTPUT_DIR:-"$root/dist"}
build_number=${GITHUB_RUN_NUMBER:-1}

if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
   [[ ! "$repository" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; then
    echo "Usage: $0 VERSION OWNER/REPOSITORY (example: 1.0.1 NewBumpEr/Runs)" >&2
    exit 2
fi

if ! python3 -c 'import dmgbuild' 2>/dev/null; then
    echo "Install dmgbuild in your Python environment before packaging: python3 -m pip install dmgbuild==1.6.7" >&2
    exit 1
fi

workspace=$(mktemp -d "${TMPDIR:-/tmp}/runs-release.XXXXXX")
trap 'rm -rf -- "$workspace"' EXIT
mkdir -p "$output"
output=$(cd "$output" && pwd)
app="$workspace/Build/Products/Release/Runs.app"
archive="$output/Runs-$version.zip"
disk_image="$workspace/runs.dmg"

xcodebuild -project "$root/Runs.xcodeproj" -scheme Runs -configuration Release \
    -destination 'generic/platform=macOS' -derivedDataPath "$workspace" \
    ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO \
    MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$build_number" build

architectures=$(lipo -archs "$app/Contents/MacOS/Runs")
if [[ " $architectures " != *" arm64 "* || " $architectures " != *" x86_64 "* ]]; then
    echo "Expected arm64 and x86_64 in Runs.app, got: $architectures" >&2
    exit 1
fi

swift -module-cache-path "$workspace/ModuleCache.noindex" "$root/Scripts/dmg-background.swift" "$workspace"
tiffutil -cathidpicheck "$workspace/installer.png" "$workspace/installer@2x.png" \
    -out "$app/Contents/Resources/InstallerBackground.tiff"

if [[ -n "${RUNS_SIGN_IDENTITY:-}" ]]; then
    codesign --force --options runtime --timestamp --sign "$RUNS_SIGN_IDENTITY" "$app"
    if [[ -n "${RUNS_NOTARY_PROFILE:-}" ]]; then
        notary_args=(--keychain-profile "$RUNS_NOTARY_PROFILE")
    else
        : "${RUNS_NOTARY_APPLE_ID:?Set RUNS_NOTARY_APPLE_ID or RUNS_NOTARY_PROFILE}"
        : "${RUNS_NOTARY_TEAM_ID:?Set RUNS_NOTARY_TEAM_ID}"
        : "${RUNS_NOTARY_PASSWORD:?Set RUNS_NOTARY_PASSWORD}"
        notary_args=(--apple-id "$RUNS_NOTARY_APPLE_ID" --team-id "$RUNS_NOTARY_TEAM_ID" --password "$RUNS_NOTARY_PASSWORD")
    fi
    ditto -c -k --keepParent "$app" "$workspace/notarization.zip"
    xcrun notarytool submit "$workspace/notarization.zip" "${notary_args[@]}" --wait
    xcrun stapler staple "$app"
    xcrun stapler validate "$app"
else
    codesign --force --options runtime --timestamp=none --sign - "$app"
    echo "Created an ad-hoc signed build for local testing."
fi

codesign --verify --strict --deep "$app"

python3 "$root/Scripts/build-dmg.py" "$app" "$disk_image"

if [[ -n "${RUNS_SIGN_IDENTITY:-}" ]]; then
    codesign --force --timestamp --sign "$RUNS_SIGN_IDENTITY" "$disk_image"
    xcrun notarytool submit "$disk_image" "${notary_args[@]}" --wait
    xcrun stapler staple "$disk_image"
    xcrun stapler validate "$disk_image"
fi

ditto -c -k --keepParent "$app" "$workspace/packaged.zip"
mv -f "$disk_image" "$output/runs.dmg"
mv -f "$workspace/packaged.zip" "$archive"
(
    cd "$output"
    shasum -a 256 "Runs-$version.zip" > "Runs-$version.zip.sha256"
)
checksum=$(awk '{print $1}' "$archive.sha256")

cat > "$output/runs.rb" <<CASK
cask "runs" do
  version "$version"
  sha256 "$checksum"

  url "https://github.com/$repository/releases/download/v#{version}/Runs-#{version}.zip"
  name "Runs"
  desc "Menu bar monitor for local development environments"
  homepage "https://github.com/$repository"

  depends_on macos: ">= :sonoma"

  app "Runs.app"

  zap trash: "~/Library/Preferences/mytrovtsiy.Runs.plist"
end
CASK

echo "runs.dmg, release ZIP, SHA-256, and Homebrew cask are in $output."
