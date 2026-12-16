import SwiftUI
import Charts

/// Donut chart of this week's food groups.
struct FoodGroupBreakdownChart: View {
    let balance: [GroupBalance]

    private var total: Int { balance.reduce(0) { $0 + $1.count } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ZStack {
                if total == 0 {
                    Circle()
                        .stroke(Theme.track, lineWidth: 28)
                        .padding(14)
                    Text("Nothing logged\nthis week yet")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                } else {
                    Chart(balance.filter { $0.count > 0 }) { item in
                        SectorMark(
                            angle: .value("Times eaten", item.count),
                            innerRadius: .ratio(0.62),
                            angularInset: 2
                        )
                        .cornerRadius(4)
                        .foregroundStyle(item.group.color)
                        .accessibilityLabel(item.group.displayName)
                        .accessibilityValue("\(item.count)")
                    }
                    VStack(spacing: 2) {
                        Text("\(total)")
                            .font(.title.weight(.semibold))
                            .monospacedDigit()
                        Text(total == 1 ? "food logged" : "foods logged")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(height: 200)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                      alignment: .leading, spacing: 10) {
                ForEach(balance) { item in
                    HStack(spacing: 8) {
                        Image(systemName: item.group.symbolName)
                            .foregroundStyle(item.group.color)
                            .frame(width: 20)
                        Text(item.group.displayName)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        Text("\(item.count)")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
