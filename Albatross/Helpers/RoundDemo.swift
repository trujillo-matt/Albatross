#if DEBUG
import Foundation

/// Ten finished rounds of an 8 handicap golfer, for trying the scorecards, stats and clubhouse with real looking data.
/// Launch the app with `-demo-rounds`. The rounds are added to the signed-out local store once.
enum RoundDemo {
    static let launchArgument = "-demo-rounds"

    private struct Course {
        let name: String
        let pars: [Int]
        let rating: Double
        let slope: Int
    }

    private static let pineValley = Course(
        name: "Pine Valley Muni", pars: [4, 4, 3, 4, 5, 3, 4, 4, 5, 4, 3, 4, 5, 4, 3, 4, 5, 4], rating: 71.2, slope: 128)
    private static let ridgecrest = Course(
        name: "Ridgecrest GC", pars: [4, 5, 4, 3, 4, 4, 3, 5, 4, 4, 4, 3, 5, 4, 4, 3, 4, 5], rating: 70.1, slope: 124)
    private static let oakHollow = Course(
        name: "Oak Hollow CC", pars: [5, 4, 4, 3, 4, 5, 3, 4, 4, 4, 3, 5, 4, 4, 3, 4, 5, 4], rating: 72.0, slope: 131)
    private static let lakeview = Course(
        name: "Lakeview Links", pars: [4, 3, 5, 4, 4, 3, 4, 5, 4, 4, 5, 3, 4, 4, 3, 5, 4, 4], rating: 71.8, slope: 130)

    /// Course, days before today, final score.
    private static let schedule: [(Course, Int, Int)] = [
        (pineValley, 2, 77), (ridgecrest, 8, 79), (pineValley, 15, 81), (oakHollow, 22, 80), (ridgecrest, 31, 82),
        (lakeview, 37, 83), (oakHollow, 44, 82), (pineValley, 53, 85), (lakeview, 60, 87), (ridgecrest, 67, 88),
    ]

    static func makeRounds(now: Date = Date()) -> [Round] {
        schedule.enumerated().map { index, entry in
            let (course, daysAgo, total) = entry
            var generator = Lcg(seed: UInt64(index + 1) &* 7919)
            let scores = holeScores(pars: course.pars, total: total, using: &generator)
            let putts = zip(scores, course.pars).map { score, par in
                score < par ? 1 : (score == par ? [1, 2, 2][generator.next(3)] : [2, 2, 3][generator.next(3)])
            }
            return Round(
                courseName: course.name,
                date: Calendar.current.date(byAdding: .day, value: -daysAgo, to: now) ?? now,
                scores: scores.map { Optional($0) },
                status: .completed,
                coursePars: course.pars,
                courseRating: course.rating,
                slopeRating: course.slope,
                putts: putts.map { Optional($0) })
        }
    }

    /// Starts from par, adds a birdie or two, then bogeys and the odd double until the total is right.
    private static func holeScores(pars: [Int], total: Int, using generator: inout Lcg) -> [Int] {
        var scores = pars
        for _ in 0..<(1 + generator.next(2)) { scores[generator.next(18)] -= 1 }
        var guardCount = 0
        while scores.reduce(0, +) < total && guardCount < 500 {
            let hole = generator.next(18)
            if scores[hole] < pars[hole] + 2 { scores[hole] += 1 }
            guardCount += 1
        }
        return scores
    }

    /// A small repeatable random source, so the same rounds appear on every launch.
    private struct Lcg {
        var state: UInt64
        init(seed: UInt64) { state = seed }
        mutating func next(_ bound: Int) -> Int {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Int((state >> 33) % UInt64(bound))
        }
    }
}
#endif
