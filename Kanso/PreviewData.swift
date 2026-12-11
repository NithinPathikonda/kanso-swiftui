import KansoCore
import SwiftUI

extension HabitStore {
    /// Sample habits with a few weeks of history, for SwiftUI previews.
    static func preview(today: LocalDate = LocalDate()) -> HabitStore {
        func history(_ offsets: [Int]) -> Set<LocalDate> {
            Set(offsets.map { today.adding(days: -$0) })
        }
        let habits = [
            Habit(title: "Meditate 10 minutes", emoji: "🧘", color: .emerald, createdOn: today.adding(days: -30),
                  completedDates: history([0, 1, 2, 4, 5, 6, 7, 9, 10, 11, 14, 15, 16, 20, 21])),
            Habit(title: "Read 10 pages", emoji: "📚", color: .violet, createdOn: today.adding(days: -20),
                  completedDates: history([1, 2, 3, 5, 6, 8, 12])),
            Habit(title: "Drink 2L of water", emoji: "💧", color: .cyan, createdOn: today.adding(days: -10),
                  completedDates: history([0, 3, 7])),
        ]
        return HabitStore(persistence: InMemoryHabitPersistence(habits), today: today)
    }
}
