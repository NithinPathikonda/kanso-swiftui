import KansoCore
import SwiftUI

struct HabitRowView: View {
    @Environment(HabitStore.self) private var store
    let habit: Habit

    var body: some View {
        let stats = store.stats(for: habit)
        let doneToday = habit.isCompleted(on: store.today)

        HStack(spacing: 14) {
            Text(habit.emoji)
                .font(.title2)
                .frame(width: 44, height: 44)
                .background(habit.color.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 6) {
                Text(habit.title)
                    .font(.headline)
                    .lineLimit(1)

                HStack(spacing: 10) {
                    Label("\(stats.currentStreak)", systemImage: "flame.fill")
                        .accessibilityLabel("\(stats.currentStreak) day streak")
                    if stats.shieldsUsed > 0 {
                        Label("\(stats.shieldsUsed)", systemImage: "shield.fill")
                            .accessibilityLabel("\(stats.shieldsUsed) grace shields used")
                    }
                }
                .font(.caption)
                .foregroundStyle(Theme.textMuted)

                WeekStripView(
                    cells: HabitGrid.pastDays(7, endingOn: store.today, completed: habit.completedDates),
                    tint: habit.color.color)
            }

            Spacer(minLength: 8)

            Button {
                store.toggle(habit.id)
            } label: {
                Image(systemName: doneToday ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 30))
                    .foregroundStyle(doneToday ? habit.color.color : Theme.textMuted)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.borderless) // Lets the button work inside a NavigationLink row.
            .sensoryFeedback(trigger: doneToday) { _, isDone in
                isDone ? .success : .impact(weight: .light)
            }
            .accessibilityLabel(doneToday ? "Mark \(habit.title) as not done today" : "Mark \(habit.title) as done today")
        }
        .padding(.vertical, 6)
    }
}

/// A row of seven small squares showing the last week at a glance.
struct WeekStripView: View {
    let cells: [DayCell]
    let tint: Color

    var body: some View {
        HStack(spacing: 4) {
            ForEach(cells) { cell in
                RoundedRectangle(cornerRadius: 3)
                    .fill(cell.isCompleted ? tint : Theme.border)
                    .frame(width: 14, height: 14)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(cells.filter(\.isCompleted).count) of the last \(cells.count) days done")
    }
}
