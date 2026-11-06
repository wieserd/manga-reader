import Foundation
import AppKit
import Carbon.HIToolbox

@MainActor
public final class GlobalHotkeyManager: ObservableObject {
    public static let shared = GlobalHotkeyManager()

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    @Published public var isEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: "globalHotkeyEnabled")
            if isEnabled {
                register()
            } else {
                unregister()
            }
        }
    }

    public init() {
        if UserDefaults.standard.object(forKey: "globalHotkeyEnabled") != nil {
            self.isEnabled = UserDefaults.standard.bool(forKey: "globalHotkeyEnabled")
        } else {
            self.isEnabled = true
        }
    }

    public func setup() {
        if isEnabled {
            register()
        }
    }

    public func setEnabled(_ enabled: Bool) {
        self.isEnabled = enabled
    }

    public func register(
        keyCode: UInt32 = UInt32(kVK_ANSI_M),
        modifiers: UInt32 = UInt32(optionKey | shiftKey)
    ) {
        unregister()

        let gMyHotKeyID = EventHotKeyID(signature: OSType(0x4D424152), id: 1) // 'MBAR', 1
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))

        let handler: EventHandlerUPP = { _, event, _ in
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )
            if status == noErr && hotKeyID.signature == OSType(0x4D424152) {
                Task { @MainActor in
                    GlobalHotkeyManager.shared.triggerAction()
                }
            }
            return noErr
        }

        InstallEventHandler(GetApplicationEventTarget(), handler, 1, &eventType, nil, &eventHandler)
        RegisterEventHotKey(keyCode, modifiers, gMyHotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    public func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
        if let handler = eventHandler {
            RemoveEventHandler(handler)
            eventHandler = nil
        }
    }

    public func triggerAction() {
        WindowManager.shared.toggleMenuBarExtra()
    }
}
