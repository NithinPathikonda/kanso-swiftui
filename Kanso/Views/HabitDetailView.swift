import KansoCore
import SwiftUI

struct HabitDetailView: View {
    @Environment(HabitStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let habitID: UUID

    @State private var isEditing = false
    @State private var isConfirmingDelete = false

    var body: some View {
        Group {
            if let habit = store.habit(id: habitID) {
                content(for: habit)
            } else {
                ContentUnavailableView("Habit deleted", systemImage: "trash")
            }
        }
        .background(Theme.background)
    }

    private func content(for habit: Habit) -> some View {
        let stats = store.stats(for: habit)

        return ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 14) {
                    Text(habit.emoji)
                        .font(.system(size: 40))
                        .frame(width: 64, height: 64)
                        .background(habit.color.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
                    Text(habit.title)
                        .font(.title2.bold())
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    StatTile(title: "Current streak", value: "\(stats.currentStreak) days", icon: "flame.fill", tint: habit.color.color)
                    StatTile(title: "Best streak", value: "\(stats.bestStreak) days", icon: "trophy.fill", tint: habit.color.color)
                    StatTile(title: "Check-ins", value: "\(stats.totalCompletions)", icon: "checkmark.circle.fill", tint: habit.color.color)
                    StatTile(title: "Last 30 days", value: "\(stats.completionRate)%", icon: "chart.bar.fill", tint: habit.color.color)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label("Never miss twice", systemImage: "shield.fill")
                        .font(.headline)
                    Text("One missed day is covered by a grace shield, so your streak survives. Two misses in a row end it. Shields used in this streak: \(stats.shieldsUsed) of \(StreakEngine.maxShields).")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textMuted)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Last 28 days")
                        .font(.headline)
                    PixelHeatmapView(
                        cells: HabitGrid.pastDays(28, endingOn: store.today, completed: habit.completedDates),
                        tint: habit.color.color
                    ) { date in
                        store.toggle(habit.id, on: date)
                    }
                    Text("Tap a day to fix a missed check-in.")
                        .font(.caption)
                        .foregroundStyle(Theme.textMuted)
                }
            }
            .padding()
        }
        .navigationTitle(habit.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu {
                Button("Edit", systemImage: "pencil") { isEditing = true }
                Button("Delete", systemImage: "trash", role: .destructive) { isConfirmingDelete = true }
            } label: {
                Label("More", systemImage: "ellipsis.circle")
            }
        }
        .sheet(isPresented: $isEditing) {
            HabitEditorView(mode: .edit(habit))
        }
        .confirmationDialog("Delete \(habit.title)?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                store.delete(id: habit.id)
                dismiss()
            }
        } message: {
            Text("Its whole history will be removed.")
        }
    }
}

private struct StatTile: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(tint)
            Text(value)
                .font(.title3.bold())
                .contentTransition(.numericText())
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let store = HabitStore.preview()
    return NavigationStack {
        HabitDetailView(habitID: store.habits[0].id)
    }
    .environment(store)
    .preferredColorScheme(.dark)
}
