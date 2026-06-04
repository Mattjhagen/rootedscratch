import Foundation

struct ReadingPlanItem: Codable, Hashable {
    let display: String
    let chapters: [String] // e.g. ["Genesis 1", "Genesis 2"]
}

struct DailyReading: Identifiable, Codable, Hashable {
    var id: Int { day }
    let day: Int
    let readings: [ReadingPlanItem]
}

struct PlanProgress: Identifiable, Codable, Hashable {
    var id: String { planId }
    let planId: String // "canonical" or "blend"
    var completedChapters: Set<String> // Set of e.g. "Genesis 1"
    var startDate: Date
    var lastReadDate: Date?
}

struct ReadingStreak: Codable, Hashable {
    var currentStreak: Int = 0
    var longestStreak: Int = 0
    var lastReadDateString: String? // "YYYY-MM-DD"
}
