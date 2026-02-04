# macOS DMG Distribution Guide

## Creating Distributable DMGs

The `scripts/make_dmg.sh` script creates a portable .dmg installer for your macOS application using only built-in tools (`hdiutil`).

For this repo (PasteGlass), you can also use `scripts/dist_dmg.sh` to build the `.app` from source and then produce the `.dmg`.

### One Command (Recommended)

```bash
./scripts/dist_dmg.sh --overwrite
```

Outputs:

- `dist/PasteGlass.app`
- `dist/PasteGlass.dmg`

### Build Only (.app)

```bash
./scripts/build_app.sh --overwrite
```

### Basic Usage

```bash
./scripts/make_dmg.sh --app /path/to/MyApp.app --out MyApp.dmg
```

### Options

- `--app PATH` (required): Path to the .app bundle
- `--out PATH`: Output .dmg filename (defaults to `{AppName}.dmg` in current dir)
- `--outdir PATH`: Output directory (default: current dir)
- `--volname NAME`: Custom volume name displayed when mounted (default: app name)
- `--overwrite`: Replace existing DMG without prompting
- `--no-symlink-applications`: Omit the Applications symlink (drag-install UX only)

### Examples

**Simple case:**
```bash
./scripts/make_dmg.sh --app ./build/MyApp.app --out dist/MyApp.dmg
```

**Custom volume name:**
```bash
./scripts/make_dmg.sh --app ./build/MyApp.app --out dist/MyApp.dmg --volname "MyApp Installer"
```

**Rebuild existing DMG:**
```bash
./scripts/make_dmg.sh --app ./build/MyApp.app --out dist/MyApp.dmg --overwrite
```

**No Applications symlink (users drag-drop only):**
```bash
./scripts/make_dmg.sh --app ./build/MyApp.app --out dist/MyApp.dmg --no-symlink-applications
```

## DMG Contents

The generated DMG contains:

1. Your .app bundle
2. A symlink to `/Applications` (for "drag to Applications" install pattern)
   - Omit with `--no-symlink-applications`

Users mount the DMG and either:
- Drag the app to the Applications symlink, or
- Drag the app anywhere else on their system

## Gatekeeper Behavior

### Without Notarization

When users open your app for the first time:

1. Gatekeeper will show: "MyApp cannot be opened because the developer cannot be verified"
2. User can:
   - Right-click the app and choose "Open"
   - Run `xattr -d com.apple.quarantine /Applications/MyApp.app` to remove quarantine
   - System preferences: Allow the app (macOS Ventura+)

This is normal for unsigned apps. No action required—users expect this for indie/unsigned software.

### Notarization (Optional)

For production release, Apple recommends notarization:
- Requires Apple Developer account (paid, ~$99/year)
- Notarized apps skip the "cannot be verified" warning
- Beyond scope of this script

## Technical Details

- **Format**: UDZO (compressed, read-only)
- **Tool**: `hdiutil` (macOS built-in)
- **Staging**: Temporary directory, auto-cleaned on exit
- **Error handling**: Exits non-zero with descriptive messages
- **Compatibility**: macOS 10.5+ (hdiutil UDZO format standard)

## Troubleshooting

**"hdiutil create failed"**
- Check disk space: `df -h`
- Verify app path exists: `ls -la /path/to/App.app`
- Try `--overwrite` if DMG exists

**"App not found"**
- Use absolute path or relative from current directory
- Verify .app extension is correct

**"Unknown option"**
- Check option spelling (e.g., `--no-symlink-applications` not `--no-app-symlink`)
