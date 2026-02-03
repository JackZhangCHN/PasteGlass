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
    var category: ClipboardCategory
    var isPinned: Bool
    var isNSFW: Bool

    init(
        content: String,
        contentType: String,
        dataHash: String,
        appBundleID: String? = nil,
        appName: String? = nil,
        imagePath: String? = nil,
        category: ClipboardCategory = .text,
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
        self.category = category
        self.isPinned = isPinned
        self.isNSFW = false
    }

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt
        case content
        case contentType
        case dataHash
        case appBundleID
        case appName
        case imagePath
        case category
        case isPinned
        case isNSFW
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        content = try container.decode(String.self, forKey: .content)
        contentType = try container.decode(String.self, forKey: .contentType)
        dataHash = try container.decode(String.self, forKey: .dataHash)
        appBundleID = try container.decodeIfPresent(String.self, forKey: .appBundleID)
        appName = try container.decodeIfPresent(String.self, forKey: .appName)
        imagePath = try container.decodeIfPresent(String.self, forKey: .imagePath)
        category = try container.decodeIfPresent(ClipboardCategory.self, forKey: .category) ?? .text
        isPinned = try container.decodeIfPresent(Bool.self, forKey: .isPinned) ?? false
        isNSFW = try container.decodeIfPresent(Bool.self, forKey: .isNSFW) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(content, forKey: .content)
        try container.encode(contentType, forKey: .contentType)
        try container.encode(dataHash, forKey: .dataHash)
        try container.encodeIfPresent(appBundleID, forKey: .appBundleID)
        try container.encodeIfPresent(appName, forKey: .appName)
        try container.encodeIfPresent(imagePath, forKey: .imagePath)
        try container.encode(category, forKey: .category)
        try container.encode(isPinned, forKey: .isPinned)
        try container.encode(isNSFW, forKey: .isNSFW)
    }
}
