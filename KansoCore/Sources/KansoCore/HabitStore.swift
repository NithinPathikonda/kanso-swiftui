import Foundation
import Observation

// MARK: - Persistence

public protocol HabitPersistence: Sendable {
    func load() throws -> [Habit]
    func save(_ habits: [Habit]) throws
}

/// Versioned file format, so later versions of the app can migrate old data.
struct StoredHabits: Codable {
    static let currentVersion = 1
    var version: Int
    var habits: [Habit]
}

public enum HabitPersistenceError: Error, Equatable {
    case unsupportedVersion(Int)
}

/// Saves habits as a JSON file on the device. Nothing ever leaves the device.
public struct JSONFileHabitPersistence: HabitPersistence {
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public static var standard: JSONFileHabitPersistence {
        JSONFileHabitPersistence(fileURL: URL.documentsDirectory.appending(path: "kanso-habits.json"))
    }

    public func load() throws -> [Habit] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        do {
            let stored = try JSONDecoder().decode(StoredHabits.self, from: Data(contentsOf: fileURL))
            guard stored.version <= StoredHabits.currentVersion else {
                throw HabitPersistenceError.unsupportedVersion(stored.version)
            }
            return stored.habits
        } catch {
            // Keep the unreadable file so the next save can't overwrite the user's history.
            let backup = fileURL.deletingPathExtension()
                .appendingPathExtension("unreadable-\(Int(Date.now.timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: fileURL, to: backup)
            throw error
        }
    }

    public func save(_ habits: [Habit]) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(StoredHabits(version: StoredHabits.currentVersion, habits: habits))
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: fileURL, options: .atomic)
        #endif
    }
}

/// Keeps habits in memory. Used by tests and SwiftUI previews.
public final class InMemoryHabitPersistence: HabitPersistence, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [Habit]
    private var saves = 0

    public init(_ habits: [Habit] = []) {
        stored = habits
    }

    public var saveCount: Int { lock.withLock { saves } }

    public func load() throws -> [Habit] {
        lock.withLock { stored }
    }

    public func save(_ habits: [Habit]) throws {
        lock.withLock {
            stored = habits
            saves += 1
        }
    }
}

// MARK: - Store

/// The app's single source of truth for habits. Every change is saved straight away.
@MainActor
@Observable
public final class HabitStore {
    public static let maxTitleLength = 60

    public private(set) var habits: [Habit] = []
    /// The current local day. Updated by the app when it becomes active and at midnight.
    public private(set) var today: LocalDate
    public private(set) var lastError: String?

    @ObservationIgnored private let persistence: any HabitPersistence

    public init(persistence: any HabitPersistence, today: LocalDate = LocalDate()) {
        self.persistence = persistence
        self.today = today
        do {
            habits = try persistence.load()
        } catch {
            habits = []
            lastError = "Your saved habits couldn't be read. A backup of the file was kept, and Kanso started fresh."
        }
    }

    public var completedTodayCount: Int {
        habits.filter { $0.isCompleted(on: today) }.count
    }

    public func habit(id: UUID) -> Habit? {
        habits.first { $0.id == id }
    }

    public func stats(for habit: Habit) -> StreakStats {
        StreakEngine.stats(for: habit.completedDates, today: today)
    }

    public func refreshToday(_ newToday: LocalDate = LocalDate()) {
        if newToday != today {
            today = newToday
        }
    }

    @discardableResult
    public func addHabit(title: String, emoji: String, color: HabitColor) -> Habit? {
        guard let cleanTitle = Self.cleaned(title) else { return nil }
        let habit = Habit(title: cleanTitle, emoji: emoji.isEmpty ? "✨" : emoji, color: color, createdOn: today)
        habits.append(habit)
        persist()
        return habit
    }

    @discardableResult
    public func updateHabit(id: UUID, title: String, emoji: String, color: HabitColor) -> Bool {
        guard let index = habits.firstIndex(where: { $0.id == id }),
              let cleanTitle = Self.cleaned(title) else { return false }
        habits[index].title = cleanTitle
        habits[index].emoji = emoji.isEmpty ? habits[index].emoji : emoji
        habits[index].color = color
        persist()
        return true
    }

    /// Flips a habit's check-in for `date` (today by default). Future days can't be checked.
    /// Returns the new state, or nil if nothing changed.
    @discardableResult
    public func toggle(_ id: UUID, on date: LocalDate? = nil) -> Bool? {
        let day = date ?? today
        guard day <= today, let index = habits.firstIndex(where: { $0.id == id }) else { return nil }
        let completed = !habits[index].isCompleted(on: day)
        habits[index].setCompleted(completed, on: day)
        persist()
        return completed
    }

    public func delete(id: UUID) {
        habits.removeAll { $0.id == id }
        persist()
    }

    public func delete(atOffsets offsets: IndexSet) {
        habits = habits.enumerated().filter { !offsets.contains($0.offset) }.map(\.element)
        persist()
    }

    /// Same semantics as SwiftUI's `onMove`: `destination` is an index in the list before the move.
    public func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moving = source.compactMap { habits.indices.contains($0) ? habits[$0] : nil }
        var remaining = habits.enumerated().filter { !source.contains($0.offset) }.map(\.element)
        let insertAt = destination - source.filter { $0 < destination }.count
        remaining.insert(contentsOf: moving, at: min(max(insertAt, 0), remaining.count))
        habits = remaining
        persist()
    }

    public func clearError() {
        lastError = nil
    }

    private func persist() {
        do {
            try persistence.save(habits)
        } catch {
            lastError = "Your latest change couldn't be saved. Please try again."
        }
    }

    private static func cleaned(_ title: String) -> String? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : String(trimmed.prefix(maxTitleLength))
    }
}
