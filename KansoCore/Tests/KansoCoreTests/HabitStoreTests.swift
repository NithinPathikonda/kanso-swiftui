import Foundation
import Testing
@testable import KansoCore

private let today = LocalDate("2026-11-21")!

@MainActor
@Suite("HabitStore")
struct HabitStoreTests {
    private func makeStore(_ habits: [Habit] = []) -> (HabitStore, InMemoryHabitPersistence) {
        let persistence = InMemoryHabitPersistence(habits)
        return (HabitStore(persistence: persistence, today: today), persistence)
    }

    @Test func addingTrimsTheTitleAndSaves() throws {
        let (store, persistence) = makeStore()
        let habit = try #require(store.addHabit(title: "  Read 10 pages \n", emoji: "📚", color: .emerald))
        #expect(habit.title == "Read 10 pages")
        #expect(habit.createdOn == today)
        #expect(try persistence.load() == [habit])
    }

    @Test func blankTitlesAreRejected() {
        let (store, persistence) = makeStore()
        #expect(store.addHabit(title: "   ", emoji: "📚", color: .emerald) == nil)
        #expect(store.habits.isEmpty)
        #expect(persistence.saveCount == 0)
    }

    @Test func longTitlesAreCapped() throws {
        let (store, _) = makeStore()
        let habit = try #require(store.addHabit(title: String(repeating: "a", count: 200), emoji: "", color: .amber))
        #expect(habit.title.count == HabitStore.maxTitleLength)
        #expect(habit.emoji == "✨")
    }

    @Test func togglingTodayChecksAndUnchecks() throws {
        let (store, _) = makeStore()
        let habit = try #require(store.addHabit(title: "Walk", emoji: "🚶", color: .cyan))
        #expect(store.toggle(habit.id) == true)
        #expect(store.completedTodayCount == 1)
        #expect(store.toggle(habit.id) == false)
        #expect(store.completedTodayCount == 0)
    }

    @Test func pastDaysCanBeFixedButFutureDaysCannot() throws {
        let (store, _) = makeStore()
        let habit = try #require(store.addHabit(title: "Walk", emoji: "🚶", color: .cyan))
        #expect(store.toggle(habit.id, on: today.adding(days: -3)) == true)
        #expect(store.toggle(habit.id, on: today.adding(days: 1)) == nil)
        #expect(store.habit(id: habit.id)?.completedDates == [today.adding(days: -3)])
    }

    @Test func editingUpdatesFields() throws {
        let (store, _) = makeStore()
        let habit = try #require(store.addHabit(title: "Walk", emoji: "🚶", color: .cyan))
        #expect(store.updateHabit(id: habit.id, title: "Run", emoji: "🏃", color: .rose))
        let updated = try #require(store.habit(id: habit.id))
        #expect(updated.title == "Run" && updated.emoji == "🏃" && updated.color == .rose)
        #expect(!store.updateHabit(id: habit.id, title: " ", emoji: "🏃", color: .rose))
    }

    @Test func moveFollowsSwiftUIOnMoveSemantics() {
        let (store, _) = makeStore()
        for title in ["A", "B", "C", "D"] {
            store.addHabit(title: title, emoji: "", color: .emerald)
        }
        store.move(fromOffsets: [0], toOffset: 3) // Drag A to just before D.
        #expect(store.habits.map(\.title) == ["B", "C", "A", "D"])
        store.move(fromOffsets: [3], toOffset: 0) // Drag D to the top.
        #expect(store.habits.map(\.title) == ["D", "B", "C", "A"])
    }

    @Test func deleteRemovesTheHabit() throws {
        let (store, persistence) = makeStore()
        let keep = try #require(store.addHabit(title: "Keep", emoji: "", color: .emerald))
        let remove = try #require(store.addHabit(title: "Remove", emoji: "", color: .emerald))
        store.delete(id: remove.id)
        #expect(store.habits.map(\.id) == [keep.id])
        store.delete(atOffsets: [0])
        #expect(try persistence.load().isEmpty)
    }

    @Test func refreshTodayMovesToTheNewDay() {
        let (store, _) = makeStore()
        store.refreshToday(today.adding(days: 1))
        #expect(store.today == LocalDate("2026-11-22"))
    }
}

@Suite("JSON file persistence")
struct JSONFilePersistenceTests {
    private func tempFile() -> URL {
        FileManager.default.temporaryDirectory
            .appending(path: "kanso-tests-\(UUID().uuidString)")
            .appending(path: "habits.json")
    }

    @Test func savesAndLoadsHabits() throws {
        let persistence = JSONFileHabitPersistence(fileURL: tempFile())
        let habit = Habit(title: "Read", emoji: "📚", color: .violet, createdOn: today,
                          completedDates: [today, today.adding(days: -1)])
        try persistence.save([habit])
        #expect(try persistence.load() == [habit])
    }

    @Test func missingFileMeansNoHabits() throws {
        #expect(try JSONFileHabitPersistence(fileURL: tempFile()).load().isEmpty)
    }

    @Test func unreadableFileIsBackedUpNotOverwritten() throws {
        let url = tempFile()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)

        #expect(throws: (any Error).self) { try JSONFileHabitPersistence(fileURL: url).load() }

        #expect(!FileManager.default.fileExists(atPath: url.path))
        let siblings = try FileManager.default.contentsOfDirectory(atPath: url.deletingLastPathComponent().path)
        #expect(siblings.contains { $0.hasPrefix("habits.unreadable-") })
    }

    @MainActor
    @Test func storeReportsAnUnreadableFileAndStartsEmpty() throws {
        let url = tempFile()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{".utf8).write(to: url)
        let store = HabitStore(persistence: JSONFileHabitPersistence(fileURL: url), today: today)
        #expect(store.habits.isEmpty)
        #expect(store.lastError != nil)
    }
}
