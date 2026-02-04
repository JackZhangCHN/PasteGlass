#!/bin/bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  ./scripts/build_app.sh [OPTIONS]

Builds the SwiftPM executable and packages it into a macOS .app bundle.

Options:
  --name NAME          App name / executable name (default: PasteGlass)
  --outdir DIR         Output directory for the .app (default: ./dist)
  --configuration CFG  SwiftPM configuration: debug|release (default: release)
  --info-plist PATH    Source Info.plist to copy into the app bundle
                       (default: ./Sources/PasteGlass/App/Info.plist)
  --overwrite          Replace existing .app output
  --adhoc-sign         Ad-hoc sign the .app (NOT notarized)
  -h, --help           Show this help

Output:
  <outdir>/<name>.app

Examples:
  ./scripts/build_app.sh
  ./scripts/build_app.sh --outdir ./dist --overwrite
EOF
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

APP_NAME="PasteGlass"
OUT_DIR="$ROOT_DIR/dist"
CONFIGURATION="release"
INFO_PLIST_SRC="$ROOT_DIR/Sources/PasteGlass/App/Info.plist"
OVERWRITE=0
ADHOC_SIGN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --name)
      if [[ $# -lt 2 ]]; then
        echo "Error: --name requires a value" >&2
        exit 1
      fi
      APP_NAME="$2"
      shift 2
      ;;
    --outdir)
      if [[ $# -lt 2 ]]; then
        echo "Error: --outdir requires a value" >&2
        exit 1
      fi
      OUT_DIR="$2"
      shift 2
      ;;
    --configuration)
      if [[ $# -lt 2 ]]; then
        echo "Error: --configuration requires a value" >&2
        exit 1
      fi
      CONFIGURATION="$2"
      shift 2
      ;;
    --info-plist)
      if [[ $# -lt 2 ]]; then
        echo "Error: --info-plist requires a value" >&2
        exit 1
      fi
      INFO_PLIST_SRC="$2"
      shift 2
      ;;
    --overwrite)
      OVERWRITE=1
      shift
      ;;
    --adhoc-sign)
      ADHOC_SIGN=1
      shift
      ;;
    *)
      echo "Error: Unknown option $1" >&2
      echo >&2
      usage >&2
      exit 1
      ;;
  esac
done

case "$CONFIGURATION" in
  debug|release) ;;
  *)
    echo "Error: --configuration must be debug or release (got: $CONFIGURATION)" >&2
    exit 1
    ;;
esac

if ! command -v swift >/dev/null 2>&1; then
  echo "Error: swift not found. Install Xcode Command Line Tools." >&2
  exit 1
fi

APP_BUNDLE="$OUT_DIR/${APP_NAME}.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"

if [[ -e "$APP_BUNDLE" ]]; then
  if [[ $OVERWRITE -ne 1 ]]; then
    echo "Error: $APP_BUNDLE already exists. Use --overwrite to replace." >&2
    exit 1
  fi
  rm -rf "$APP_BUNDLE"
fi

mkdir -p "$MACOS_DIR"

echo "Building SwiftPM ($CONFIGURATION)..."
swift build --package-path "$ROOT_DIR" -c "$CONFIGURATION"

BIN_DIR="$(swift build --package-path "$ROOT_DIR" --show-bin-path -c "$CONFIGURATION")"
BIN_PATH="$BIN_DIR/$APP_NAME"

if [[ ! -f "$BIN_PATH" ]]; then
  echo "Error: Built executable not found: $BIN_PATH" >&2
  echo "Hint: If the product name differs, pass --name <ExecutableName>." >&2
  exit 1
fi

echo "Packaging app bundle: $APP_BUNDLE"
cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

if [[ -f "$INFO_PLIST_SRC" ]]; then
  mkdir -p "$CONTENTS_DIR"
  cp "$INFO_PLIST_SRC" "$CONTENTS_DIR/Info.plist"
else
  cat >"$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>$APP_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>com.example.$APP_NAME</string>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
</dict>
</plist>
EOF
fi

# Ensure key fields exist for Launch Services.
plutil -replace CFBundleExecutable -string "$APP_NAME" "$CONTENTS_DIR/Info.plist" >/dev/null
plutil -replace CFBundleName -string "$APP_NAME" "$CONTENTS_DIR/Info.plist" >/dev/null

if ! /usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$CONTENTS_DIR/Info.plist" >/dev/null 2>&1; then
  plutil -replace CFBundleVersion -string "1" "$CONTENTS_DIR/Info.plist" >/dev/null
fi

if [[ $ADHOC_SIGN -eq 1 ]]; then
  if ! command -v codesign >/dev/null 2>&1; then
    echo "Error: codesign not found" >&2
    exit 1
  fi
  echo "Ad-hoc signing (not notarized)..."
  codesign --force --sign - "$APP_BUNDLE" >/dev/null
fi

echo "Success: $APP_BUNDLE"
