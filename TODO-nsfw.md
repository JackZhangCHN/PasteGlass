# NSFW LLM Integration Plan (Qwen3 Distilled)

## Goals
- Detect NSFW clipboard content locally and mark items as hidden.
- Keep all inference offline; no network calls.
- Work for text first, with a clear path to image support.

## Current Hooks
- `ClipboardItem.isNSFW` already exists in `Sources/PasteGlass/Data/Models/ClipboardItem.swift`.
- UI already renders an NSFW badge in `Sources/PasteGlass/UI/MenuBar/HistoryListView.swift`.
- New items are created in `Sources/PasteGlass/Services/PasteboardMonitor.swift`.

## Runtime Options (pick one)
1) **MLX (Apple Silicon)**
   - Pros: fast on M‑series, easy to iterate.
   - Cons: Python dependency or a local service bridge.
2) **llama.cpp + GGUF**
   - Pros: portable, no Python required, can be packaged with app.
   - Cons: integration work in Swift (FFI or subprocess).
3) **Core ML**
   - Pros: native, best UX, App Store friendly.
   - Cons: model conversion complexity and potential accuracy changes.

## TODO (Text‑Only Phase)
- [ ] Choose runtime (MLX / llama.cpp / Core ML) and confirm model format.
- [ ] Add `NSFWClassifier` protocol in `Sources/PasteGlass/Services/`.
- [ ] Implement `LocalLLMClassifier` (async, background queue).
- [ ] Add settings: model path, threshold, enable/disable NSFW filter.
- [ ] In `PasteboardMonitor.saveTextItem`, schedule classification after insert.
- [ ] Persist results: add optional `nsfwScore` (float) + `modelVersion`.
- [ ] Update UI: hide NSFW items by default; add “Show NSFW” toggle.
- [ ] Cache by `dataHash` so repeated content skips re‑inference.
- [ ] Add rescan command to re‑classify history when model changes.

## TODO (Image Phase)
- [ ] Decide on multimodal model or OCR + text model pipeline.
- [ ] Add image preprocessing (downscale, safety bounds).
- [ ] Extend classifier to accept image inputs.
- [ ] Store per‑image NSFW results and reuse on duplicates.

## Packaging & Distribution
- [ ] Store model files under `~/Library/Application Support/PasteGlass/models/`.
- [ ] Add checksum verification for model downloads.
- [ ] Provide a “Download Model” or “Locate Model” workflow.

## Testing
- [ ] Fixture set for safe/unsafe text (no real sensitive content).
- [ ] Unit test: classifier returns deterministic label for fixtures.
- [ ] Integration test: items with `isNSFW = true` are hidden.

## Open Questions
- Target threshold for “unsafe” (default 0.5 or model‑specific)?
- Should NSFW items be completely hidden or shown with a warning?
- Do we need per‑app allow/deny rules?
