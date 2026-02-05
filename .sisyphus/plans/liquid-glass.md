# Liquid Glass Conversion

## Context

### Original Request
Convert the pop-up window from "glossy glass" to "liquid glass" (Apple's see-through, translucent design language). User wants to see through the pop-up window.

### User Decisions
- **Translucency**: Maximum see-through (`.hudWindow` material)
- **Borders**: Remove entirely (pure liquid glass, no borders)
- **Readability**: Add subtle vibrancy layer to ensure text remains readable
- **Verification**: Both visual + build verification required

### Research Findings
Apple's Liquid Glass characteristics:
- High translucency (see-through effect)
- Dynamic blurring adapts to background
- Minimal overlays
- `.hudWindow` is the most translucent NSVisualEffectView material

---

## Work Objectives

### Core Objective
Transform the pop-up window from opaque glossy glass to translucent liquid glass, achieving a see-through effect while maintaining text readability.

### Concrete Deliverables
- Modified `GlassBackground.swift` with `.hudWindow` material and removed overlays
- Modified `HistoryListView.swift` with removed opaque backgrounds
- Subtle vibrancy layer added for text readability
- Visual verification screenshots showing see-through effect

### Definition of Done
- [ ] Pop-up window is visibly translucent (background content visible through it)
- [ ] Text and UI elements remain readable
- [ ] Project builds without errors: `swift build`
- [ ] App runs and displays pop-up correctly

### Must Have
- `.hudWindow` material for maximum translucency
- Vibrancy effect for text readability
- No white gradient border overlay
- No shadow effect
- No opaque background layers

### Must NOT Have (Guardrails)
- NO `.popover` or other opaque materials
- NO solid background colors blocking translucency
- NO gradient borders or stroke overlays
- NO changes to functionality (only visual appearance)
- NO modifications outside GlassBackground.swift and HistoryListView.swift
- NO removal of the `clipShape` (RoundedRectangle) - keep the shape

---

## Verification Strategy

### Test Decision
- **Infrastructure exists**: NO (no automated UI tests)
- **User wants tests**: Manual verification only
- **Framework**: N/A

### Manual QA Approach
Each task includes specific visual verification steps using screenshots and build commands.

---

## Task Flow

```
Task 1 (Material) ─┬─→ Task 4 (Build Verify)
Task 2 (Overlays)  ┤      ↓
Task 3 (Backgrounds)┘    Task 5 (Visual Verify)
```

## Parallelization

| Group | Tasks | Reason |
|-------|-------|--------|
| A | 1, 2, 3 | Independent file changes, can run in parallel |
| B | 4 | Depends on 1, 2, 3 completion |
| C | 5 | Depends on 4 (successful build) |

---

## TODOs

- [ ] 1. Change NSVisualEffectView material from `.popover` to `.hudWindow`

  **What to do**:
  - Open `GlassBackground.swift`
  - Line 8: Change `view.material = .popover` to `view.material = .hudWindow`

  **Before**:
  ```swift
  view.material = .popover
  ```

  **After**:
  ```swift
  view.material = .hudWindow
  ```

  **Must NOT do**:
  - Do not change `blendingMode` (keep `.behindWindow`)
  - Do not change `state` (keep `.active`)

  **Parallelizable**: YES (with 2, 3)

  **References**:
  - `Sources/PasteGlass/UI/Glass/GlassBackground.swift:8` - Target line to modify
  - Apple docs: NSVisualEffectView.Material - `.hudWindow` is "very translucent" per research

  **Acceptance Criteria**:
  - [ ] Line 8 now reads: `view.material = .hudWindow`
  - [ ] File saves without syntax errors

  **Commit**: NO (groups with 2, 3)

---

- [ ] 2. Remove gradient border overlay and shadow from glassBackground()

  **What to do**:
  - Open `GlassBackground.swift`
  - In the `glassBackground()` extension method (lines 15-38):
    - Remove the entire `.overlay(...)` block (lines 19-34)
    - Remove the `.shadow(...)` modifier (line 36)
    - Add `.background(VibrancyView())` before clipShape for text readability
  - Create new `VibrancyView` struct using NSVisualEffectView with `.emphasizedMaterial` state

  **Before** (lines 15-38):
  ```swift
  extension View {
      func glassBackground() -> some View {
          self
              .background(GlassBackground())
              .overlay(
                  RoundedRectangle(cornerRadius: 16)
                      .strokeBorder(
                          LinearGradient(
                              gradient: Gradient(stops: [
                                  .init(color: .white.opacity(0.15), location: 0),
                                  .init(color: .white.opacity(0.05), location: 0.5),
                                  .init(color: .white.opacity(0.02), location: 1)
                              ]),
                              startPoint: .topLeading,
                              endPoint: .bottomTrailing
                          ),
                          lineWidth: 0.5
                      )
                      .blendMode(.overlay)
              )
              .clipShape(RoundedRectangle(cornerRadius: 16))
              .shadow(color: Color.black.opacity(0.25), radius: 30, x: 0, y: 15)
      }
  }
  ```

  **After**:
  ```swift
  struct VibrancyView: NSViewRepresentable {
      func makeNSView(context: Context) -> NSVisualEffectView {
          let view = NSVisualEffectView()
          view.blendingMode = .withinWindow
          view.state = .active
          view.material = .hudWindow
          view.isEmphasized = true
          return view
      }
      
      func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
  }

  extension View {
      func glassBackground() -> some View {
          self
              .background(VibrancyView())
              .background(GlassBackground())
              .clipShape(RoundedRectangle(cornerRadius: 16))
      }
  }
  ```

  **Must NOT do**:
  - Do not remove the `clipShape` modifier (keep rounded corners)
  - Do not change the corner radius (keep 16)
  - Do not modify the `GlassBackground` struct itself (only the extension)

  **Parallelizable**: YES (with 1, 3)

  **References**:
  - `Sources/PasteGlass/UI/Glass/GlassBackground.swift:15-38` - Extension to modify
  - Apple docs: NSVisualEffectView - `isEmphasized` improves vibrancy for text
  - Apple docs: `.withinWindow` blending mode for content vibrancy

  **Acceptance Criteria**:
  - [ ] No `.overlay(...)` block present in glassBackground()
  - [ ] No `.shadow(...)` modifier present
  - [ ] New `VibrancyView` struct exists with `.withinWindow` blending
  - [ ] `VibrancyView` applied as background in glassBackground()
  - [ ] `clipShape(RoundedRectangle(cornerRadius: 16))` still present

  **Commit**: NO (groups with 1, 3)

---

- [ ] 3. Remove semi-opaque background layers from HistoryListView

  **What to do**:
  - Open `HistoryListView.swift`
  - Line 44: Remove `.background(Color.black.opacity(0.03))`
  - Line 202 (in HistoryItemRow): Remove `.background(Color.white.opacity(0.02))`
  - Line 270 (in FilterChip): Change `Color.white.opacity(0.03)` to `Color.clear`

  **Changes**:

  **Line 44 - Before**:
  ```swift
  .padding()
  .background(Color.black.opacity(0.03))
  ```
  **Line 44 - After**:
  ```swift
  .padding()
  ```

  **Line 202 - Before**:
  ```swift
  .padding(12)
  .background(Color.white.opacity(0.02))
  .cornerRadius(10)
  ```
  **Line 202 - After**:
  ```swift
  .padding(12)
  .cornerRadius(10)
  ```

  **Line 270 - Before**:
  ```swift
  .background(isSelected ? color.opacity(0.2) : Color.white.opacity(0.03))
  ```
  **Line 270 - After**:
  ```swift
  .background(isSelected ? color.opacity(0.2) : Color.clear)
  ```

  **Must NOT do**:
  - Do not remove the `.padding()` modifiers
  - Do not remove the `.cornerRadius()` modifiers
  - Do not change the selected state background (`color.opacity(0.2)`)
  - Do not modify any other UI elements or functionality

  **Parallelizable**: YES (with 1, 2)

  **References**:
  - `Sources/PasteGlass/UI/MenuBar/HistoryListView.swift:44` - Header background
  - `Sources/PasteGlass/UI/MenuBar/HistoryListView.swift:202` - HistoryItemRow background
  - `Sources/PasteGlass/UI/MenuBar/HistoryListView.swift:270` - FilterChip unselected background

  **Acceptance Criteria**:
  - [ ] Line 44 has no `.background(...)` modifier
  - [ ] Line 202 area has no `.background(Color.white.opacity(0.02))`
  - [ ] Line 270 uses `Color.clear` for unselected state
  - [ ] File saves without syntax errors

  **Commit**: NO (groups with 1, 2)

---

- [ ] 4. Build verification

  **What to do**:
  - Run `swift build` to verify the project compiles
  - Fix any compilation errors if they occur

  **Must NOT do**:
  - Do not modify functionality to fix errors
  - Only fix syntax/type errors from the visual changes

  **Parallelizable**: NO (depends on 1, 2, 3)

  **References**:
  - `Package.swift` - Build configuration
  - README.md - Build instructions

  **Acceptance Criteria**:
  - [ ] `swift build` completes with exit code 0
  - [ ] No compiler errors

  **Manual Execution Verification**:
  - [ ] Command: `swift build`
  - [ ] Expected output: `Build complete!` or similar success message
  - [ ] Exit code: 0

  **Commit**: YES
  - Message: `style(ui): convert glossy glass to liquid glass effect`
  - Files: `Sources/PasteGlass/UI/Glass/GlassBackground.swift`, `Sources/PasteGlass/UI/MenuBar/HistoryListView.swift`
  - Pre-commit: `swift build`

---

- [ ] 5. Visual verification - Confirm see-through effect

  **What to do**:
  - Build and run the app
  - Open the pop-up window (Option + Command + V or click menu bar icon)
  - Position window over varied backgrounds (text, images, other windows)
  - Verify translucency is visible
  - Verify text remains readable
  - Take screenshots as evidence

  **Must NOT do**:
  - Do not make additional code changes during verification
  - Do not change any settings or preferences

  **Parallelizable**: NO (depends on 4)

  **References**:
  - README.md - "Global Hotkey: Option + Command + V to toggle history"
  - README.md - "Look for the clipboard icon in your Menu Bar"

  **Acceptance Criteria**:
  - [ ] App launches without crash
  - [ ] Pop-up window appears when triggered
  - [ ] Background content is visible through the pop-up (translucent)
  - [ ] Text and UI elements in pop-up are readable
  - [ ] No visual artifacts or glitches

  **Manual Execution Verification**:
  - [ ] Using Xcode or swift run:
    - Generate Xcode project: `swift package generate-xcodeproj`
    - Open: `open PasteGlass.xcodeproj`
    - Build & Run (Cmd+R)
  - [ ] OR using command line: `swift run PasteGlass`
  - [ ] Trigger pop-up: Press Option + Command + V
  - [ ] Visual check: Position over Safari or Finder with content
  - [ ] Screenshot: Capture pop-up showing see-through effect
  - [ ] Evidence: Save to `.sisyphus/evidence/liquid-glass-result.png`

  **Commit**: NO (verification only)

---

## Commit Strategy

| After Task | Message | Files | Verification |
|------------|---------|-------|--------------|
| 4 | `style(ui): convert glossy glass to liquid glass effect` | GlassBackground.swift, HistoryListView.swift | `swift build` |

---

## Success Criteria

### Verification Commands
```bash
swift build  # Expected: Build complete! (exit 0)
```

### Visual Verification
- Pop-up window shows content behind it (translucent, not opaque)
- Text remains readable against varied backgrounds

### Final Checklist
- [ ] `.hudWindow` material applied
- [ ] No gradient border overlay
- [ ] No shadow effect  
- [ ] No opaque background colors in HistoryListView
- [ ] Vibrancy layer ensures text readability
- [ ] Build succeeds
- [ ] Visual see-through effect confirmed
