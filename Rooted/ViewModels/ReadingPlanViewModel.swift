import Foundation
import Combine

class ReadingPlanViewModel: ObservableObject {
    @Published var canonicalProgress: PlanProgress?
    @Published var blendProgress: PlanProgress?
    @Published var streak: ReadingStreak = ReadingStreak()
    
    @Published var canonicalPlan: [DailyReading] = []
    @Published var blendPlan: [DailyReading] = []
    
    private let readingPlanRepo: ReadingPlanRepositoryProtocol
    private let bibleRepo: BibleRepositoryProtocol
    
    private let bookDefs: [BookDef] = [
        BookDef(name: "Genesis", chapters: 50), BookDef(name: "Exodus", chapters: 40),
        BookDef(name: "Leviticus", chapters: 27), BookDef(name: "Numbers", chapters: 36),
        BookDef(name: "Deuteronomy", chapters: 34), BookDef(name: "Joshua", chapters: 24),
        BookDef(name: "Judges", chapters: 21), BookDef(name: "Ruth", chapters: 4),
        BookDef(name: "1 Samuel", chapters: 31), BookDef(name: "2 Samuel", chapters: 24),
        BookDef(name: "1 Kings", chapters: 22), BookDef(name: "2 Kings", chapters: 25),
        BookDef(name: "1 Chronicles", chapters: 29), BookDef(name: "2 Chronicles", chapters: 36),
        BookDef(name: "Ezra", chapters: 10), BookDef(name: "Nehemiah", chapters: 13),
        BookDef(name: "Esther", chapters: 10), BookDef(name: "Job", chapters: 42),
        BookDef(name: "Psalms", chapters: 150), BookDef(name: "Proverbs", chapters: 31),
        BookDef(name: "Ecclesiastes", chapters: 12), BookDef(name: "Song of Solomon", chapters: 8),
        BookDef(name: "Isaiah", chapters: 66), BookDef(name: "Jeremiah", chapters: 52),
        BookDef(name: "Lamentations", chapters: 5), BookDef(name: "Ezekiel", chapters: 48),
        BookDef(name: "Daniel", chapters: 12), BookDef(name: "Hosea", chapters: 14),
        BookDef(name: "Joel", chapters: 3), BookDef(name: "Amos", chapters: 9),
        BookDef(name: "Obadiah", chapters: 1), BookDef(name: "Jonah", chapters: 4),
        BookDef(name: "Micah", chapters: 7), BookDef(name: "Nahum", chapters: 3),
        BookDef(name: "Habakkuk", chapters: 3), BookDef(name: "Zephaniah", chapters: 3),
        BookDef(name: "Haggai", chapters: 2), BookDef(name: "Zechariah", chapters: 14),
        BookDef(name: "Malachi", chapters: 4),
        
        // NT
        BookDef(name: "Matthew", chapters: 28), BookDef(name: "Mark", chapters: 16),
        BookDef(name: "Luke", chapters: 24), BookDef(name: "John", chapters: 21),
        BookDef(name: "Acts", chapters: 28), BookDef(name: "Romans", chapters: 16),
        BookDef(name: "1 Corinthians", chapters: 16), BookDef(name: "2 Corinthians", chapters: 13),
        BookDef(name: "Galatians", chapters: 6), BookDef(name: "Ephesians", chapters: 6),
        BookDef(name: "Philippians", chapters: 4), BookDef(name: "Colossians", chapters: 4),
        BookDef(name: "1 Thessalonians", chapters: 5), BookDef(name: "2 Thessalonians", chapters: 3),
        BookDef(name: "1 Timothy", chapters: 6), BookDef(name: "2 Timothy", chapters: 4),
        BookDef(name: "Titus", chapters: 3), BookDef(name: "Philemon", chapters: 1),
        BookDef(name: "Hebrews", chapters: 13), BookDef(name: "James", chapters: 5),
        BookDef(name: "1 Peter", chapters: 5), BookDef(name: "2 Peter", chapters: 3),
        BookDef(name: "1 John", chapters: 5), BookDef(name: "2 John", chapters: 1),
        BookDef(name: "3 John", chapters: 1), BookDef(name: "Jude", chapters: 1),
        BookDef(name: "Revelation", chapters: 22)
    ]
    
    init(readingPlanRepo: ReadingPlanRepositoryProtocol, bibleRepo: BibleRepositoryProtocol) {
        self.readingPlanRepo = readingPlanRepo
        self.bibleRepo = bibleRepo
        
        generatePlans()
        loadProgress()
    }
    
    func loadProgress() {
        self.canonicalProgress = readingPlanRepo.getPlanProgress(planId: "canonical")
        self.blendProgress = readingPlanRepo.getPlanProgress(planId: "blend")
        self.streak = readingPlanRepo.getStreak()
    }
    
    func toggleChapter(planId: String, chapterRef: String) {
        // Parse "Book ChapterNum", e.g., "Genesis 1"
        guard let spaceIndex = chapterRef.lastIndex(of: " ") else { return }
        let book = String(chapterRef[..<spaceIndex])
        let chapterStr = String(chapterRef[spaceIndex...]).trimmingCharacters(in: .whitespaces)
        guard let chapter = Int(chapterStr) else { return }
        
        _ = readingPlanRepo.toggleChapter(planId: planId, book: book, chapter: chapter)
        loadProgress()
    }
    
    func isChapterCompleted(planId: String, chapterRef: String) -> Bool {
        if planId == "canonical" {
            return canonicalProgress?.completedChapters.contains(chapterRef) ?? false
        } else {
            return blendProgress?.completedChapters.contains(chapterRef) ?? false
        }
    }
    
    // MARK: - Plan Generators
    
    private func generatePlans() {
        // 1. Canonical Plan (Genesis -> Revelation sequentially)
        var allChapters: [String] = []
        for book in bookDefs {
            for ch in 1...book.chapters {
                allChapters.push("\(book.name) \(ch)")
            }
        }
        
        let totalChapters = allChapters.count
        let chaptersPerDay = Double(totalChapters) / 365.0
        
        var canonicalList: [DailyReading] = []
        for day in 1...365 {
            let start = Int(floor(Double(day - 1) * chaptersPerDay))
            let end = (day == 365) ? totalChapters : Int(floor(Double(day) * chaptersPerDay))
            let dayChapters = Array(allChapters[start..<end])
            
            if !dayChapters.isEmpty {
                let first = dayChapters[0]
                let last = dayChapters[dayChapters.count - 1]
                let display = dayChapters.count > 1 ? "\(first) - \(last.components(separatedBy: " ").last ?? "")" : first
                canonicalList.append(DailyReading(day: day, readings: [ReadingPlanItem(display: display, chapters: dayChapters)]))
            }
        }
        self.canonicalPlan = canonicalList
        
        // 2. OT / NT Mixed Plan (balanced daily blend)
        let otBooks = Array(bookDefs[0..<39])
        let ntBooks = Array(bookDefs[39...])
        
        func extractChapters(books: [BookDef]) -> [String] {
            var list: [String] = []
            for b in books {
                for ch in 1...b.chapters {
                    list.push("\(b.name) \(ch)")
                }
            }
            return list
        }
        
        let otChapters = extractChapters(books: otBooks)
        let ntChapters = extractChapters(books: ntBooks)
        
        let otPerDay = Double(otChapters.count) / 365.0
        let ntPerDay = Double(ntChapters.count) / 365.0
        
        var blendList: [DailyReading] = []
        for day in 1...365 {
            let otStart = Int(floor(Double(day - 1) * otPerDay))
            let otEnd = (day == 365) ? otChapters.count : Int(floor(Double(day) * otPerDay))
            
            let ntStart = Int(floor(Double(day - 1) * ntPerDay))
            let ntEnd = (day == 365) ? ntChapters.count : Int(floor(Double(day) * ntPerDay))
            
            let dayOT = Array(otChapters[otStart..<otEnd])
            let dayNT = Array(ntChapters[ntStart..<ntEnd])
            
            var items: [ReadingPlanItem] = []
            if !dayOT.isEmpty {
                let display = dayOT.count > 1 ? "\(dayOT[0]) - \(dayOT[dayOT.count - 1].components(separatedBy: " ").last ?? "")" : dayOT[0]
                items.append(ReadingPlanItem(display: display, chapters: dayOT))
            }
            if !dayNT.isEmpty {
                let display = dayNT.count > 1 ? "\(dayNT[0]) - \(dayNT[dayNT.count - 1].components(separatedBy: " ").last ?? "")" : dayNT[0]
                items.append(ReadingPlanItem(display: display, chapters: dayNT))
            }
            
            blendList.append(DailyReading(day: day, readings: items))
        }
        self.blendPlan = blendList
    }
    
    // Get progress percentage (0.0 to 1.0)
    func getPercentCompleted(planId: String) -> Double {
        let total = 1189.0
        if planId == "canonical" {
            let completed = Double(canonicalProgress?.completedChapters.count ?? 0)
            return completed / total
        } else {
            let completed = Double(blendProgress?.completedChapters.count ?? 0)
            return completed / total
        }
    }
}

private struct BookDef {
    let name: String
    let chapters: Int
}

// Helper Array extension to match push behavior
private extension Array {
    mutating func push(_ element: Element) {
        self.append(element)
    }
}
