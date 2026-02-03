import Cocoa

@MainActor
final class PasteSimulator {
    static let shared = PasteSimulator()

    func paste(afterHiding: () -> Void) async {
        afterHiding()
        
        try? await Task.sleep(nanoseconds: 200 * 1_000_000)

        let src = CGEventSource(stateID: .combinedSessionState)
        let vKey: CGKeyCode = 9

        let keyDown = CGEvent(keyboardEventSource: src, virtualKey: vKey, keyDown: true)
        keyDown?.flags = .maskCommand

        let keyUp = CGEvent(keyboardEventSource: src, virtualKey: vKey, keyDown: false)
        keyUp?.flags = .maskCommand

        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }
}
