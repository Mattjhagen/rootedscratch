import Foundation

protocol ReadingPlanRepositoryProtocol {
    func getPlanProgress(planId: String) -> PlanProgress
    func toggleChapter(planId: String, book: String, chapter: Int) -> Bool
    func isChapterCompleted(planId: String, book: String, chapter: Int) -> Bool
    func getStreak() -> ReadingStreak
    func getAnalytics() -> [String: Any]
}

class ReadingPlanRepository: ReadingPlanRepositoryProtocol {
    private let db = DatabaseManager.shared
    private let dateFormatter: ISO8601DateFormatter
    private let localDateFormatter: DateFormatter
    
    init() {
        self.dateFormatter = ISO8601DateFormatter()
        self.localDateFormatter = DateFormatter()
        self.localDateFormatter.dateFormat = "yyyy-MM-dd"
        self.localDateFormatter.timeZone = TimeZone.current
        
        // Ensure streak table is seeded
        let check = db.query(sql: "SELECT count(*) as count FROM streaks;")
        if let first = check.first, let count = first["count"] as? Int, count == 0 {
            _ = db.execute(sql: "INSERT INTO streaks (current_streak, longest_streak, last_read_date) VALUES (0, 0, NULL);")
        }
    }
    
    func getPlanProgress(planId: String) -> PlanProgress {
        let sql = "SELECT book, chapter, completed_at FROM reading_progress WHERE plan_id = ?;"
        let results = db.query(sql: sql, params: [planId])
        
        var completed: Set<String> = []
        var earliestDate: Date = Date()
        var latestDate: Date? = nil
        
        for row in results {
            if let book = row["book"] as? String,
               let chapter = row["chapter"] as? Int {
                completed.insert("\(book) \(chapter)")
            }
            if let completedStr = row["completed_at"] as? String,
               let completedDate = dateFormatter.date(from: completedStr) {
                if completedDate < earliestDate {
                    earliestDate = completedDate
                }
                if latestDate == nil || completedDate > latestDate! {
                    latestDate = completedDate
                }
            }
        }
        
        return PlanProgress(
            planId: planId,
            completedChapters: completed,
            startDate: earliestDate,
            lastReadDate: latestDate
        )
    }
    
    func toggleChapter(planId: String, book: String, chapter: Int) -> Bool {
        let isCompleted = isChapterCompleted(planId: planId, book: book, chapter: chapter)
        
        if isCompleted {
            // Remove progress
            let sql = "DELETE FROM reading_progress WHERE plan_id = ? AND book = ? AND chapter = ?;"
            let success = db.execute(sql: sql, params: [planId, book, chapter])
            return success
        } else {
            // Insert progress
            let nowStr = dateFormatter.string(from: Date())
            let sql = "INSERT OR REPLACE INTO reading_progress (plan_id, book, chapter, completed_at) VALUES (?, ?, ?, ?);"
            let success = db.execute(sql: sql, params: [planId, book, chapter, nowStr])
            if success {
                _ = updateStreakAfterReading()
            }
            return success
        }
    }
    
    func isChapterCompleted(planId: String, book: String, chapter: Int) -> Bool {
        let sql = "SELECT 1 FROM reading_progress WHERE plan_id = ? AND book = ? AND chapter = ? LIMIT 1;"
        let results = db.query(sql: sql, params: [planId, book, chapter])
        return !results.isEmpty
    }
    
    // MARK: - Streaks Management
    
    func getStreak() -> ReadingStreak {
        let sql = "SELECT current_streak, longest_streak, last_read_date FROM streaks LIMIT 1;"
        let results = db.query(sql: sql)
        guard let row = results.first else {
            return ReadingStreak()
        }
        
        let current = row["current_streak"] as? Int ?? 0
        let longest = row["longest_streak"] as? Int ?? 0
        let lastReadDateString = row["last_read_date"] as? String
        
        // Check if streak is broken (more than 1 day has passed since last read date)
        if let lastReadStr = lastReadDateString, let lastReadDate = localDateFormatter.date(from: lastReadStr) {
            let calendar = Calendar.current
            let startOfToday = calendar.startOfDay(for: Date())
            let startOfLastRead = calendar.startOfDay(for: lastReadDate)
            
            let components = calendar.dateComponents([.day], from: startOfLastRead, to: startOfToday)
            if let days = components.day, days > 1 {
                // Streak broken! Reset current streak in database
                _ = db.execute(sql: "UPDATE streaks SET current_streak = 0 WHERE id = 1;")
                return ReadingStreak(currentStreak: 0, longestStreak: longest, lastReadDateString: lastReadDateString)
            }
        }
        
        return ReadingStreak(currentStreak: current, longestStreak: longest, lastReadDateString: lastReadDateString)
    }
    
    private func updateStreakAfterReading() -> ReadingStreak {
        let streak = getStreak()
        let todayStr = localDateFormatter.string(from: Date())
        
        // If already read today, streak is unaffected
        if streak.lastReadDateString == todayStr {
            return streak
        }
        
        var newCurrent = streak.currentStreak
        let newLongest = streak.longestStreak
        
        if let lastReadStr = streak.lastReadDateString, let lastReadDate = localDateFormatter.date(from: lastReadStr) {
            let calendar = Calendar.current
            let startOfToday = calendar.startOfDay(for: Date())
            let startOfLastRead = calendar.startOfDay(for: lastReadDate)
            let components = calendar.dateComponents([.day], from: startOfLastRead, to: startOfToday)
            
            if let days = components.day, days == 1 {
                // Consecutive day
                newCurrent += 1
            } else {
                // Gap was more than 1 day or reset earlier
                newCurrent = 1
            }
        } else {
            // First time reading
            newCurrent = 1
        }
        
        let updatedLongest = max(newCurrent, newLongest)
        
        _ = db.execute(
            sql: "UPDATE streaks SET current_streak = ?, longest_streak = ?, last_read_date = ? WHERE id = 1;",
            params: [newCurrent, updatedLongest, todayStr]
        )
        
        return ReadingStreak(currentStreak: newCurrent, longestStreak: updatedLongest, lastReadDateString: todayStr)
    }
    
    // MARK: - Analytics
    
    func getAnalytics() -> [String: Any] {
        let totalCanonical = 1189 // Total chapters in KJV/WEB
        
        let countSql = "SELECT count(*) as count FROM reading_progress WHERE plan_id = 'canonical';"
        let countRes = db.query(sql: countSql)
        let completedCanonical = countRes.first?["count"] as? Int ?? 0
        
        let blendSql = "SELECT count(*) as count FROM reading_progress WHERE plan_id = 'blend';"
        let blendRes = db.query(sql: blendSql)
        let completedBlend = blendRes.first?["count"] as? Int ?? 0
        
        let streak = getStreak()
        
        return [
            "completedCanonical": completedCanonical,
            "totalCanonical": totalCanonical,
            "completedBlend": completedBlend,
            "currentStreak": streak.currentStreak,
            "longestStreak": streak.longestStreak
        ]
    }
}
