import Foundation
import Testing
@testable import KansoCore

private func day(_ string: String) -> LocalDate { LocalDate(string)! }

@Suite("LocalDate")
struct LocalDateTests {
    @Test func parsesAndFormatsISODates() {
        let date = day("2026-11-21")
        #expect(date.year == 2026 && date.month == 11 && date.day == 21)
        #expect(date.isoString == "2026-11-21")
    }

    @Test(arguments: ["2026-02-30", "2026-13-01", "26-11-21", "2026-1-5", "", "not-a-date", "2026-11-21T00:00"])
    func rejectsInvalidStrings(_ input: String) {
        #expect(LocalDate(input) == nil)
    }

    @Test func addsDaysAcrossMonthYearAndLeapDay() {
        #expect(day("2026-11-30").adding(days: 1) == day("2026-12-01"))
        #expect(day("2026-12-31").adding(days: 1) == day("2027-01-01"))
        #expect(day("2028-02-28").adding(days: 1) == day("2028-02-29"))
        #expect(day("2026-03-01").adding(days: -1) == day("2026-02-28"))
    }

    @Test func countsDaysBetweenDates() {
        #expect(day("2026-11-01").days(until: day("2026-11-21")) == 20)
        #expect(day("2026-11-21").days(until: day("2026-11-01")) == -20)
    }

    @Test func ordersChronologically() {
        #expect(day("2026-01-31") < day("2026-02-01"))
        #expect(day("2025-12-31") < day("2026-01-01"))
    }

    @Test func usesTheLocalDayNotTheUTCDay() {
        // 23:30 on 21 Nov in New York is already 22 Nov in UTC.
        let instant = ISO8601DateFormatter().date(from: "2026-11-22T04:30:00Z")!
        #expect(LocalDate(instant, timeZone: TimeZone(identifier: "America/New_York")!) == day("2026-11-21"))
        #expect(LocalDate(instant, timeZone: TimeZone(identifier: "Asia/Kolkata")!) == day("2026-11-22"))
    }

    @Test func dayArithmeticIgnoresDaylightSavingChanges() {
        // US clocks go back on 1 Nov 2026; adding a day must still land on the next calendar day.
        #expect(day("2026-10-31").adding(days: 1) == day("2026-11-01"))
        #expect(day("2026-11-01").adding(days: 1) == day("2026-11-02"))
    }

    @Test func encodesAsAPlainDateString() throws {
        let data = try JSONEncoder().encode([day("2026-11-21")])
        #expect(String(decoding: data, as: UTF8.self) == #"["2026-11-21"]"#)
        #expect(try JSONDecoder().decode([LocalDate].self, from: data) == [day("2026-11-21")])
    }

    @Test func secondsUntilMidnight() {
        let utc = TimeZone(identifier: "UTC")!
        let instant = ISO8601DateFormatter().date(from: "2026-11-21T23:59:00Z")!
        #expect(LocalDate.secondsUntilNextDay(from: instant, timeZone: utc) == 60)
    }
}
