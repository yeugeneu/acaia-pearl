import Foundation
import Testing
@testable import AcaiaPearlBrew

@Suite("FlowRateEstimator")
struct FlowRateEstimatorTests {
    @Test("Estimates steady 5 g/s pour accurately")
    func steadyPourRate() {
        var estimator = FlowRateEstimator(windowSeconds: 1.0, minimumSpanSeconds: 0.25)
        var rate = 0.0
        for step in 0...10 {
            let t = Double(step) * 0.1
            rate = estimator.record(grams: t * 5.0, at: t)
        }
        #expect(abs(rate - 5.0) < 0.05)
    }

    @Test("Returns 0 g/s when weight is holding steady or dropping")
    func steadyAndNegativeRatesClampToZero() {
        var estimator = FlowRateEstimator()
        for step in 0...10 {
            let t = Double(step) * 0.1
            estimator.record(grams: 100.0, at: t)
        }
        #expect(estimator.currentFlowRate == 0)

        estimator.reset()
        for step in 0...10 {
            let t = Double(step) * 0.1
            estimator.record(grams: 100.0 - t * 10.0, at: t)
        }
        #expect(estimator.currentFlowRate == 0)
    }
}
