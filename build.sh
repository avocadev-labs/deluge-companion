#!/bin/zsh
# Builds build/Deluge Companion.app with swiftc (no Xcode needed).
# Usage: ./build.sh [--debug] [--test] [--install]
#   --test     also builds and runs the Core test runner
#   --install  copies the app to /Applications and registers it with Launch Services
# Set SDKROOT to override the SDK and SIGN_IDENTITY for a stable signature (default ad-hoc).
set -euo pipefail
cd "$(dirname "$0")"

CONFIG=release; TEST=0; INSTALL=0
for arg in "$@"; do
  case "$arg" in
    --debug) CONFIG=debug ;;
    --test) TEST=1 ;;
    --install) INSTALL=1 ;;
    *) echo "unknown option: $arg" >&2; exit 1 ;;
  esac
done

mkdir -p build
SDK_DIR=/Library/Developer/CommandLineTools/SDKs
SDK="${SDKROOT:-}"
if [[ -z "$SDK" ]]; then
  # The macOS 27 SDK turns SwiftUI property wrappers into macros that need Xcode's plugin;
  # older SDKs compile with Command Line Tools alone. CI falls back to the Xcode SDK.
  for candidate in MacOSX26.5.sdk MacOSX26.sdk MacOSX15.2.sdk; do
    [[ -d "$SDK_DIR/$candidate" ]] && { SDK="$SDK_DIR/$candidate"; break; }
  done
  [[ -z "$SDK" ]] && SDK=$(xcrun --show-sdk-path)
fi
echo "using SDK $SDK"

OPT=(-O)
[[ $CONFIG == debug ]] && OPT=(-Onone -g)
FRAMEWORKS=(-framework AppKit -framework SwiftUI -framework CoreMIDI)
COMMON=(-swift-version 5 -sdk "$SDK" -target arm64-apple-macos14.0 -warnings-as-errors)

BIN="build/DelugeCompanion-$CONFIG"
swiftc "${OPT[@]}" "${COMMON[@]}" -module-name DelugeCompanion "${FRAMEWORKS[@]}" \
  $(find Sources/DelugeCompanion -name '*.swift' | sort) -o "$BIN"

APP="build/Deluge Companion.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/DelugeCompanion"
cp Resources/Info.plist "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"
codesign --force --sign "${SIGN_IDENTITY:--}" --identifier com.dor.delugecompanion "$APP"
echo "built $APP"

if [[ $TEST -eq 1 ]]; then
  # Tests cover Core only: it has no UI dependency, so it links without AppKit/SwiftUI.
  swiftc -Onone -g "${COMMON[@]}" -module-name DelugeCompanionTests -framework CoreMIDI \
    $(find Sources/DelugeCompanion/Core Tests/DelugeCompanionTests -name '*.swift' | sort) \
    -o build/delugecompanion-tests
  build/delugecompanion-tests
fi

if [[ $INSTALL -eq 1 ]]; then
  pkill -x DelugeCompanion 2>/dev/null || true
  rm -rf "/Applications/Deluge Companion.app"
  cp -R "$APP" /Applications/
  /System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister -f "/Applications/Deluge Companion.app"
  echo "installed /Applications/Deluge Companion.app"
fi
