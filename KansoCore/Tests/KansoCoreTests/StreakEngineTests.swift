import Testing
@testable import KansoCore

private let today = LocalDate("2026-11-21")!

private func days(_ strings: String...) -> Set<LocalDate> {
    Set(strings.map { LocalDate($0)! })
}

/// The first seven cases mirror the React Native version's test suite, so both apps follow the same rules.
@Suite("Never Miss Twice streak engine")
struct StreakEngineTests {
    @Test func emptyHistoryHasNoStreak() {
        #expect(StreakEngine.stats(for: [], today: today) == .zero)
    }

    @Test func countsConsecutiveDays() {
        let stats = StreakEngine.stats(for: days("2026-11-21", "2026-11-20", "2026-11-19", "2026-11-18"), today: today)
        #expect(stats.currentStreak == 4)
        #expect(stats.bestStreak == 4)
        #expect(stats.shieldsUsed == 0)
    }

    @Test func uncheckedTodayDoesNotBreakTheStreak() {
        let stats = StreakEngine.stats(for: days("2026-11-20", "2026-11-19", "2026-11-18"), today: today)
        #expect(stats.currentStreak == 3)
        #expect(stats.shieldsUsed == 0)
    }

    @Test func oneMissedDayIsShielded() {
        let stats = StreakEngine.stats(for: days("2026-11-21", "2026-11-19", "2026-11-18"), today: today)
        #expect(stats.currentStreak == 3)
        #expect(stats.shieldsUsed == 1)
    }

    @Test func missedYesterdayIsShieldedBeforeTodayIsChecked() {
        let stats = StreakEngine.stats(for: days("2026-11-19", "2026-11-18"), today: today)
        #expect(stats.currentStreak == 2)
        #expect(stats.shieldsUsed == 1)
    }

    @Test func twoMissesInARowBreakTheStreak() {
        let stats = StreakEngine.stats(for: days("2026-11-21", "2026-11-18"), today: today)
        #expect(stats.currentStreak == 1)
        #expect(stats.shieldsUsed == 0)
    }

    @Test func completionRateCoversTheLast30Days() {
        let fifteenDays = Set((0..<15).map { today.adding(days: -$0) })
        #expect(StreakEngine.stats(for: fifteenDays, today: today).completionRate == 50)
    }

    // Cases added in the SwiftUI version.

    @Test func shieldsAreCappedAtTwo() {
        // Done, miss, done, miss, done, miss, done: the third miss has no shield left.
        let history = days("2026-11-21", "2026-11-19", "2026-11-17", "2026-11-15")
        let stats = StreakEngine.stats(for: history, today: today)
        #expect(stats.currentStreak == 3)
        #expect(stats.shieldsUsed == 2)
    }

    @Test func trailingMissesDoNotSpendPhantomShields() {
        let stats = StreakEngine.stats(for: days("2026-11-21"), today: today)
        #expect(stats.currentStreak == 1)
        #expect(stats.shieldsUsed == 0)
    }

    @Test func bestStreakRemembersAnEarlierLongerRun() {
        let history = days(
            "2026-11-01", "2026-11-02", "2026-11-03", "2026-11-04", "2026-11-05",
            "2026-11-20", "2026-11-21")
        let stats = StreakEngine.stats(for: history, today: today)
        #expect(stats.currentStreak == 2)
        #expect(stats.bestStreak == 5)
        #expect(stats.totalCompletions == 7)
    }

    @Test func completionRateIgnoresDaysOutsideTheWindow() {
        // 2026-10-22 is exactly 30 days ago, one day outside the 30-day window.
        let stats = StreakEngine.stats(for: days("2026-10-22", "2026-11-21"), today: today)
        #expect(stats.completionRate == 3) // 1 of 30 days
    }

    @Test func worksAcrossAYearBoundary() {
        let history = days("2026-12-30", "2026-12-31", "2027-01-01")
        let stats = StreakEngine.stats(for: history, today: LocalDate("2027-01-01")!)
        #expect(stats.currentStreak == 3)
    }
}

@Suite("Habit grid")
struct HabitGridTests {
    @Test func returnsDaysOldestFirstEndingToday() {
        let cells = HabitGrid.pastDays(28, endingOn: today, completed: days("2026-11-21", "2026-10-25"))
        #expect(cells.count == 28)
        #expect(cells.first?.date == LocalDate("2026-10-25"))
        #expect(cells.last?.date == today)
        #expect(cells.last?.isToday == true)
        #expect(cells.filter(\.isToday).count == 1)
        #expect(cells.filter(\.isCompleted).map(\.date) == [LocalDate("2026-10-25")!, today])
    }

    @Test func zeroDaysIsEmpty() {
        #expect(HabitGrid.pastDays(0, endingOn: today, completed: []).isEmpty)
    }
}
