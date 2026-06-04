import Foundation

class AppContainer {
    static let shared = AppContainer()
    
    // Core Database Manager
    let databaseManager: DatabaseManager
    
    // Repositories
    let bibleRepository: BibleRepositoryProtocol
    let journalRepository: JournalRepositoryProtocol
    let readingPlanRepository: ReadingPlanRepositoryProtocol
    let memoryRepository: MemoryRepositoryProtocol
    
    // Services
    let aiService: AIServiceProtocol
    let notificationService: NotificationServiceProtocol
    
    // ViewModels
    let bibleViewModel: BibleViewModel
    let journalViewModel: JournalViewModel
    let memoryViewModel: MemoryViewModel
    let readingPlanViewModel: ReadingPlanViewModel
    let settingsViewModel: SettingsViewModel
    
    private init() {
        // 1. Initialize core SQLite connection
        let db = DatabaseManager.shared
        self.databaseManager = db
        
        // 2. Initialize Repositories
        let bibleRepo = BibleRepository()
        self.bibleRepository = bibleRepo
        
        let journalRepo = JournalRepository()
        self.journalRepository = journalRepo
        
        let readingRepo = ReadingPlanRepository()
        self.readingPlanRepository = readingRepo
        
        let memoryRepo = MemoryRepository()
        self.memoryRepository = memoryRepo
        
        // 3. Initialize Services
        let notificationServ = NotificationService()
        self.notificationService = notificationServ
        
        let aiServ = AIService(memoryRepo: memoryRepo)
        self.aiService = aiServ
        
        // 4. Initialize ViewModels
        self.bibleViewModel = BibleViewModel(bibleRepo: bibleRepo)
        self.journalViewModel = JournalViewModel(
            journalRepo: journalRepo,
            aiService: aiServ,
            memoryRepo: memoryRepo
        )
        self.memoryViewModel = MemoryViewModel(memoryRepo: memoryRepo)
        self.readingPlanViewModel = ReadingPlanViewModel(
            readingPlanRepo: readingRepo,
            bibleRepo: bibleRepo
        )
        self.settingsViewModel = SettingsViewModel(
            memoryRepo: memoryRepo,
            journalRepo: journalRepo,
            readingPlanRepo: readingRepo,
            notificationService: notificationServ
        )
    }
}
