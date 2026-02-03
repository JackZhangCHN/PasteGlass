import SwiftUI

struct HistoryListView: View {
    @ObservedObject var store: HistoryStore
    @Environment(\.openURL) var openURL

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("PasteGlass")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
                Button(action: {
                    store.clear()
                }) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(Color.black.opacity(0.1))

            ScrollView {
                LazyVStack(spacing: 1) {
                    ForEach(store.items) { item in
                        HistoryItemRow(item: item)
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
            }
        }
        .frame(width: 350, height: 500)
        .glassBackground()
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

    var body: some View {
        HStack(spacing: 10) {
            if let relative = item.imagePath, let nsImage = loadImage(relativePath: relative) {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 44, height: 44)
                    .clipped()
                    .cornerRadius(6)
            } else {
                Text(item.content)
                    .lineLimit(1)
                    .font(.system(.body, design: .rounded))
            }

            VStack(alignment: .leading, spacing: 4) {
                if item.imagePath != nil {
                    Text("Image")
                        .font(.system(.body, design: .rounded))
                } else {
                    Text(item.content)
                        .lineLimit(1)
                        .font(.system(.body, design: .rounded))
                }

                HStack(spacing: 6) {
                    if let appName = item.appName {
                        Text(appName)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    if item.isNSFW {
                        Text("NSFW")
                            .font(.caption2)
                            .padding(2)
                            .background(Color.red.opacity(0.2))
                            .cornerRadius(4)
                    }

                    Text(item.createdAt, style: .time)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.05))
        .contentShape(Rectangle())
    }

    private func loadImage(relativePath: String) -> NSImage? {
        let paths = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let dir = paths[0].appendingPathComponent("PasteGlass")
        let relative = relativePath.replacingOccurrences(of: "images/", with: "")
        let url = dir.appendingPathComponent("images").appendingPathComponent(relative)
        return NSImage(contentsOf: url)
    }
}
