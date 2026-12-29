import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// Delivers distinct tactile cues for pour-over milestones so the barista does not have to stare at the phone.
@MainActor
public final class HapticsService {
    public init() {}

    public func play(_ cue: BrewCue, enabled: Bool) {
        guard enabled else { return }
        #if canImport(UIKit)
        switch cue {
        case .autoStarted:
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.prepare()
            generator.impactOccurred()

        case .approachingStageTarget:
            let generator = UIImpactFeedbackGenerator(style: .soft)
            generator.prepare()
            generator.impactOccurred(intensity: 0.75)

        case .stageTargetReached:
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(.success)

        case .nextStageCountdown:
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.prepare()
            generator.impactOccurred(intensity: 0.65)

        case .stageStarted:
            let generator = UIImpactFeedbackGenerator(style: .rigid)
            generator.prepare()
            generator.impactOccurred(intensity: 0.95)

        case .brewCompleted:
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(.success)
        }
        #endif
    }

    public func playTap(enabled: Bool) {
        guard enabled else { return }
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        #endif
    }
}
