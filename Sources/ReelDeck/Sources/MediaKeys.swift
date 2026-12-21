import AppKit
import ApplicationServices

/// Simula i tasti multimediali della tastiera, che macOS invia all'app che sta suonando.
enum MediaKeys {
    static let play: Int32 = 16      // NX_KEYTYPE_PLAY
    static let next: Int32 = 17      // NX_KEYTYPE_NEXT
    static let previous: Int32 = 18  // NX_KEYTYPE_PREVIOUS
    static let fast: Int32 = 19      // NX_KEYTYPE_FAST
    static let rewind: Int32 = 20    // NX_KEYTYPE_REWIND

    /// Inviare tasti ad altre app richiede il permesso Accessibilità.
    static var isAllowed: Bool { AXIsProcessTrusted() }

    /// Mostra la richiesta di sistema per il permesso Accessibilità.
    static func requestPermission() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    static func send(_ key: Int32) {
        post(key, down: true)
        post(key, down: false)
    }

    private static func post(_ key: Int32, down: Bool) {
        let state: Int32 = down ? 0xA : 0xB
        let event = NSEvent.otherEvent(
            with: .systemDefined,
            location: .zero,
            modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(state) << 8),
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: Int((key << 16) | (state << 8)),
            data2: -1
        )
        event?.cgEvent?.post(tap: .cghidEventTap)
    }
}
