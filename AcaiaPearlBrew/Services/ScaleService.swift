import AcaiaSDK
import Foundation
import Observation

/// Chooses between real Core Bluetooth hardware and AcaiaSDK's built-in simulated scale.
public enum ScaleTransportMode: String, CaseIterable, Identifiable, Sendable {
    case bluetooth = "Bluetooth"
    case simulated = "Simulated"

    public var id: String { rawValue }

    public static var defaultForEnvironment: ScaleTransportMode {
        #if targetEnvironment(simulator)
        return .simulated
        #else
        return .bluetooth
        #endif
    }

    public func localizedName(in locale: Locale) -> String {
        switch self {
        case .bluetooth: return L10n.text("transport.bluetooth", locale: locale)
        case .simulated: return L10n.text("transport.simulated", locale: locale)
        }
    }
}

/// Manages scanning, connecting, telemetry streams, and commands for an Acaia scale using `AcaiaSDK`.
@MainActor
@Observable
public final class ScaleService {
    /// Grams per ounce for normalizing scale readings when a scale is set to ounces.
    public static let gramsPerOunce = 28.349523125

    /// High-responsiveness polling profile tuned for pour-over flow-rate tracking.
    public static let pourOverIntervals = EventIntervals(weight: 0.1, timer: 0.2, battery: 20)

    public private(set) var transportMode: ScaleTransportMode
    public private(set) var isScanning: Bool = false
    public private(set) var discoveredScales: [DiscoveredScale] = []
    public private(set) var connectingScaleID: UUID?
    public private(set) var connectedScaleName: String?
    public private(set) var connectedScaleID: UUID?
    public private(set) var hasScaleTimer: Bool = true

    public private(set) var latestWeight: Weight?
    public private(set) var weightGrams: Double = 0
    public private(set) var isWeightStable: Bool = true
    public private(set) var isOunceMode: Bool = false
    public private(set) var latestTimer: ScaleTimer?
    public private(set) var batteryPercent: Int?
    public private(set) var latestStatus: ScaleStatus?
    public private(set) var errorMessage: String?

    /// Invoked on every incoming weight sample (normalized to grams) with a monotonic reference timestamp.
    @ObservationIgnored public var onWeightReading: (@MainActor (Double, TimeInterval) -> Void)?

    @ObservationIgnored private var central: AcaiaCentral
    @ObservationIgnored private var activeScale: AcaiaScale?
    @ObservationIgnored private var scanTask: Task<Void, Never>?
    @ObservationIgnored private var observationTasks: [Task<Void, Never>] = []

    public init(mode: ScaleTransportMode = .defaultForEnvironment) {
        self.transportMode = mode
        self.central = Self.makeCentral(for: mode)
    }

    public var isConnected: Bool {
        activeScale != nil
    }

    /// Formatted display weight in grams with one decimal place.
    public var formattedWeightGrams: String {
        String(format: "%.1f", weightGrams)
    }

    /// Switches between real Core Bluetooth and AcaiaSDK's simulated scale.
    public func setTransportMode(_ newMode: ScaleTransportMode) async {
        guard newMode != transportMode else { return }
        stopScan()
        await disconnect()
        discoveredScales = []
        errorMessage = nil
        transportMode = newMode
        central = Self.makeCentral(for: newMode)
    }

    /// Starts scanning for nearby Acaia scales (Pearl, Pearl S, Lunar, Onyx, Pyxis, etc.).
    public func startScan() {
        guard !isScanning else { return }
        errorMessage = nil
        discoveredScales = []
        isScanning = true

        let activeCentral = central
        scanTask = Task { [weak self] in
            defer {
                self?.isScanning = false
            }
            do {
                for try await scale in activeCentral.scan() {
                    guard let self else { return }
                    self.upsertDiscoveredScale(scale)
                }
            } catch is CancellationError {
                // Normal scan stop.
            } catch {
                self?.errorMessage = error.localizedDescription
            }
        }
    }

    /// Stops an active Bluetooth scan.
    public func stopScan() {
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
    }

    /// Connects to a discovered Acaia scale and starts streaming live weight, timer, and battery readings.
    public func connect(to discovered: DiscoveredScale) async {
        guard connectingScaleID == nil else { return }
        errorMessage = nil

        if activeScale != nil {
            await disconnect()
        }

        connectingScaleID = discovered.id
        defer { connectingScaleID = nil }

        do {
            let scale = try await central.connect(to: discovered, intervals: Self.pourOverIntervals)
            stopScan()
            activeScale = scale
            connectedScaleID = scale.id
            connectedScaleName = scale.name
            hasScaleTimer = scale.hasTimer
            startObserving(scale)
            try? await scale.requestStatus()
        } catch is CancellationError {
            // Cancelled by user.
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Convenience helper to switch to simulated mode, scan, and connect in one tap.
    public func connectSimulatedScale() async {
        await setTransportMode(.simulated)
        errorMessage = nil
        isScanning = true
        defer { isScanning = false }

        do {
            for try await found in central.scan() {
                upsertDiscoveredScale(found)
                await connect(to: found)
                return
            }
        } catch is CancellationError {
            // Cancelled.
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Disconnects the currently connected scale.
    public func disconnect() async {
        cancelObservations()
        let scale = activeScale
        activeScale = nil
        connectedScaleID = nil
        connectedScaleName = nil
        latestWeight = nil
        latestTimer = nil
        batteryPercent = nil
        latestStatus = nil
        weightGrams = 0
        isWeightStable = true
        isOunceMode = false

        if let scale {
            await scale.disconnect()
        }
    }

    // MARK: - Scale Commands

    /// Zeroes (tares) the connected scale.
    public func tare() async {
        await performCommand { try await $0.tare() }
    }

    /// Starts the scale's built-in timer.
    public func startTimer() async {
        await performCommand { try await $0.startTimer() }
    }

    /// Stops the scale's built-in timer.
    public func stopTimer() async {
        await performCommand { try await $0.stopTimer() }
    }

    /// Resets the scale's built-in timer back to 0:00.
    public func resetTimer() async {
        await performCommand { try await $0.resetTimer() }
    }

    /// Resets the scale timer (if stopped) and starts it cleanly across all Acaia models.
    public func resetAndStartTimer() async {
        await performCommand { scale in
            if scale.hasTimer {
                try await scale.resetTimer()
                try await scale.startTimer()
            }
        }
    }

    /// Requests a fresh status update (battery level and unit).
    public func requestStatus() async {
        await performCommand { try await $0.requestStatus() }
    }

    public func clearError() {
        errorMessage = nil
    }

    // MARK: - Private Helpers

    private static func makeCentral(for mode: ScaleTransportMode) -> AcaiaCentral {
        switch mode {
        case .bluetooth:
            #if canImport(CoreBluetooth)
            return AcaiaCentral()
            #else
            return AcaiaCentral.simulated()
            #endif
        case .simulated:
            return AcaiaCentral.simulated()
        }
    }

    private func upsertDiscoveredScale(_ scale: DiscoveredScale) {
        if let index = discoveredScales.firstIndex(where: { $0.id == scale.id }) {
            discoveredScales[index] = scale
        } else {
            discoveredScales.append(scale)
            // Prioritize Pearl scales and stronger RSSI at the top of the list.
            discoveredScales.sort { lhs, rhs in
                let lhsPearl = lhs.name.uppercased().contains("PEARL")
                let rhsPearl = rhs.name.uppercased().contains("PEARL")
                if lhsPearl != rhsPearl {
                    return lhsPearl
                }
                return (lhs.rssi ?? -999) > (rhs.rssi ?? -999)
            }
        }
    }

    private func startObserving(_ scale: AcaiaScale) {
        cancelObservations()

        let weightTask = Task { [weak self] in
            for await weight in scale.weightUpdates {
                guard let self else { return }
                let grams = weight.unit == .ounces
                    ? weight.doubleValue * Self.gramsPerOunce
                    : weight.doubleValue
                self.latestWeight = weight
                self.weightGrams = grams
                self.isWeightStable = weight.isStable
                self.isOunceMode = (weight.unit == .ounces)
                self.onWeightReading?(grams, Date.timeIntervalSinceReferenceDate)
            }
        }

        let timerTask = Task { [weak self] in
            for await timer in scale.timerUpdates {
                guard let self else { return }
                self.latestTimer = timer
            }
        }

        let batteryTask = Task { [weak self] in
            for await battery in scale.batteryUpdates {
                guard let self else { return }
                self.batteryPercent = battery
            }
        }

        let statusTask = Task { [weak self] in
            for await status in scale.statusUpdates {
                guard let self else { return }
                self.latestStatus = status
                self.batteryPercent = status.batteryPercent
                if let unit = status.unit {
                    self.isOunceMode = (unit == .ounces)
                }
            }
        }

        let connectionTask = Task { [weak self] in
            for await state in scale.connectionStates {
                guard let self else { return }
                if case .disconnected(let reason) = state {
                    self.handleRemoteDisconnect(scaleID: scale.id, scaleName: scale.name, reason: reason)
                }
            }
        }

        observationTasks = [weightTask, timerTask, batteryTask, statusTask, connectionTask]
    }

    private func handleRemoteDisconnect(scaleID: UUID, scaleName: String, reason: DisconnectReason) {
        guard connectedScaleID == scaleID else { return }
        cancelObservations()
        activeScale = nil
        connectedScaleID = nil
        connectedScaleName = nil
        if reason == .connectionLost {
            errorMessage = "Connection to \(scaleName) was lost. Make sure the scale is awake and nearby."
        }
    }

    private func cancelObservations() {
        observationTasks.forEach { $0.cancel() }
        observationTasks.removeAll()
    }

    private func performCommand(_ action: (AcaiaScale) async throws -> Void) async {
        guard let scale = activeScale else {
            errorMessage = "Connect an Acaia scale first."
            return
        }
        do {
            try await action(scale)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
