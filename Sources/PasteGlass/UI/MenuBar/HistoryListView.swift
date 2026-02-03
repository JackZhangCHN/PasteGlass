import SwiftUI
import AppKit

struct HistoryListView: View {
    @ObservedObject var store: HistoryStore
    @Environment(\.openURL) var openURL

    @State private var searchText: String = ""
    @State private var selectedCategory: ClipboardCategory? = nil
    @State private var showClearConfirm: Bool = false
    @FocusState private var searchFocused: Bool

    private var filteredItems: [ClipboardItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.items.filter { item in
            let matchesCategory = selectedCategory == nil || item.category == selectedCategory
            guard matchesCategory else { return false }

            guard query.isEmpty == false else { return true }

            let q = query.lowercased()
            let contentMatch = item.content.lowercased().contains(q)
            let appMatch = item.appName?.lowercased().contains(q) ?? false
            let categoryMatch = item.category.rawValue.lowercased().contains(q)
            return contentMatch || appMatch || categoryMatch
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("PasteGlass")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
                Button(action: {
                    showClearConfirm = true
                }) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(Color.black.opacity(0.1))

            VStack(spacing: 8) {
                TextField("Search by content, app, or category", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .focused($searchFocused)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        FilterChip(
                            title: "All",
                            isSelected: selectedCategory == nil
                        ) { selectedCategory = nil }

                        ForEach(ClipboardCategory.allCases, id: \.self) { category in
                            FilterChip(
                                title: category.rawValue.capitalized,
                                icon: category.icon,
                                color: category.color,
                                isSelected: selectedCategory == category
                            ) {
                                selectedCategory = category
                            }
                        }
                    }
                    .padding(.horizontal, 2)
                }
            }
            .padding([.horizontal, .bottom])

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(filteredItems) { item in
                        HistoryItemRow(
                            item: item,
                            onPinToggle: { store.togglePin(item: item) },
                            onDelete: { store.deleteItem(item) }
                        )
                        .onTapGesture {
                            copyToPasteboard(item)
                            Task {
                                await PasteSimulator.shared.paste(afterHiding: {
                                    NSApp.hide(nil)
                                })
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
        }
        .frame(width: 400, height: 600)
        .glassBackground()
        .onExitCommand {
            NotificationCenter.default.post(name: .closePopover, object: nil)
        }
        .onAppear {
            searchFocused = true
        }
        .overlay(alignment: .topLeading) {
            Button("Close") {
                NotificationCenter.default.post(name: .closePopover, object: nil)
            }
            .keyboardShortcut(.cancelAction)
            .opacity(0.001)
            .frame(width: 1, height: 1)
        }
        .alert("Clear History?", isPresented: $showClearConfirm) {
            Button("Clear", role: .destructive) {
                store.clear()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will remove all clipboard items.")
        }
    }

    private func copyToPasteboard(_ item: ClipboardItem) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        if let relative = item.imagePath {
            let url = imageURL(for: relative)
            if let data = try? Data(contentsOf: url) {
                pasteboard.setData(data, forType: .png)
                return
            }
        }

        pasteboard.setString(item.content, forType: .string)
    }

    private func imageURL(for relativePath: String) -> URL {
        let paths = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let dir = paths[0].appendingPathComponent("PasteGlass")
        let relative = relativePath.replacingOccurrences(of: "images/", with: "")
        return dir.appendingPathComponent("images").appendingPathComponent(relative)
    }
}

struct HistoryItemRow: View {
    let item: ClipboardItem
    let onPinToggle: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            preview

            VStack(alignment: .leading, spacing: 6) {
                if item.imagePath != nil {
                    Text("Image")
                        .font(.system(.body, design: .rounded))
                }

                HStack(spacing: 6) {
                    CategoryChip(category: item.category)
                    if item.isNSFW {
                        Text("NSFW")
                            .font(.caption2)
                            .padding(2)
                            .background(Color.red.opacity(0.2))
                            .cornerRadius(4)
                    }
                }

                Text(item.createdAt, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)

                HStack(spacing: 6) {
                    AppIconView(bundleID: item.appBundleID)
                    if let appName = item.appName {
                        Text(appName)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Spacer()

            VStack(spacing: 8) {
                Button(action: onPinToggle) {
                    Image(systemName: item.isPinned ? "pin.fill" : "pin")
                        .foregroundColor(item.isPinned ? .yellow : .secondary)
                }
                .buttonStyle(.plain)

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(10)
        .contentShape(Rectangle())
    }

    private var preview: some View {
        Group {
            if let relative = item.imagePath, let nsImage = loadImage(relativePath: relative) {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 150, height: 150)
                    .clipped()
                    .cornerRadius(8)
            } else {
                Text(item.content)
                    .lineLimit(7)
                    .font(.system(.callout, design: .rounded))
                    .frame(width: 150, height: 150, alignment: .topLeading)
            }
        }
    }

    private func loadImage(relativePath: String) -> NSImage? {
        let paths = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let dir = paths[0].appendingPathComponent("PasteGlass")
        let relative = relativePath.replacingOccurrences(of: "images/", with: "")
        let url = dir.appendingPathComponent("images").appendingPathComponent(relative)
        return NSImage(contentsOf: url)
    }
}

struct CategoryChip: View {
    let category: ClipboardCategory

    var body: some View {
        Label {
            Text(category.rawValue.capitalized)
        } icon: {
            Image(systemName: category.icon)
        }
        .font(.caption2)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(category.color.opacity(0.15))
        .foregroundColor(category.color)
        .cornerRadius(8)
    }
}

struct FilterChip: View {
    let title: String
    var icon: String? = nil
    var color: Color = .secondary
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon)
                }
                Text(title)
            }
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(isSelected ? color.opacity(0.2) : Color.white.opacity(0.06))
            .foregroundColor(isSelected ? color : .secondary)
            .cornerRadius(10)
        }
        .buttonStyle(.plain)
    }
}

struct AppIconView: View {
    let bundleID: String?

    var body: some View {
        if let icon = appIcon(bundleID: bundleID) {
            Image(nsImage: icon)
                .resizable()
                .frame(width: 14, height: 14)
                .cornerRadius(3)
        } else {
            Image(systemName: "app")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    private func appIcon(bundleID: String?) -> NSImage? {
        guard let bundleID else { return nil }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: 16, height: 16)
        return icon
    }
}
