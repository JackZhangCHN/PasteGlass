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
        var newItem = item
        newItem.category = resolvedCategory(for: item)

        let duplicates = items.filter { $0.dataHash == newItem.dataHash }
        items.removeAll { $0.dataHash == newItem.dataHash }
        duplicates.forEach { deleteImageIfNeeded(for: $0) }

        items.insert(newItem, at: 0)
        sortItems()
        trimIfNeeded(max: 50)
        save()
    }

    func togglePin(item: ClipboardItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].isPinned.toggle()
        sortItems()
        save()
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        if let decoded = try? JSONDecoder().decode([ClipboardItem].self, from: data) {
            self.items = decoded
            sortItems()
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

    func deleteItem(_ item: ClipboardItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        let removed = items.remove(at: index)
        deleteImageIfNeeded(for: removed)
        save()
    }

    private func sortItems() {
        items.sort {
            ($0.isPinned && !$1.isPinned) ||
            ($0.isPinned == $1.isPinned && $0.createdAt > $1.createdAt)
        }
    }

    private func trimIfNeeded(max: Int) {
        guard items.count > max else { return }
        let removed = items.suffix(from: max)
        removed.forEach { deleteImageIfNeeded(for: $0) }
        items = Array(items.prefix(max))
    }

    private func resolvedCategory(for item: ClipboardItem) -> ClipboardCategory {
        if item.imagePath != nil { return .image }
        return ContentClassifier.classify(text: item.content)
    }

    private func deleteImageIfNeeded(for item: ClipboardItem) {
        guard let relativePath = item.imagePath else { return }
        let relative = relativePath.replacingOccurrences(of: "images/", with: "")
        let url = imagesDirectoryURL.appendingPathComponent(relative)
        try? FileManager.default.removeItem(at: url)
    }
}
