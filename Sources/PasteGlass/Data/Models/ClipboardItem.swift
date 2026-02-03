import Foundation

struct ClipboardItem: Codable, Identifiable, Hashable {
    var id: UUID
    var createdAt: Date
    var content: String
    var contentType: String
    var dataHash: String
    var appBundleID: String?
    var appName: String?
    var imagePath: String?
    var isPinned: Bool
    var isNSFW: Bool

    init(
        content: String,
        contentType: String,
        dataHash: String,
        appBundleID: String? = nil,
        appName: String? = nil,
        imagePath: String? = nil,
        isPinned: Bool = false
    ) {
        self.id = UUID()
        self.createdAt = Date()
        self.content = content
        self.contentType = contentType
        self.dataHash = dataHash
        self.appBundleID = appBundleID
        self.appName = appName
        self.imagePath = imagePath
        self.isPinned = isPinned
        self.isNSFW = false
    }
}
