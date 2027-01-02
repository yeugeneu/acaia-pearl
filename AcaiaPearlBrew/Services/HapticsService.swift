import Foundation
#if canImport(UIKit)
import UIKit
#endif
#if canImport(AVFoundation)
import AVFoundation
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
            generator.impactOccurred(intensity: 0.8)

        case .stageTargetReached:
            // Distinct double confirmation: success notification + tactile pulse so you feel it even while pouring.
            let notification = UINotificationFeedbackGenerator()
            notification.prepare()
            notification.notificationOccurred(.success)
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(140))
                let impact = UIImpactFeedbackGenerator(style: .heavy)
                impact.prepare()
                impact.impactOccurred(intensity: 0.85)
            }

        case .nextStageCountdown:
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.prepare()
            generator.impactOccurred(intensity: 0.65)

        case .stageStarted:
            let generator = UIImpactFeedbackGenerator(style: .rigid)
            generator.prepare()
            generator.impactOccurred(intensity: 0.95)

        case .brewCompleted:
            let notification = UINotificationFeedbackGenerator()
            notification.prepare()
            notification.notificationOccurred(.success)
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(180))
                let second = UINotificationFeedbackGenerator()
                second.prepare()
                second.notificationOccurred(.success)
            }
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

/// Synthesizes and plays gentle, warm bell chimes for pour-over milestones without interrupting background music.
@MainActor
public final class SoundFeedbackService {
    #if canImport(AVFoundation)
    private var activePlayer: AVAudioPlayer?
    private var audioSessionConfigured = false

    // Lazily cached in-memory WAV chimes
    private lazy var targetReachedChime: Data = Self.makeChimeWAV(notes: [
        (frequency: 587.33, start: 0.00, duration: 0.24, volume: 0.36), // D5
        (frequency: 880.00, start: 0.11, duration: 0.36, volume: 0.42), // A5
    ])

    private lazy var approachingTick: Data = Self.makeChimeWAV(notes: [
        (frequency: 440.00, start: 0.00, duration: 0.12, volume: 0.20), // A4
    ])

    private lazy var stageStartedPing: Data = Self.makeChimeWAV(notes: [
        (frequency: 659.25, start: 0.00, duration: 0.22, volume: 0.28), // E5
    ])

    private lazy var countdownTick: Data = Self.makeChimeWAV(notes: [
        (frequency: 523.25, start: 0.00, duration: 0.08, volume: 0.16), // C5
    ])

    private lazy var brewCompletedChord: Data = Self.makeChimeWAV(notes: [
        (frequency: 523.25, start: 0.00, duration: 0.40, volume: 0.30), // C5
        (frequency: 659.25, start: 0.12, duration: 0.42, volume: 0.32), // E5
        (frequency: 783.99, start: 0.24, duration: 0.50, volume: 0.38), // G5
    ])
    #endif

    public init() {}

    public func play(_ cue: BrewCue, enabled: Bool) {
        guard enabled else { return }
        #if canImport(AVFoundation)
        let data: Data
        switch cue {
        case .autoStarted, .stageStarted:
            data = stageStartedPing
        case .approachingStageTarget:
            data = approachingTick
        case .stageTargetReached:
            data = targetReachedChime
        case .nextStageCountdown:
            data = countdownTick
        case .brewCompleted:
            data = brewCompletedChord
        }
        playWAV(data)
        #endif
    }

    #if canImport(AVFoundation)
    private func playWAV(_ data: Data) {
        if !audioSessionConfigured {
            #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.ambient, options: [.mixWithOthers])
            try? session.setActive(true)
            #endif
            audioSessionConfigured = true
        }
        do {
            let player = try AVAudioPlayer(data: data)
            player.prepareToPlay()
            player.play()
            activePlayer = player
        } catch {
            // Audio playback is non-critical; ignore silently if unavailable.
        }
    }

    /// Generates a warm soft-bell 16-bit mono PCM WAV in memory.
    private static func makeChimeWAV(
        notes: [(frequency: Double, start: Double, duration: Double, volume: Double)]
    ) -> Data {
        let sampleRate = 44_100
        let totalSeconds = notes.map { $0.start + $0.duration }.max() ?? 0.3
        let sampleCount = Int(Double(sampleRate) * (totalSeconds + 0.02))
        var samples = [Int16](repeating: 0, count: sampleCount)

        for i in 0..<sampleCount {
            let t = Double(i) / Double(sampleRate)
            var mixed = 0.0

            for note in notes {
                let localT = t - note.start
                guard localT >= 0 && localT <= note.duration else { continue }
                // Soft attack (6 ms) + warm exponential bell decay
                let attack = min(1.0, localT / 0.006)
                let decay = exp(-localT * (5.5 / max(0.08, note.duration)))
                let envelope = attack * decay
                // Fundamental + subtle warm second harmonic
                let phase = 2.0 * Double.pi * note.frequency * localT
                let wave = sin(phase) + 0.22 * sin(phase * 2.0) * exp(-localT * 10.0)
                mixed += wave * envelope * note.volume
            }

            let clamped = max(-0.95, min(0.95, mixed))
            samples[i] = Int16(clamped * Double(Int16.max))
        }

        let dataSize = UInt32(sampleCount * 2)
        let riffSize = UInt32(36) + dataSize
        var wav = Data(capacity: Int(44 + dataSize))

        wav.append(contentsOf: "RIFF".utf8)
        appendLE(riffSize, to: &wav)
        wav.append(contentsOf: "WAVE".utf8)
        wav.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16), to: &wav)             // PCM chunk size
        appendLE(UInt16(1), to: &wav)              // Audio format = PCM
        appendLE(UInt16(1), to: &wav)              // Mono
        appendLE(UInt32(sampleRate), to: &wav)     // Sample rate
        appendLE(UInt32(sampleRate * 2), to: &wav) // Byte rate
        appendLE(UInt16(2), to: &wav)              // Block align
        appendLE(UInt16(16), to: &wav)             // Bits per sample
        wav.append(contentsOf: "data".utf8)
        appendLE(dataSize, to: &wav)

        for sample in samples {
            appendLE(sample, to: &wav)
        }
        return wav
    }

    private static func appendLE<T: FixedWidthInteger>(_ value: T, to data: inout Data) {
        var little = value.littleEndian
        withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
    }
    #endif
}
