import Foundation

enum ContentClassifier {
    static func classify(text: String) -> ClipboardCategory {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return .text }

        if isColorHex(trimmed) { return .color }
        if isEmail(trimmed) { return .email }
        if isLink(trimmed) { return .link }
        if isJSON(trimmed) { return .json }
        if isSQL(trimmed) { return .sql }
        if isCommand(trimmed) { return .command }
        if isCode(trimmed) { return .code }

        return .text
    }

    private static func isColorHex(_ text: String) -> Bool {
        let pattern = "^#([A-Fa-f0-9]{6}|[A-Fa-f0-9]{3})$"
        return matches(text, pattern: pattern, options: [])
    }

    private static func isEmail(_ text: String) -> Bool {
        let pattern = "^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$"
        return matches(text, pattern: pattern, options: [.caseInsensitive])
    }

    private static func isLink(_ text: String) -> Bool {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return false
        }
        let range = NSRange(location: 0, length: text.utf16.count)
        if let match = detector.firstMatch(in: text, options: [], range: range) {
            return match.range.length == range.length
        }
        return false
    }

    private static func isJSON(_ text: String) -> Bool {
        guard text.first == "{" || text.first == "[" else { return false }
        guard let data = text.data(using: .utf8) else { return false }
        return (try? JSONSerialization.jsonObject(with: data, options: [])) != nil
    }

    private static func isSQL(_ text: String) -> Bool {
        let pattern = "^(select|insert|update|delete|with|create|drop|alter)\\b"
        return matches(text, pattern: pattern, options: [.caseInsensitive])
    }

    private static func isCommand(_ text: String) -> Bool {
        let pattern = "^(\\$\\s+|sudo\\b|brew\\b|git\\b|npm\\b|yarn\\b|pnpm\\b|curl\\b|chmod\\b|chown\\b|cd\\b|ls\\b|cat\\b|mkdir\\b|rm\\b|cp\\b|mv\\b|code\\b)"
        return matches(text, pattern: pattern, options: [.caseInsensitive])
    }

    private static func isCode(_ text: String) -> Bool {
        let tokens = ["func ", "class ", "struct ", "enum ", "import ", "let ", "var ", "def ", "public ", "private "]
        if tokens.contains(where: { text.contains($0) }) { return true }
        if text.contains("{") && text.contains("}") { return true }
        if text.contains(";") && text.contains("=") { return true }
        return false
    }

    private static func matches(_ text: String, pattern: String, options: NSRegularExpression.Options) -> Bool {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else { return false }
        let range = NSRange(location: 0, length: text.utf16.count)
        return regex.firstMatch(in: text, options: [], range: range) != nil
    }
}
