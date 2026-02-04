#!/bin/bash
# make_dmg.sh - Create a portable macOS .dmg installer with optional /Applications symlink
# Usage: ./make_dmg.sh --app /path/to/App.app --out output.dmg [OPTIONS]
#
# Options:
#   --app PATH                 Path to .app bundle to distribute
#   --out PATH                 Output .dmg path (or use with --outdir)
#   --outdir PATH              Output directory (defaults to current dir)
#   --volname NAME             Volume name shown when mounted (defaults to app name)
#   --overwrite                Overwrite existing DMG without prompting
#   --no-symlink-applications  Do not create Applications symlink

usage() {
  cat <<'EOF'
Usage:
  ./scripts/make_dmg.sh --app /path/to/App.app --out /path/to/App.dmg [OPTIONS]

Required:
  --app PATH                 Path to .app bundle

Output (pick one):
  --out PATH                 Output DMG path
  --outdir PATH              Output directory (defaults to current dir). If --out omitted, name defaults to <AppName>.dmg

Options:
  --volname NAME             Volume name shown when mounted (defaults to app name)
  --overwrite                Overwrite existing DMG
  --no-symlink-applications  Do not create Applications symlink
  -h, --help                 Show this help

Examples:
  ./scripts/make_dmg.sh --app ./build/MyApp.app --out ./dist/MyApp.dmg
  ./scripts/make_dmg.sh --app ./build/MyApp.app --outdir ./dist --overwrite
EOF
}

set -euo pipefail

readonly TEMP_BASE="${TMPDIR:-/tmp}/make_dmg_$$"
trap 'rm -rf "$TEMP_BASE"' EXIT

# Defaults
APP_PATH=""
OUT_PATH=""
OUT_DIR="."
VOL_NAME=""
OVERWRITE=0
CREATE_APP_SYMLINK=1

# Parse arguments
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --app)
      if [[ $# -lt 2 ]]; then
        echo "Error: --app requires a value" >&2
        exit 1
      fi
      APP_PATH="$2"
      shift 2
      ;;
    --out)
      if [[ $# -lt 2 ]]; then
        echo "Error: --out requires a value" >&2
        exit 1
      fi
      OUT_PATH="$2"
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
    --volname)
      if [[ $# -lt 2 ]]; then
        echo "Error: --volname requires a value" >&2
        exit 1
      fi
      VOL_NAME="$2"
      shift 2
      ;;
    --overwrite)
      OVERWRITE=1
      shift
      ;;
    --no-symlink-applications)
      CREATE_APP_SYMLINK=0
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

# Validate required arguments
if [[ -z "$APP_PATH" ]]; then
  echo "Error: --app is required" >&2
  exit 1
fi

# Resolve app path to absolute
if [[ ! "$APP_PATH" = /* ]]; then
  APP_PATH="$(cd "$(dirname "$APP_PATH")" && pwd)/$(basename "$APP_PATH")"
fi

# Validate app exists and is a bundle
if [[ ! -d "$APP_PATH" ]]; then
  echo "Error: App not found: $APP_PATH" >&2
  exit 1
fi

if [[ ! "$APP_PATH" =~ \.app$ ]]; then
  echo "Warning: Path does not end with .app, but proceeding: $APP_PATH" >&2
fi

# Extract app name from path
APP_NAME="$(basename "$APP_PATH" .app)"

# Determine output path
if [[ -z "$OUT_PATH" ]]; then
  OUT_PATH="$OUT_DIR/${APP_NAME}.dmg"
elif [[ ! "$OUT_PATH" = /* ]]; then
  OUT_PATH="$(cd "$OUT_DIR" 2>/dev/null && pwd)/$OUT_PATH" || OUT_PATH="$OUT_DIR/$OUT_PATH"
fi

# Ensure output directory exists
OUT_DIR_FINAL="$(dirname "$OUT_PATH")"
if [[ ! -d "$OUT_DIR_FINAL" ]]; then
  mkdir -p "$OUT_DIR_FINAL"
fi

# Check for existing DMG
if [[ -f "$OUT_PATH" ]]; then
  if [[ $OVERWRITE -eq 0 ]]; then
    echo "Error: $OUT_PATH already exists. Use --overwrite to replace." >&2
    exit 1
  fi
  rm -f "$OUT_PATH"
fi

# Set volume name if not provided
if [[ -z "$VOL_NAME" ]]; then
  VOL_NAME="$APP_NAME"
fi

# Create staging directory
STAGE_DIR="$TEMP_BASE/stage"
mkdir -p "$STAGE_DIR"

# Copy app bundle to stage
echo "Staging $APP_PATH..."
cp -R "$APP_PATH" "$STAGE_DIR/"

# Create Applications symlink if requested
if [[ $CREATE_APP_SYMLINK -eq 1 ]]; then
  echo "Creating Applications symlink..."
  ln -s /Applications "$STAGE_DIR/Applications"
fi

# Create DMG using hdiutil
echo "Creating DMG: $OUT_PATH (volume: $VOL_NAME)..."
if ! hdiutil create \
  -volname "$VOL_NAME" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDZO \
  "$OUT_PATH" > /dev/null 2>&1; then
  echo "Error: hdiutil create failed" >&2
  exit 1
fi

echo "Success: $OUT_PATH"
exit 0
