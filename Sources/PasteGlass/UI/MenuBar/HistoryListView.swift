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
                .buttonStyle(LiquidGlassButtonStyle())
                .tint(.red)
            }
            .padding()
            .background(.clear)

            VStack(spacing: 8) {
                TextField("Search by content, app, or category", text: $searchText)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.3),
                                        Color.white.opacity(0),
                                        Color.white.opacity(0.3)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 8))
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
                    .padding(.leading, 6)
                    .padding(.trailing, 6)
                }
                .mask(
                    LinearGradient(
                        gradient: Gradient(stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black, location: 0.02),
                            .init(color: .black, location: 0.98),
                            .init(color: .clear, location: 1.0)
                        ]),
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            }
            .padding([.horizontal, .bottom])

            ScrollView(showsIndicators: false) {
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
                        .foregroundColor(item.isPinned ? .yellow : .white)
                }
                .buttonStyle(LiquidGlassButtonStyle())

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundColor(.white)
                }
                .buttonStyle(LiquidGlassButtonStyle())
                .tint(.red)
            }
        }
        .padding(12)
        .background(Color.gray.opacity(0.2))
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
        Group {
            if isSelected {
                Button(action: action) {
                    HStack(spacing: 4) {
                        if let icon {
                            Image(systemName: icon)
                        }
                        Text(title)
                    }
                    .font(.caption)
                    .foregroundColor(.white)
                }
                .buttonStyle(LiquidGlassProminentButtonStyle(tint: color))
            } else {
                Button(action: action) {
                    HStack(spacing: 4) {
                        if let icon {
                            Image(systemName: icon)
                        }
                        Text(title)
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                .buttonStyle(LiquidGlassButtonStyle())
            }
        }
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
