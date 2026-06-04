import Foundation

enum MemoryType: String, Codable, CaseIterable {
    case fact = "fact"
    case observation = "observation"
    case note = "note"
    
    var displayName: String {
        switch self {
        case .fact: return "Fact"
        case .observation: return "Observation"
        case .note: return "User Note"
        }
    }
}

enum MemoryStatus: String, Codable {
    case candidate = "candidate"
    case approved = "approved"
    case disabled = "disabled"
}

struct Memory: Identifiable, Codable, Hashable {
    let id: String
    let type: MemoryType
    var content: String
    var confidence: Double
    var evidence: String?
    var tags: [String]
    var reason: String?
    var status: MemoryStatus
    var createdAt: Date
    var updatedAt: Date
    
    init(
        id: String = UUID().uuidString,
        type: MemoryType,
        content: String,
        confidence: Double = 1.0,
        evidence: String? = nil,
        tags: [String] = [],
        reason: String? = nil,
        status: MemoryStatus = .approved,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.type = type
        self.content = content
        self.confidence = confidence
        self.evidence = evidence
        self.tags = tags
        self.reason = reason
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
