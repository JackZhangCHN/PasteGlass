import Cocoa
import Carbon

@MainActor
class HotkeyManager: ObservableObject {
    var onTrigger: (() -> Void)?
    
    private var eventHandler: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?
    
    init() {}
    
    func registerRequest() {
        let vKeyCode: UInt32 = 0x09
        let modifiers: UInt32 = UInt32(cmdKey | optionKey)
        
        var hotKeyID = EventHotKeyID()
        hotKeyID.signature = OSType(1752460081)
        hotKeyID.id = 1
        
        let status = RegisterEventHotKey(vKeyCode,
                                         modifiers,
                                         hotKeyID,
                                         GetApplicationEventTarget(),
                                         0,
                                         &hotKeyRef)
        
        if status != noErr {
            print("Failed to register hotkey: \(status)")
            return
        }
        
        var eventType = EventTypeSpec()
        eventType.eventClass = OSType(kEventClassKeyboard)
        eventType.eventKind = OSType(kEventHotKeyPressed)
        
        InstallEventHandler(GetApplicationEventTarget(), { (_, _, _) -> OSStatus in
            Task { @MainActor in
                HotkeyManager.shared?.trigger()
            }
            return noErr
        }, 1, &eventType, nil, &eventHandler)
        
        HotkeyManager.shared = self
    }
    
    func trigger() {
        onTrigger?()
    }
    
    static var shared: HotkeyManager?
}
