import Foundation

public enum HabitColor: String, Codable, CaseIterable, Identifiable, Sendable {
    case emerald, amber, violet, rose, cyan

    public var id: String { rawValue }
}

public struct Habit: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var emoji: String
    public var color: HabitColor
    public let createdOn: LocalDate
    public private(set) var completedDates: Set<LocalDate>

    public init(
        id: UUID = UUID(),
        title: String,
        emoji: String,
        color: HabitColor,
        createdOn: LocalDate,
        completedDates: Set<LocalDate> = []
    ) {
        self.id = id
        self.title = title
        self.emoji = emoji
        self.color = color
        self.createdOn = createdOn
        self.completedDates = completedDates
    }

    public func isCompleted(on date: LocalDate) -> Bool {
        completedDates.contains(date)
    }

    public mutating func setCompleted(_ completed: Bool, on date: LocalDate) {
        if completed {
            completedDates.insert(date)
        } else {
            completedDates.remove(date)
        }
    }
}

extension Habit: Codable {
    private enum CodingKeys: String, CodingKey {
        case id, title, emoji, color, createdOn, completedDates
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        emoji = try container.decode(String.self, forKey: .emoji)
        color = try container.decode(HabitColor.self, forKey: .color)
        createdOn = try container.decode(LocalDate.self, forKey: .createdOn)
        completedDates = Set(try container.decode([LocalDate].self, forKey: .completedDates))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(emoji, forKey: .emoji)
        try container.encode(color, forKey: .color)
        try container.encode(createdOn, forKey: .createdOn)
        // Sorted so the saved file is stable and easy to diff.
        try container.encode(completedDates.sorted(), forKey: .completedDates)
    }
}
