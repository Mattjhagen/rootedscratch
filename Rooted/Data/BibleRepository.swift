import Foundation

protocol BibleRepositoryProtocol {
    func getVerse(book: String, chapter: Int, verse: Int) -> Verse?
    func getChapter(book: String, chapter: Int) -> [Verse]
    func searchVerses(query: String) -> [Verse]
    
    func addHighlight(book: String, chapter: Int, verse: Int, color: String)
    func removeHighlight(book: String, chapter: Int, verse: Int)
    func getHighlights() -> [String: String] // Key: "Book Chapter:Verse", Value: ColorHex
    
    func toggleBookmark(book: String, chapter: Int, verse: Int)
    func isBookmarked(book: String, chapter: Int, verse: Int) -> Bool
    func getBookmarks() -> [Verse]
}

class BibleRepository: BibleRepositoryProtocol {
    private let db = DatabaseManager.shared
    
    init() {
        // Ensure bookmark and highlight tables exist
        db.executeRaw(sql: """
        CREATE TABLE IF NOT EXISTS highlights (
            book TEXT NOT NULL,
            chapter INTEGER NOT NULL,
            verse INTEGER NOT NULL,
            color TEXT NOT NULL,
            created_at TEXT NOT NULL,
            PRIMARY KEY (book, chapter, verse)
        );
        CREATE TABLE IF NOT EXISTS bookmarks (
            book TEXT NOT NULL,
            chapter INTEGER NOT NULL,
            verse INTEGER NOT NULL,
            created_at TEXT NOT NULL,
            PRIMARY KEY (book, chapter, verse)
        );
        """)
    }
    
    func getVerse(book: String, chapter: Int, verse: Int) -> Verse? {
        let sql = "SELECT id, book, chapter, verse, text, translation FROM verses WHERE book = ? AND chapter = ? AND verse = ? LIMIT 1;"
        let results = db.query(sql: sql, params: [book, chapter, verse])
        guard let row = results.first else { return nil }
        return parseVerse(row: row)
    }
    
    func getChapter(book: String, chapter: Int) -> [Verse] {
        let sql = "SELECT id, book, chapter, verse, text, translation FROM verses WHERE book = ? AND chapter = ? ORDER BY verse ASC;"
        let results = db.query(sql: sql, params: [book, chapter])
        return results.compactMap { parseVerse(row: $0) }
    }
    
    func searchVerses(query: String) -> [Verse] {
        let sql = "SELECT id, book, chapter, verse, text, translation FROM verses WHERE text LIKE ? ORDER BY id ASC LIMIT 100;"
        let results = db.query(sql: sql, params: ["%\(query)%"])
        return results.compactMap { parseVerse(row: $0) }
    }
    
    // MARK: - Highlights
    
    func addHighlight(book: String, chapter: Int, verse: Int, color: String) {
        let dateStr = ISO8601DateFormatter().string(from: Date())
        let sql = "INSERT OR REPLACE INTO highlights (book, chapter, verse, color, created_at) VALUES (?, ?, ?, ?, ?);"
        _ = db.execute(sql: sql, params: [book, chapter, verse, color, dateStr])
    }
    
    func removeHighlight(book: String, chapter: Int, verse: Int) {
        let sql = "DELETE FROM highlights WHERE book = ? AND chapter = ? AND verse = ?;"
        _ = db.execute(sql: sql, params: [book, chapter, verse])
    }
    
    func getHighlights() -> [String: String] {
        let sql = "SELECT book, chapter, verse, color FROM highlights;"
        let results = db.query(sql: sql)
        var dict: [String: String] = [:]
        for row in results {
            if let book = row["book"] as? String,
               let chapter = row["chapter"] as? Int,
               let verse = row["verse"] as? Int,
               let color = row["color"] as? String {
                dict["\(book) \(chapter):\(verse)"] = color
            }
        }
        return dict
    }
    
    // MARK: - Bookmarks
    
    func toggleBookmark(book: String, chapter: Int, verse: Int) {
        if isBookmarked(book: book, chapter: chapter, verse: verse) {
            let sql = "DELETE FROM bookmarks WHERE book = ? AND chapter = ? AND verse = ?;"
            _ = db.execute(sql: sql, params: [book, chapter, verse])
        } else {
            let dateStr = ISO8601DateFormatter().string(from: Date())
            let sql = "INSERT INTO bookmarks (book, chapter, verse, created_at) VALUES (?, ?, ?, ?);"
            _ = db.execute(sql: sql, params: [book, chapter, verse, dateStr])
        }
    }
    
    func isBookmarked(book: String, chapter: Int, verse: Int) -> Bool {
        let sql = "SELECT 1 FROM bookmarks WHERE book = ? AND chapter = ? AND verse = ? LIMIT 1;"
        let results = db.query(sql: sql, params: [book, chapter, verse])
        return !results.isEmpty
    }
    
    func getBookmarks() -> [Verse] {
        let sql = """
        SELECT v.id, v.book, v.chapter, v.verse, v.text, v.translation 
        FROM bookmarks b 
        JOIN verses v ON b.book = v.book AND b.chapter = v.chapter AND b.verse = v.verse 
        ORDER BY b.created_at DESC;
        """
        let results = db.query(sql: sql)
        return results.compactMap { parseVerse(row: $0) }
    }
    
    // MARK: - Helpers
    
    private func parseVerse(row: [String: Any]) -> Verse? {
        guard let book = row["book"] as? String,
              let chapter = row["chapter"] as? Int,
              let verse = row["verse"] as? Int,
              let text = row["text"] as? String,
              let translation = row["translation"] as? String else {
            return nil
        }
        let id = row["id"] as? Int
        return Verse(id: id, book: book, chapter: chapter, verse: verse, text: text, translation: translation)
    }
}
