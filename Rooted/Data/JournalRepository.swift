import Foundation

protocol JournalRepositoryProtocol {
    func getAllEntries() -> [JournalEntry]
    func getEntry(id: String) -> JournalEntry?
    func saveEntry(_ entry: JournalEntry) -> Bool
    func deleteEntry(id: String) -> Bool
}

class JournalRepository: JournalRepositoryProtocol {
    private let db = DatabaseManager.shared
    private let dateFormatter: ISO8601DateFormatter
    
    init() {
        self.dateFormatter = ISO8601DateFormatter()
    }
    
    func getAllEntries() -> [JournalEntry] {
        let sql = "SELECT id, title, content, created_at, updated_at, attached_verses, reading_plan_ref, ai_reflection FROM journal_entries ORDER BY created_at DESC;"
        let results = db.query(sql: sql)
        return results.compactMap { parseJournalEntry(row: $0) }
    }
    
    func getEntry(id: String) -> JournalEntry? {
        let sql = "SELECT id, title, content, created_at, updated_at, attached_verses, reading_plan_ref, ai_reflection FROM journal_entries WHERE id = ? LIMIT 1;"
        let results = db.query(sql: sql, params: [id])
        guard let row = results.first else { return nil }
        return parseJournalEntry(row: row)
    }
    
    func saveEntry(_ entry: JournalEntry) -> Bool {
        let createdStr = dateFormatter.string(from: entry.createdAt)
        let updatedStr = dateFormatter.string(from: Date()) // Always update timestamp
        
        let encoder = JSONEncoder()
        let versesJson: String
        if let versesData = try? encoder.encode(entry.attachedVerses) {
            versesJson = String(data: versesData, encoding: .utf8) ?? "[]"
        } else {
            versesJson = "[]"
        }
        
        var reflectionJson: String? = nil
        if let aiRef = entry.aiReflection {
            if let refData = try? encoder.encode(aiRef) {
                reflectionJson = String(data: refData, encoding: .utf8)
            }
        }
        
        let sql = """
        INSERT OR REPLACE INTO journal_entries 
        (id, title, content, created_at, updated_at, attached_verses, reading_plan_ref, ai_reflection) 
        VALUES (?, ?, ?, ?, ?, ?, ?, ?);
        """
        
        return db.execute(
            sql: sql,
            params: [
                entry.id,
                entry.title,
                entry.content,
                createdStr,
                updatedStr,
                versesJson,
                entry.readingPlanRef as Any,
                reflectionJson as Any
            ]
        )
    }
    
    func deleteEntry(id: String) -> Bool {
        let sql = "DELETE FROM journal_entries WHERE id = ?;"
        return db.execute(sql: sql, params: [id])
    }
    
    // MARK: - Helper Parsing
    
    private func parseJournalEntry(row: [String: Any]) -> JournalEntry? {
        guard let id = row["id"] as? String,
              let title = row["title"] as? String,
              let content = row["content"] as? String,
              let createdStr = row["created_at"] as? String,
              let updatedStr = row["updated_at"] as? String else {
            return nil
        }
        
        let createdAt = dateFormatter.date(from: createdStr) ?? Date()
        let updatedAt = dateFormatter.date(from: updatedStr) ?? Date()
        
        var attachedVerses: [String] = []
        if let versesJson = row["attached_verses"] as? String,
           let data = versesJson.data(using: .utf8) {
            attachedVerses = (try? JSONDecoder().decode([String].self, from: data)) ?? []
        }
        
        let readingPlanRef = row["reading_plan_ref"] as? String
        
        var aiReflection: AIReflection? = nil
        if let reflectionJson = row["ai_reflection"] as? String,
           let data = reflectionJson.data(using: .utf8) {
            aiReflection = try? JSONDecoder().decode(AIReflection.self, from: data)
        }
        
        return JournalEntry(
            id: id,
            title: title,
            content: content,
            createdAt: createdAt,
            updatedAt: updatedAt,
            attachedVerses: attachedVerses,
            readingPlanRef: readingPlanRef,
            aiReflection: aiReflection
        )
    }
}
