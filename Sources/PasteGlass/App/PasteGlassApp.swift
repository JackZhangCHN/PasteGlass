import SwiftUI
import SwiftData
import Carbon

@main
struct PasteGlassApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBarItem: NSStatusItem!
    var popover: NSPopover!
    var historyStore: HistoryStore!
    var monitor: PasteboardMonitor!
    var hotkeyManager: HotkeyManager!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        historyStore = HistoryStore()
        monitor = PasteboardMonitor()
        hotkeyManager = HotkeyManager()
        
        monitor.startMonitoring(store: historyStore)
        
        hotkeyManager.registerRequest()
        hotkeyManager.onTrigger = { [weak self] in
            Task { @MainActor in
                self?.togglePopover(nil)
            }
        }
        
        let contentView = HistoryListView(store: historyStore)
        
        popover = NSPopover()
        popover.contentSize = NSSize(width: 350, height: 500)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: contentView)
        
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusBarItem.button {
            button.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "PasteGlass")
            button.action = #selector(togglePopover(_:))
        }
    }
    
    @MainActor
    @objc func togglePopover(_ sender: AnyObject?) {
        if let button = statusBarItem.button {
            if popover.isShown {
                popover.performClose(nil)
            } else {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                NSApp.activate(ignoringOtherApps: true)
                popover.contentViewController?.view.window?.makeKey()
            }
        }
    }
}
