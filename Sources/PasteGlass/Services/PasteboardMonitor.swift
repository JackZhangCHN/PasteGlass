import Cocoa
import Combine
import CryptoKit

@MainActor
class PasteboardMonitor: ObservableObject {
    private var timer: Timer?
    private let pasteboard = NSPasteboard.general
    private var lastChangeCount: Int

    var historyStore: HistoryStore?

    init() {
        self.lastChangeCount = pasteboard.changeCount
    }

    func startMonitoring(store: HistoryStore) {
        self.historyStore = store
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkForChanges()
            }
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    private func checkForChanges() {
        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount

        let frontApp = NSWorkspace.shared.frontmostApplication
        let appName = frontApp?.localizedName
        let appBundleID = frontApp?.bundleIdentifier

        if let pngData = pasteboard.data(forType: .png) {
            saveImageItem(pngData: pngData, appName: appName, appBundleID: appBundleID)
            return
        }

        if let tiffData = pasteboard.data(forType: .tiff),
           let pngData = convertTiffToPNG(tiffData) {
            saveImageItem(pngData: pngData, appName: appName, appBundleID: appBundleID)
            return
        }

        if let str = pasteboard.string(forType: .string) {
            saveTextItem(content: str, appName: appName, appBundleID: appBundleID)
        }
    }

    private func saveTextItem(content: String, appName: String?, appBundleID: String?) {
        let hash = sha256Hex(content.data(using: .utf8) ?? Data())
        let item = ClipboardItem(
            content: content,
            contentType: "public.utf8-plain-text",
            dataHash: hash,
            appBundleID: appBundleID,
            appName: appName,
            imagePath: nil
        )
        Task { @MainActor in
            historyStore?.addItem(item)
        }
    }

    private func saveImageItem(pngData: Data, appName: String?, appBundleID: String?) {
        guard let store = historyStore else { return }
        let hash = sha256Hex(pngData)
        let filename = "\(UUID().uuidString).png"
        let relativePath = "images/\(filename)"
        let url = storeImagesDirectoryURL().appendingPathComponent(filename)

        do {
            try pngData.write(to: url)
        } catch {
            return
        }

        let item = ClipboardItem(
            content: "Image",
            contentType: "public.png",
            dataHash: hash,
            appBundleID: appBundleID,
            appName: appName,
            imagePath: relativePath
        )

        Task { @MainActor in
            store.addItem(item)
        }
    }

    private func storeImagesDirectoryURL() -> URL {
        let paths = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let dir = paths[0].appendingPathComponent("PasteGlass")
        let imagesDir = dir.appendingPathComponent("images")
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
        return imagesDir
    }

    private func convertTiffToPNG(_ data: Data) -> Data? {
        guard let image = NSImage(data: data) else { return nil }
        guard let tiff = image.tiffRepresentation else { return nil }
        guard let bitmap = NSBitmapImageRep(data: tiff) else { return nil }
        return bitmap.representation(using: .png, properties: [:])
    }

    private func sha256Hex(_ data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
