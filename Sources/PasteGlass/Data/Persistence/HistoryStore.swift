import Foundation

@MainActor
class HistoryStore: ObservableObject {
    @Published var items: [ClipboardItem] = []

    private let fileURL: URL
    private let imagesDirectoryURL: URL

    init() {
        let paths = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let dir = paths[0].appendingPathComponent("PasteGlass")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let imagesDir = dir.appendingPathComponent("images")
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)

        self.fileURL = dir.appendingPathComponent("history.json")
        self.imagesDirectoryURL = imagesDir
        load()
    }

    func addItem(_ item: ClipboardItem) {
        let duplicates = items.filter { $0.dataHash == item.dataHash }
        items.removeAll { $0.dataHash == item.dataHash }
        duplicates.forEach { deleteImageIfNeeded(for: $0) }

        items.insert(item, at: 0)
        trimIfNeeded(max: 50)
        save()
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        if let decoded = try? JSONDecoder().decode([ClipboardItem].self, from: data) {
            self.items = decoded
        }
    }

    func save() {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: fileURL)
        }
    }

    func clear() {
        items.forEach { deleteImageIfNeeded(for: $0) }
        items.removeAll()
        save()
    }

    private func trimIfNeeded(max: Int) {
        guard items.count > max else { return }
        let removed = items.suffix(from: max)
        removed.forEach { deleteImageIfNeeded(for: $0) }
        items = Array(items.prefix(max))
    }

    private func deleteImageIfNeeded(for item: ClipboardItem) {
        guard let relativePath = item.imagePath else { return }
        let relative = relativePath.replacingOccurrences(of: "images/", with: "")
        let url = imagesDirectoryURL.appendingPathComponent(relative)
        try? FileManager.default.removeItem(at: url)
    }
}
