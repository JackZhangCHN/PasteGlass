import XCTest
@testable import PasteGlass

final class PasteGlassTests: XCTestCase {
    func testClipboardItemInitialization() {
        let item = ClipboardItem(content: "Hello World", contentType: "public.utf8-plain-text")
        XCTAssertEqual(item.content, "Hello World")
        XCTAssertEqual(item.contentType, "public.utf8-plain-text")
        XCTAssertFalse(item.isPinned)
        XCTAssertFalse(item.isNSFW)
        XCTAssertNotNil(item.id)
    }
    
    @MainActor
    func testHistoryStore() {
        let store = HistoryStore()
        store.clear()
        
        let item1 = ClipboardItem(content: "Test 1", contentType: "text")
        let item2 = ClipboardItem(content: "Test 2", contentType: "text")
        
        store.addItem(item1)
        store.addItem(item2)
        
        XCTAssertEqual(store.items.count, 2)
        XCTAssertEqual(store.items.first?.content, "Test 2")
        
        let item3 = ClipboardItem(content: "Test 1", contentType: "text")
        store.addItem(item3)
        
        XCTAssertEqual(store.items.count, 2)
        XCTAssertEqual(store.items.first?.content, "Test 1")
    }
}
