import KansoCore
import SwiftUI

/// A GitHub-style grid of days. Tapping a day toggles its check-in.
struct PixelHeatmapView: View {
    let cells: [DayCell]
    let tint: Color
    let onTap: (LocalDate) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(cells) { cell in
                Button {
                    onTap(cell.date)
                } label: {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(cell.isCompleted ? tint : Theme.card)
                        .overlay {
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(cell.isToday ? Color.white.opacity(0.85) : Theme.border,
                                        lineWidth: cell.isToday ? 2 : 1)
                        }
                        .overlay {
                            Text("\(cell.date.day)")
                                .font(.caption2)
                                .foregroundStyle(cell.isCompleted ? Color.black.opacity(0.7) : Theme.textMuted)
                        }
                        .aspectRatio(1, contentMode: .fit)
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.impact(weight: .light), trigger: cell.isCompleted)
                .accessibilityLabel("\(cell.date.shortLabel)\(cell.isToday ? ", today" : "")")
                .accessibilityValue(cell.isCompleted ? "Done" : "Not done")
                .accessibilityHint("Double-tap to change")
            }
        }
    }
}
