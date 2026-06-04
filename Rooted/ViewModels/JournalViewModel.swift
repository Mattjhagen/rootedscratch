import Foundation
import Combine

class JournalViewModel: ObservableObject {
    @Published var entries: [JournalEntry] = []
    @Published var isGeneratingReflection: Bool = false
    @Published var currentReflection: AIReflection?
    @Published var activeCandidates: [Memory] = []
    @Published var reflectionError: String? = nil
    
    private let journalRepo: JournalRepositoryProtocol
    private let aiService: AIServiceProtocol
    private let memoryRepo: MemoryRepositoryProtocol
    
    init(
        journalRepo: JournalRepositoryProtocol,
        aiService: AIServiceProtocol,
        memoryRepo: MemoryRepositoryProtocol
    ) {
        self.journalRepo = journalRepo
        self.aiService = aiService
        self.memoryRepo = memoryRepo
        loadEntries()
        loadCandidates()
    }
    
    func loadEntries() {
        self.entries = journalRepo.getAllEntries()
    }
    
    func saveEntry(_ entry: JournalEntry) {
        _ = journalRepo.saveEntry(entry)
        loadEntries()
    }
    
    func deleteEntry(id: String) {
        _ = journalRepo.deleteEntry(id: id)
        loadEntries()
    }
    
    func loadCandidates() {
        self.activeCandidates = memoryRepo.getCandidates()
    }
    
    // MARK: - AI Reflection & Memory pipeline
    
    @MainActor
    func requestReflection(
        for entry: JournalEntry,
        selectedVerse: Verse?,
        userQuestion: String?
    ) async {
        isGeneratingReflection = true
        reflectionError = nil
        currentReflection = nil
        
        // Fetch approved memories if consent is enabled in Settings
        let consentEnabled = UserDefaults.standard.bool(forKey: "memoryConsentEnabled")
        let approvedMemories = consentEnabled ? memoryRepo.getActiveMemories() : []
        
        let verseRef = selectedVerse?.reference ?? "General Reflection"
        let verseText = selectedVerse?.text ?? ""
        
        do {
            let reflection = try await aiService.generateReflection(
                verseRef: verseRef,
                verseText: verseText,
                userQuestion: userQuestion,
                journalContext: entry.content,
                approvedMemories: approvedMemories
            )
            
            self.currentReflection = reflection
            
            // Save the reflection inside the journal entry in database
            var updatedEntry = entry
            updatedEntry.aiReflection = reflection
            _ = journalRepo.saveEntry(updatedEntry)
            loadEntries()
            
            // Trigger memory extraction if consent is enabled
            if consentEnabled {
                AppLogger.ai.log("Memory consent is active. Extracting memory candidates...")
                let candidates = try await aiService.extractMemoryCandidates(
                    journalContent: entry.content,
                    reflectionText: reflection.reflection
                )
                
                for var candidate in candidates {
                    // Link memory evidence to this journal entry id
                    candidate.evidence = entry.id
                    _ = memoryRepo.saveMemory(candidate)
                }
                
                loadCandidates()
            }
            
        } catch {
            AppLogger.ai.error("Error generating reflection: \(error.localizedDescription)")
            self.reflectionError = "Unable to connect to the AI. Please verify your connection and try again."
        }
        
        isGeneratingReflection = false
    }
    
    // MARK: - Memory Candidate Controls (dashboard bridges)
    
    func approveCandidate(_ memory: Memory) {
        var approved = memory
        approved.status = .approved
        approved.updatedAt = Date()
        _ = memoryRepo.saveMemory(approved)
        loadCandidates()
    }
    
    func rejectCandidate(_ memory: Memory) {
        var disabled = memory
        disabled.status = .disabled
        disabled.updatedAt = Date()
        _ = memoryRepo.saveMemory(disabled)
        loadCandidates()
    }
}
