import UIKit
import AudioToolbox

/// Haptics on every interaction; short system sounds when sound is on.
enum FX {
    static var soundOn = true

    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        play(1104)
    }

    static func pop() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    static func tick() {
        UISelectionFeedbackGenerator().selectionChanged()
        play(1103)
    }

    static func correct() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.9)
        play(1057)
    }

    static func wrong() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        play(1053)
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        play(1025)
    }

    static func reveal() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private static func play(_ id: SystemSoundID) {
        guard soundOn else { return }
        AudioServicesPlaySystemSound(id)
    }
}
