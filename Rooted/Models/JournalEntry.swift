import Foundation

struct AIReflection: Codable, Hashable {
    let interpretation: String
    let reflection: String
    let practicalApplication: String
    let followUpQuestions: [String]
    
    enum CodingKeys: String, CodingKey {
        case interpretation
        case reflection
        case practicalApplication = "practical_application"
        case followUpQuestions = "follow_up_questions"
    }
}

struct JournalEntry: Identifiable, Codable, Hashable {
    let id: String
    var title: String
    var content: String
    var createdAt: Date
    var updatedAt: Date
    var attachedVerses: [String] // Array of verse references, e.g., ["Genesis 1:1"]
    var readingPlanRef: String?   // Reference to a reading plan day (e.g. "canonical_1", "blend_15")
    var aiReflection: AIReflection? // Cached AI reflection, stored in database as JSON
    
    init(
        id: String = UUID().uuidString,
        title: String = "",
        content: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        attachedVerses: [String] = [],
        readingPlanRef: String? = nil,
        aiReflection: AIReflection? = nil
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.attachedVerses = attachedVerses
        self.readingPlanRef = readingPlanRef
        self.aiReflection = aiReflection
    }
}
