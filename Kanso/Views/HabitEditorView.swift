import KansoCore
import SwiftUI

struct HabitEditorView: View {
    enum Mode {
        case add
        case edit(Habit)
    }

    @Environment(HabitStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let mode: Mode

    @State private var title: String
    @State private var emoji: String
    @State private var color: HabitColor
    @FocusState private var isTitleFocused: Bool

    private static let emojis = ["🧘", "📚", "🏃", "💧", "✍️", "🍎", "💤", "🎸", "🧠", "🌱", "💪", "🚶"]

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .add:
            _title = State(initialValue: "")
            _emoji = State(initialValue: Self.emojis[0])
            _color = State(initialValue: .emerald)
        case .edit(let habit):
            _title = State(initialValue: habit.title)
            _emoji = State(initialValue: habit.emoji)
            _color = State(initialValue: habit.color)
        }
    }

    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Habit") {
                    TextField("e.g. Read 10 pages", text: $title)
                        .focused($isTitleFocused)
                        .submitLabel(.done)
                        .onSubmit { if canSave { save() } }
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                        ForEach(Self.emojis, id: \.self) { option in
                            Button {
                                emoji = option
                            } label: {
                                Text(option)
                                    .font(.title2)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(
                                        emoji == option ? color.color.opacity(0.25) : .clear,
                                        in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(emoji == option ? .isSelected : [])
                        }
                    }
                }

                Section("Color") {
                    HStack {
                        ForEach(HabitColor.allCases) { option in
                            Button {
                                color = option
                            } label: {
                                Circle()
                                    .fill(option.color)
                                    .frame(width: 34, height: 34)
                                    .overlay(Circle().stroke(.white, lineWidth: color == option ? 3 : 0))
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(option.displayName)
                            .accessibilityAddTraits(color == option ? .isSelected : [])
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(isEditing ? "Edit habit" : "New habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                }
            }
            .onAppear { if !isEditing { isTitleFocused = true } }
        }
        .presentationDetents([.large])
    }

    private func save() {
        switch mode {
        case .add:
            store.addHabit(title: title, emoji: emoji, color: color)
        case .edit(let habit):
            store.updateHabit(id: habit.id, title: title, emoji: emoji, color: color)
        }
        dismiss()
    }
}

#Preview {
    HabitEditorView(mode: .add)
        .environment(HabitStore(persistence: InMemoryHabitPersistence()))
        .preferredColorScheme(.dark)
}
