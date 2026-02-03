# PasteGlass

A modern, "Liquid Glass" macOS clipboard manager.
Replicates core features of DPaste with a native Swift implementation.

## Features
- **Liquid Glass Design**: Translucent, HUD-style floating history.
- **Global Hotkey**: `Option + Command + V` to toggle history.
- **Pasteboard Monitoring**: Efficient polling of system clipboard.
- **Privacy First**: Local storage only.
- **NSFW Hook**: Ready for Qwen3 integration (see `ClipboardItem.isNSFW`).

## Requirements
- macOS 14.0+
- Xcode 15+ (for building)

## How to Run

1. **Generate Xcode Project** (Recommended):
   ```bash
   swift package generate-xcodeproj
   open PasteGlass.xcodeproj
   ```
2. **Build & Run**:
   - Select the `PasteGlass` scheme.
   - Run (Cmd+R).
   - **Important**: The app runs as a Menu Bar agent (LSUIElement). You won't see a Dock icon. Look for the clipboard icon in your Menu Bar.

3. **Permissions**:
   - Grant **Accessibility Permissions** when prompted (required to simulate Paste events, though current implementation just copies to clipboard).

## Architecture
- **App**: `PasteGlassApp.swift` (NSApplicationDelegate via SwiftUI adaptor).
- **Logic**: `PasteboardMonitor` (Polling), `HotkeyManager` (Carbon Events).
- **UI**: SwiftUI + `NSVisualEffectView` backend for glass effect.
- **Data**: `HistoryStore` (JSON persistence for simplicity, migration to SwiftData ready).
