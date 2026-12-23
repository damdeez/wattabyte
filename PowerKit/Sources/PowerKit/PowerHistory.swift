import Foundation

/// A rolling window of recent power readings, ready to plot.
public struct PowerHistory: Equatable, Sendable {
    public struct Sample: Identifiable, Equatable, Sendable {
        public let date: Date
        public let watts: Double
        public let source: PowerSource
        /// Samples that share a run form one unbroken line.
        public let run: Int

        public var id: Date {
            date
        }
    }

    /// A pause longer than this, such as sleep, breaks the line instead of being drawn across.
    static let longestGap: TimeInterval = 10

    public let window: TimeInterval
    public private(set) var samples: [Sample] = []

    public init(window: TimeInterval = 5 * 60) {
        self.window = window
    }

    public mutating func append(_ snapshot: PowerSnapshot) {
        guard let watts = snapshot.headlineWatts else {
            return
        }

        var run = 0
        if let last = samples.last {
            let gap = snapshot.date.timeIntervalSince(last.date)
            let continues = last.source == snapshot.source && gap <= Self.longestGap
            run = continues ? last.run : last.run + 1
        }

        samples.append(Sample(date: snapshot.date, watts: watts, source: snapshot.source, run: run))
        samples.removeAll { snapshot.date.timeIntervalSince($0.date) > window }
    }

    /// The sample closest to a point in time.
    public func sample(nearest date: Date) -> Sample? {
        samples.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
    }
}
