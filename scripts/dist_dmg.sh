#!/bin/bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  ./scripts/dist_dmg.sh [OPTIONS]

Builds a Release .app from this repo and packages it into a .dmg.

Options:
  --name NAME          App name / executable name (default: PasteGlass)
  --outdir DIR         Output directory for artifacts (default: ./dist)
  --volname NAME       DMG volume name (default: app name)
  --overwrite          Replace existing .app/.dmg outputs
  --adhoc-sign         Ad-hoc sign the .app (NOT notarized)
  -h, --help           Show this help

Outputs:
  <outdir>/<name>.app
  <outdir>/<name>.dmg

Example:
  ./scripts/dist_dmg.sh --overwrite
EOF
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

APP_NAME="PasteGlass"
OUT_DIR="$ROOT_DIR/dist"
VOL_NAME=""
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

if [[ -z "$VOL_NAME" ]]; then
  VOL_NAME="$APP_NAME"
fi

APP_PATH="$OUT_DIR/${APP_NAME}.app"
DMG_PATH="$OUT_DIR/${APP_NAME}.dmg"

BUILD_ARGS=(--name "$APP_NAME" --outdir "$OUT_DIR")
if [[ $OVERWRITE -eq 1 ]]; then
  BUILD_ARGS+=(--overwrite)
fi
if [[ $ADHOC_SIGN -eq 1 ]]; then
  BUILD_ARGS+=(--adhoc-sign)
fi

"$SCRIPT_DIR/build_app.sh" "${BUILD_ARGS[@]}"

DMG_ARGS=(--app "$APP_PATH" --out "$DMG_PATH" --volname "$VOL_NAME")
if [[ $OVERWRITE -eq 1 ]]; then
  DMG_ARGS+=(--overwrite)
fi

"$SCRIPT_DIR/make_dmg.sh" "${DMG_ARGS[@]}"

echo "Success: $DMG_PATH"
