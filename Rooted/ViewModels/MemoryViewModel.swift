import Foundation
import Combine

class MemoryViewModel: ObservableObject {
    @Published var memories: [Memory] = []
    @Published var filteredMemories: [Memory] = []
    
    @Published var searchText: String = "" {
        didSet {
            filterMemories()
        }
    }
    
    private let memoryRepo: MemoryRepositoryProtocol
    
    init(memoryRepo: MemoryRepositoryProtocol) {
        self.memoryRepo = memoryRepo
        loadMemories()
    }
    
    func loadMemories() {
        // Fetch all except candidates (which are handled in JournalViewModel candidate review)
        let all = memoryRepo.getAllMemories()
        self.memories = all.filter { $0.status != .candidate }
        filterMemories()
    }
    
    func filterMemories() {
        if searchText.isEmpty {
            filteredMemories = memories
        } else {
            let lower = searchText.lowercased()
            filteredMemories = memories.filter { memory in
                memory.content.lowercased().contains(lower) ||
                memory.tags.contains(where: { $0.lowercased().contains(lower) })
            }
        }
    }
    
    func addNote(content: String, tags: [String]) {
        let note = Memory(
            type: .note,
            content: content,
            confidence: 1.0,
            tags: tags,
            status: .approved
        )
        _ = memoryRepo.saveMemory(note)
        loadMemories()
    }
    
    func updateMemory(_ memory: Memory) {
        var updated = memory
        updated.updatedAt = Date()
        _ = memoryRepo.saveMemory(updated)
        loadMemories()
    }
    
    func toggleMemoryActive(_ memory: Memory) {
        var updated = memory
        updated.status = (memory.status == .approved) ? .disabled : .approved
        updated.updatedAt = Date()
        _ = memoryRepo.saveMemory(updated)
        loadMemories()
    }
    
    func deleteMemory(id: String) {
        _ = memoryRepo.deleteMemory(id: id)
        loadMemories()
    }
    
    // MARK: - Export / Import
    
    func exportMemories() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        do {
            let data = try encoder.encode(memories)
            return String(data: data, encoding: .utf8) ?? "[]"
        } catch {
            AppLogger.database.error("Failed to export memories: \(error.localizedDescription)")
            return "[]"
        }
    }
}
