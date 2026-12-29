import Foundation

/// A timestamped scale weight sample in grams.
public struct WeightSample: Equatable, Sendable {
    public let timestamp: TimeInterval
    public let grams: Double

    public init(timestamp: TimeInterval, grams: Double) {
        self.timestamp = timestamp
        self.grams = grams
    }
}

/// Computes a smooth, responsive pour flow rate (grams per second) using least-squares linear
/// regression over a short sliding time window.
public struct FlowRateEstimator: Sendable {
    /// Duration of the rolling window used for slope calculation, in seconds.
    public let windowSeconds: TimeInterval

    /// Minimum time span between oldest and newest sample before reporting a non-zero flow rate.
    public let minimumSpanSeconds: TimeInterval

    /// Noise floor below which micro-fluctuations are reported as `0.0 g/s`.
    public let deadbandGramsPerSecond: Double

    private var samples: [WeightSample] = []

    public init(
        windowSeconds: TimeInterval = 1.2,
        minimumSpanSeconds: TimeInterval = 0.25,
        deadbandGramsPerSecond: Double = 0.2
    ) {
        self.windowSeconds = windowSeconds
        self.minimumSpanSeconds = minimumSpanSeconds
        self.deadbandGramsPerSecond = deadbandGramsPerSecond
    }

    /// Clears all buffered samples (for example after a tare or brew reset).
    public mutating func reset() {
        samples.removeAll(keepingCapacity: true)
    }

    /// Appends a new reading and returns the smoothed flow rate in grams per second (>= 0).
    @discardableResult
    public mutating func record(grams: Double, at timestamp: TimeInterval) -> Double {
        if let last = samples.last, timestamp <= last.timestamp {
            samples[samples.count - 1] = WeightSample(timestamp: timestamp, grams: grams)
        } else {
            samples.append(WeightSample(timestamp: timestamp, grams: grams))
        }

        let cutoff = timestamp - windowSeconds
        while let first = samples.first, first.timestamp < cutoff {
            samples.removeFirst()
        }

        return currentFlowRate
    }

    /// The current smoothed flow rate in g/s, clamped to non-negative pour rates.
    public var currentFlowRate: Double {
        guard samples.count >= 2,
              let first = samples.first,
              let last = samples.last,
              (last.timestamp - first.timestamp) >= minimumSpanSeconds else {
            return 0
        }

        // Ordinary least squares slope of weight vs. time (shifted to first.timestamp for numerical stability).
        let n = Double(samples.count)
        let t0 = first.timestamp
        var sumT = 0.0
        var sumW = 0.0
        var sumTT = 0.0
        var sumTW = 0.0

        for sample in samples {
            let t = sample.timestamp - t0
            let w = sample.grams
            sumT += t
            sumW += w
            sumTT += t * t
            sumTW += t * w
        }

        let denominator = (n * sumTT) - (sumT * sumT)
        guard denominator > 1e-6 else { return 0 }

        let slope = ((n * sumTW) - (sumT * sumW)) / denominator
        if slope < deadbandGramsPerSecond {
            return 0
        }
        return slope
    }
}
