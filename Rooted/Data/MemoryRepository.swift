import Foundation

protocol MemoryRepositoryProtocol {
    func getAllMemories() -> [Memory]
    func getActiveMemories() -> [Memory]
    func getCandidates() -> [Memory]
    func saveMemory(_ memory: Memory) -> Bool
    func deleteMemory(id: String) -> Bool
    func clearAll() -> Bool
}

class MemoryRepository: MemoryRepositoryProtocol {
    private let db = DatabaseManager.shared
    private let dateFormatter: ISO8601DateFormatter
    
    init() {
        self.dateFormatter = ISO8601DateFormatter()
    }
    
    func getAllMemories() -> [Memory] {
        let sql = "SELECT id, type, content, confidence, evidence, tags, reason, status, created_at, updated_at FROM memories ORDER BY created_at DESC;"
        let results = db.query(sql: sql)
        return results.compactMap { parseMemory(row: $0) }
    }
    
    func getActiveMemories() -> [Memory] {
        let sql = "SELECT id, type, content, confidence, evidence, tags, reason, status, created_at, updated_at FROM memories WHERE status = 'approved' ORDER BY type DESC, created_at DESC;"
        let results = db.query(sql: sql)
        return results.compactMap { parseMemory(row: $0) }
    }
    
    func getCandidates() -> [Memory] {
        let sql = "SELECT id, type, content, confidence, evidence, tags, reason, status, created_at, updated_at FROM memories WHERE status = 'candidate' ORDER BY created_at DESC;"
        let results = db.query(sql: sql)
        return results.compactMap { parseMemory(row: $0) }
    }
    
    func saveMemory(_ memory: Memory) -> Bool {
        let createdStr = dateFormatter.string(from: memory.createdAt)
        let updatedStr = dateFormatter.string(from: Date())
        
        let encoder = JSONEncoder()
        let tagsJson: String
        if let tagsData = try? encoder.encode(memory.tags) {
            tagsJson = String(data: tagsData, encoding: .utf8) ?? "[]"
        } else {
            tagsJson = "[]"
        }
        
        let sql = """
        INSERT OR REPLACE INTO memories 
        (id, type, content, confidence, evidence, tags, reason, status, created_at, updated_at) 
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        
        return db.execute(
            sql: sql,
            params: [
                memory.id,
                memory.type.rawValue,
                memory.content,
                memory.confidence,
                memory.evidence as Any,
                tagsJson,
                memory.reason as Any,
                memory.status.rawValue,
                createdStr,
                updatedStr
            ]
        )
    }
    
    func deleteMemory(id: String) -> Bool {
        let sql = "DELETE FROM memories WHERE id = ?;"
        return db.execute(sql: sql, params: [id])
    }
    
    func clearAll() -> Bool {
        let sql = "DELETE FROM memories;"
        return db.execute(sql: sql)
    }
    
    // MARK: - Helper Parsing
    
    private func parseMemory(row: [String: Any]) -> Memory? {
        guard let id = row["id"] as? String,
              let typeStr = row["type"] as? String,
              let type = MemoryType(rawValue: typeStr),
              let content = row["content"] as? String,
              let confidence = row["confidence"] as? Double,
              let statusStr = row["status"] as? String,
              let status = MemoryStatus(rawValue: statusStr),
              let createdStr = row["created_at"] as? String,
              let updatedStr = row["updated_at"] as? String else {
            return nil
        }
        
        let createdAt = dateFormatter.date(from: createdStr) ?? Date()
        let updatedAt = dateFormatter.date(from: updatedStr) ?? Date()
        
        let evidence = row["evidence"] as? String
        
        var tags: [String] = []
        if let tagsJson = row["tags"] as? String,
           let data = tagsJson.data(using: .utf8) {
            tags = (try? JSONDecoder().decode([String].self, from: data)) ?? []
        }
        
        let reason = row["reason"] as? String
        
        return Memory(
            id: id,
            type: type,
            content: content,
            confidence: confidence,
            evidence: evidence,
            tags: tags,
            reason: reason,
            status: status,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}
