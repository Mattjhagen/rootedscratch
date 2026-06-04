import Foundation
import Combine
import UserNotifications

class SettingsViewModel: ObservableObject {
    @Published var memoryConsentEnabled: Bool {
        didSet {
            UserDefaults.standard.set(memoryConsentEnabled, forKey: "memoryConsentEnabled")
            if !memoryConsentEnabled {
                // Clear any existing candidate observations and disabled observations to respect privacy fully
                _ = memoryRepo.clearAll()
            }
        }
    }
    
    @Published var aiConsentEnabled: Bool {
        didSet {
            UserDefaults.standard.set(aiConsentEnabled, forKey: "aiConsentEnabled")
        }
    }
    
    @Published var notificationsEnabled: Bool = false {
        didSet {
            toggleNotifications()
        }
    }
    
    @Published var reminderHour: Int = 8 {
        didSet {
            UserDefaults.standard.set(reminderHour, forKey: "reminderHour")
            updateReminderSchedule()
        }
    }
    @Published var reminderMinute: Int = 0 {
        didSet {
            UserDefaults.standard.set(reminderMinute, forKey: "reminderMinute")
            updateReminderSchedule()
        }
    }
    
    private let memoryRepo: MemoryRepositoryProtocol
    private let journalRepo: JournalRepositoryProtocol
    private let readingPlanRepo: ReadingPlanRepositoryProtocol
    private let notificationService: NotificationServiceProtocol
    
    init(
        memoryRepo: MemoryRepositoryProtocol,
        journalRepo: JournalRepositoryProtocol,
        readingPlanRepo: ReadingPlanRepositoryProtocol,
        notificationService: NotificationServiceProtocol
    ) {
        self.memoryRepo = memoryRepo
        self.journalRepo = journalRepo
        self.readingPlanRepo = readingPlanRepo
        self.notificationService = notificationService
        
        // Defaults: Privacy first. Consent is explicitly OFF by default
        self.memoryConsentEnabled = UserDefaults.standard.object(forKey: "memoryConsentEnabled") as? Bool ?? false
        self.aiConsentEnabled = UserDefaults.standard.object(forKey: "aiConsentEnabled") as? Bool ?? false
        
        self.reminderHour = UserDefaults.standard.integer(forKey: "reminderHour") == 0 ? 8 : UserDefaults.standard.integer(forKey: "reminderHour")
        self.reminderMinute = UserDefaults.standard.integer(forKey: "reminderMinute")
        
        Task {
            await checkNotificationPermission()
        }
    }
    
    func checkNotificationPermission() async {
        let status = await notificationService.checkPermissionStatus()
        DispatchQueue.main.async {
            self.notificationsEnabled = (status == .authorized)
        }
    }
    
    func requestNotificationPermission() async -> Bool {
        let granted = await notificationService.requestPermission()
        DispatchQueue.main.async {
            self.notificationsEnabled = granted
            if granted {
                self.updateReminderSchedule()
            }
        }
        return granted
    }
    
    private func toggleNotifications() {
        if notificationsEnabled {
            updateReminderSchedule()
        } else {
            notificationService.cancelReminder(id: "daily_plan_reminder")
        }
    }
    
    private func updateReminderSchedule() {
        guard notificationsEnabled else { return }
        
        notificationService.scheduleDailyReminder(
            id: "daily_plan_reminder",
            title: "Rooted Daily Reflection",
            body: "Your daily Scripture and reading plan are waiting for you.",
            hour: reminderHour,
            minute: reminderMinute
        )
    }
    
    // MARK: - Export / Wipe operations (Privacy)
    
    func exportUserData() -> String? {
        let allJournals = journalRepo.getAllEntries()
        let allMemories = memoryRepo.getAllMemories()
        
        struct ExportBundle: Codable {
            let exportedAt: String
            let journals: [JournalEntry]
            let memories: [Memory]
        }
        
        let bundle = ExportBundle(
            exportedAt: ISO8601DateFormatter().string(from: Date()),
            journals: allJournals,
            memories: allMemories
        )
        
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        
        do {
            let data = try encoder.encode(bundle)
            return String(data: data, encoding: .utf8)
        } catch {
            AppLogger.database.error("Failed to export user bundle: \(error.localizedDescription)")
            return nil
        }
    }
    
    func wipeAllUserData() {
        // 1. Clear database tables
        let db = DatabaseManager.shared
        db.executeRaw(sql: "DELETE FROM journal_entries;")
        db.executeRaw(sql: "DELETE FROM reading_progress;")
        db.executeRaw(sql: "DELETE FROM highlights;")
        db.executeRaw(sql: "DELETE FROM bookmarks;")
        db.executeRaw(sql: "DELETE FROM memories;")
        db.executeRaw(sql: "UPDATE streaks SET current_streak = 0, longest_streak = 0, last_read_date = NULL WHERE id = 1;")
        
        // 2. Reset local user defaults consents to OFF (default)
        memoryConsentEnabled = false
        aiConsentEnabled = false
        notificationsEnabled = false
        
        // 3. Cancel reminders
        notificationService.cancelReminder(id: "daily_plan_reminder")
        
        AppLogger.database.log("Successfully wiped all user data.")
    }
}
