import KansoCore
import SwiftUI

struct HabitListView: View {
    @Environment(HabitStore.self) private var store
    @State private var isAddingHabit = false

    var body: some View {
        NavigationStack {
            List {
                if !store.habits.isEmpty {
                    Section {
                        TodayProgressView(done: store.completedTodayCount, total: store.habits.count, today: store.today)
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())

                    Section {
                        ForEach(store.habits) { habit in
                            NavigationLink(value: habit.id) {
                                HabitRowView(habit: habit)
                            }
                            .listRowBackground(Theme.card)
                        }
                        .onDelete { store.delete(atOffsets: $0) }
                        .onMove { store.move(fromOffsets: $0, toOffset: $1) }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .overlay {
                if store.habits.isEmpty {
                    ContentUnavailableView {
                        Label("No habits yet", systemImage: "leaf")
                    } description: {
                        Text("Start with one small habit. Missing a day is fine, just never miss twice.")
                    } actions: {
                        Button("Add your first habit") { isAddingHabit = true }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Kanso")
            .navigationDestination(for: UUID.self) { id in
                HabitDetailView(habitID: id)
            }
            .toolbar {
                if !store.habits.isEmpty {
                    ToolbarItem(placement: .topBarLeading) { EditButton() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { isAddingHabit = true } label: {
                        Label("Add habit", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $isAddingHabit) {
                HabitEditorView(mode: .add)
            }
            .alert("Something went wrong", isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(store.lastError ?? "")
            }
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { store.lastError != nil }, set: { if !$0 { store.clearError() } })
    }
}

private struct TodayProgressView: View {
    let done: Int
    let total: Int
    let today: LocalDate

    private var progress: Double { total == 0 ? 0 : Double(done) / Double(total) }

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().stroke(Theme.border, lineWidth: 8)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(HabitColor.emerald.color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(duration: 0.4), value: progress)
                Text("\(Int((progress * 100).rounded()))%")
                    .font(.subheadline.bold())
                    .contentTransition(.numericText())
            }
            .frame(width: 64, height: 64)

            VStack(alignment: .leading, spacing: 4) {
                Text(today.shortLabel)
                    .font(.caption)
                    .foregroundStyle(Theme.textMuted)
                Text(done == total ? "All done for today" : "\(done) of \(total) done today")
                    .font(.title3.bold())
            }
            Spacer()
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HabitListView()
        .environment(HabitStore.preview())
        .preferredColorScheme(.dark)
}

#Preview("Empty") {
    HabitListView()
        .environment(HabitStore(persistence: InMemoryHabitPersistence()))
        .preferredColorScheme(.dark)
}
