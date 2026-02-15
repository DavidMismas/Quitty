import Foundation

extension Array where Element == Double {
    func movingAverage(window: Int) -> [Double?] {
        guard window > 0 else { return map { _ in nil } }
        var output = Array<Double?>(repeating: nil, count: count)
        var runningSum = 0.0

        for index in indices {
            runningSum += self[index]
            if index >= window {
                runningSum -= self[index - window]
            }
            if index >= window - 1 {
                output[index] = runningSum / Double(window)
            }
        }

        return output
    }

    var standardDeviation: Double {
        guard !isEmpty else { return 0 }
        let mean = reduce(0, +) / Double(count)
        let variance = reduce(0) { $0 + pow($1 - mean, 2) } / Double(count)
        return sqrt(variance)
    }
}
