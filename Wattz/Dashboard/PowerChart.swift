import Charts
import PowerKit
import SwiftUI

/// A line of the last few minutes. Hovering reads out a moment in the caption.
struct PowerChart: View {
    let history: PowerHistory
    let now: Date

    @State private var hoveredDate: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            caption
            chart
                .frame(height: 84)
        }
    }

    private var hoveredSample: PowerHistory.Sample? {
        hoveredDate.flatMap(history.sample(nearest:))
    }

    private var showsBothSources: Bool {
        Set(history.samples.map(\.source)).count > 1
    }

    private var caption: some View {
        HStack(spacing: 10) {
            if let hoveredSample {
                Text(hoveredSample.watts.formattedAsWatts(fractionDigits: 1))
                    .foregroundStyle(.primary)
                    .fontWeight(.medium)
                Text(hoveredSample.source.title)
                Spacer()
                Text(hoveredSample.date, format: .dateTime.hour().minute().second())
            } else {
                Text("Last 5 minutes")
                Spacer()
                if showsBothSources {
                    ForEach([PowerSource.charger, .battery], id: \.self) { source in
                        LegendItem(source: source)
                    }
                }
            }
        }
        .font(.caption)
        .monospacedDigit()
        .foregroundStyle(.secondary)
    }

    private var chart: some View {
        Chart {
            ForEach(history.samples) { sample in
                AreaMark(
                    x: .value("Time", sample.date),
                    y: .value("Power", sample.watts),
                    series: .value("Run", sample.run)
                )
                .foregroundStyle(sample.source.color.opacity(0.14))

                LineMark(
                    x: .value("Time", sample.date),
                    y: .value("Power", sample.watts),
                    series: .value("Run", sample.run)
                )
                .foregroundStyle(sample.source.color)
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }

            if let hoveredSample {
                RuleMark(x: .value("Time", hoveredSample.date))
                    .foregroundStyle(.tertiary)
                    .lineStyle(StrokeStyle(lineWidth: 1))
                PointMark(x: .value("Time", hoveredSample.date), y: .value("Power", hoveredSample.watts))
                    .foregroundStyle(hoveredSample.source.color)
                    .symbolSize(64)
            }
        }
        .chartXScale(domain: now.addingTimeInterval(-history.window)...now)
        .chartYScale(domain: .automatic(includesZero: true))
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 3)) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let watts = value.as(Double.self) {
                        Text(watts.formattedAsWatts())
                    }
                }
            }
        }
        .chartLegend(.hidden)
        .chartOverlay { proxy in
            Color.clear
                .contentShape(.rect)
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let location):
                        hoveredDate = proxy.value(atX: location.x)
                    case .ended:
                        hoveredDate = nil
                    }
                }
        }
        .accessibilityLabel("Power over the last 5 minutes")
    }
}

private struct LegendItem: View {
    let source: PowerSource

    var body: some View {
        HStack(spacing: 4) {
            Capsule()
                .fill(source.color)
                .frame(width: 10, height: 2)
            Text(source.title)
        }
    }
}

extension PowerSource {
    var color: Color {
        switch self {
        case .charger:
            Color(.chargerPower)
        case .battery:
            Color(.batteryPower)
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .charger:
            "Charger"
        case .battery:
            "Battery"
        }
    }
}
