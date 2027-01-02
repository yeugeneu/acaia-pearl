import Foundation
import Testing
@testable import AcaiaPearlBrew

@Suite("RatioCalculator")
struct RatioCalculatorTests {
    @Test("Computes water weight from dose and ratio")
    func waterFromDoseAndRatio() {
        #expect(RatioCalculator.waterGrams(forDose: 15, ratio: 16.7) == 251)
        #expect(RatioCalculator.waterGrams(forDose: 20, ratio: 15.0) == 300)
        #expect(RatioCalculator.waterGrams(forDose: 18, ratio: 16.0) == 288)
    }

    @Test("Computes coffee dose rounded to 0.5g from target water")
    func doseFromWaterAndRatio() {
        #expect(RatioCalculator.doseGrams(forWater: 300, ratio: 15.0) == 20.0)
        #expect(RatioCalculator.doseGrams(forWater: 250, ratio: 16.7) == 15.0)
    }

    @Test("Auto-scaled stages sum exactly to target water weight")
    func scaledStagesMatchTotalWaterExactly() {
        for recipe in BuiltInRecipes.all {
            for dose in [12.0, 15.0, 22.5, 30.0] {
                for ratio in [15.0, 16.0, 16.7, 17.5] {
                    let expectedTotal = RatioCalculator.waterGrams(forDose: dose, ratio: ratio)
                    let stages = recipe.scaledStages(doseGrams: dose, ratio: ratio)
                    let summed = stages.reduce(0.0) { $0 + $1.stageWaterGrams }
                    let finalTarget = stages.last?.cumulativeTargetGrams ?? 0

                    #expect(summed == expectedTotal)
                    #expect(finalTarget == expectedTotal)
                }
            }
        }
    }

    @Test("Stage timestamps are contiguous from 0 to total recipe duration")
    func stageTimestampsAreContiguous() {
        let stages = BuiltInRecipes.hoffmannV60.scaledStages(doseGrams: 15, ratio: 16.7)
        #expect(stages.first?.startTimeSeconds == 0)
        for index in 1..<stages.count {
            #expect(stages[index].startTimeSeconds == stages[index - 1].endTimeSeconds)
        }
        #expect(stages.last?.endTimeSeconds == BuiltInRecipes.hoffmannV60.totalDurationSeconds)
    }
}
