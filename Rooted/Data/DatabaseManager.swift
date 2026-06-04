import Foundation
import SQLite3

class DatabaseManager {
    static let shared = DatabaseManager()
    
    private var db: OpaquePointer?
    private let dbName = "rooted.db"
    
    // SQLite destructor type mapping for safety
    private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    
    init() {
        openDatabase()
    }
    
    deinit {
        if db != nil {
            sqlite3_close(db)
        }
    }
    
    private func openDatabase() {
        let fileManager = FileManager.default
        do {
            let documentsURL = try fileManager.url(
                for: .documentDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let dbURL = documentsURL.appendingPathComponent(dbName)
            AppLogger.database.log("Opening SQLite database at \(dbURL.path)")
            
            if sqlite3_open(dbURL.path, &db) != SQLITE_OK {
                AppLogger.database.error("Failed to open database at path: \(dbURL.path)")
            }
        } catch {
            AppLogger.database.error("Failed to resolve document directory: \(error.localizedDescription)")
        }
    }
    
    func initializeDatabase() {
        createTables()
        
        // Load the Bible asynchronously if not already initialized
        Task {
            await importBibleIfNeed()
        }
    }
    
    private func createTables() {
        let migrationSql = """
        CREATE TABLE IF NOT EXISTS verses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            book TEXT NOT NULL,
            chapter INTEGER NOT NULL,
            verse INTEGER NOT NULL,
            text TEXT NOT NULL,
            translation TEXT NOT NULL
        );
        CREATE INDEX IF NOT EXISTS idx_verses_lookup ON verses(translation, book, chapter, verse);
        CREATE INDEX IF NOT EXISTS idx_verses_search ON verses(text);

        CREATE TABLE IF NOT EXISTS journal_entries (
            id TEXT PRIMARY KEY,
            title TEXT,
            content TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            attached_verses TEXT,
            reading_plan_ref TEXT,
            ai_reflection TEXT
        );

        CREATE TABLE IF NOT EXISTS reading_progress (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            plan_id TEXT NOT NULL,
            book TEXT NOT NULL,
            chapter INTEGER NOT NULL,
            completed_at TEXT NOT NULL
        );
        CREATE UNIQUE INDEX IF NOT EXISTS idx_progress_unique ON reading_progress(plan_id, book, chapter);

        CREATE TABLE IF NOT EXISTS streaks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            current_streak INTEGER DEFAULT 0,
            longest_streak INTEGER DEFAULT 0,
            last_read_date TEXT
        );

        CREATE TABLE IF NOT EXISTS memories (
            id TEXT PRIMARY KEY,
            type TEXT NOT NULL,
            content TEXT NOT NULL,
            confidence REAL NOT NULL,
            evidence TEXT,
            tags TEXT,
            reason TEXT,
            status TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
        );
        """
        
        executeRaw(sql: migrationSql)
        AppLogger.database.log("Database tables checked / migrated successfully.")
    }
    
    // MARK: - Core Execution Helpers
    
    func executeRaw(sql: String) {
        var errorMessage: UnsafeMutablePointer<Int8>?
        if sqlite3_exec(db, sql, nil, nil, &errorMessage) != SQLITE_OK {
            let error = String(cString: errorMessage!)
            AppLogger.database.error("SQL raw execution error: \(error)")
            sqlite3_free(errorMessage)
        }
    }
    
    func execute(sql: String, params: [Any] = []) -> Bool {
        var statement: OpaquePointer?
        
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            logError(action: "prepare statement for execute: \(sql)")
            return false
        }
        
        defer { sqlite3_finalize(statement) }
        
        bindParameters(statement: statement, params: params)
        
        let result = sqlite3_step(statement)
        if result == SQLITE_DONE || result == SQLITE_ROW {
            return true
        } else {
            logError(action: "step execute: \(sql)")
            return false
        }
    }
    
    func query(sql: String, params: [Any] = []) -> [[String: Any]] {
        var statement: OpaquePointer?
        var results: [[String: Any]] = []
        
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            logError(action: "prepare statement for query: \(sql)")
            return []
        }
        
        defer { sqlite3_finalize(statement) }
        
        bindParameters(statement: statement, params: params)
        
        while sqlite3_step(statement) == SQLITE_ROW {
            var row: [String: Any] = [:]
            let columnCount = sqlite3_column_count(statement)
            
            for i in 0..<columnCount {
                let name = String(cString: sqlite3_column_name(statement, i))
                let type = sqlite3_column_type(statement, i)
                
                switch type {
                case SQLITE_INTEGER:
                    row[name] = Int(sqlite3_column_int64(statement, i))
                case SQLITE_FLOAT:
                    row[name] = sqlite3_column_double(statement, i)
                case SQLITE_TEXT:
                    if let cString = sqlite3_column_text(statement, i) {
                        row[name] = String(cString: cString)
                    } else {
                        row[name] = ""
                    }
                case SQLITE_NULL:
                    row[name] = NSNull()
                default:
                    if let cString = sqlite3_column_text(statement, i) {
                        row[name] = String(cString: cString)
                    }
                }
            }
            results.append(row)
        }
        
        return results
    }
    
    private func bindParameters(statement: OpaquePointer?, params: [Any]) {
        for (index, param) in params.enumerated() {
            let bindIndex = Int32(index + 1)
            
            if let stringVal = param as? String {
                sqlite3_bind_text(statement, bindIndex, stringVal, -1, SQLITE_TRANSIENT)
            } else if let intVal = param as? Int {
                sqlite3_bind_int64(statement, bindIndex, Int64(intVal))
            } else if let doubleVal = param as? Double {
                sqlite3_bind_double(statement, bindIndex, doubleVal)
            } else if let boolVal = param as? Bool {
                sqlite3_bind_int(statement, bindIndex, boolVal ? 1 : 0)
            } else if param is NSNull {
                sqlite3_bind_null(statement, bindIndex)
            } else {
                sqlite3_bind_text(statement, bindIndex, "\(param)", -1, SQLITE_TRANSIENT)
            }
        }
    }
    
    private func logError(action: String) {
        if let err = sqlite3_errmsg(db) {
            let msg = String(cString: err)
            AppLogger.database.error("SQLite failure during \(action) — \(msg)")
        }
    }
    
    // MARK: - Bible Loading logic
    
    private func importBibleIfNeed() async {
        let countQuery = query(sql: "SELECT count(*) as count FROM verses WHERE translation = 'WEB'")
        if let countMap = countQuery.first, let count = countMap["count"] as? Int, count > 30000 {
            AppLogger.database.log("Bible is already initialized with \(count) verses.")
            return
        }
        
        AppLogger.database.log("Bible not initialized. Starting import...")
        
        // Find bibleFull.json in Bundle
        guard let path = Bundle.main.path(forResource: "bibleFull", ofType: "json") else {
            AppLogger.database.error("Could not find bibleFull.json in app resources.")
            return
        }
        
        do {
            let data = try Data(contentsOf: URL(fileURLWithPath: path))
            let decoder = JSONDecoder()
            
            // Decoders for matching JS structure
            struct BookJSON: Codable {
                let abbrev: String
                let chapters: [[String]]
            }
            struct FullBibleJSON: Codable {
                let books: [BookJSON]
            }
            
            let parsed = try decoder.decode(FullBibleJSON.self, from: data)
            let mapping = BOOK_MAPPING
            
            AppLogger.database.log("Parsed bibleFull.json successfully. Found \(parsed.books.count) books.")
            
            // Start transaction
            executeRaw(sql: "BEGIN TRANSACTION;")
            
            for bookObj in parsed.books {
                let abbrev = bookObj.abbrev
                let bookName = mapping[abbrev] ?? abbrev.capitalized
                
                for (chIdx, chapterVerses) in bookObj.chapters.enumerated() {
                    let chapterNum = chIdx + 1
                    for (vIdx, verseText) in chapterVerses.enumerated() {
                        let verseNum = vIdx + 1
                        _ = execute(
                            sql: "INSERT INTO verses (book, chapter, verse, text, translation) VALUES (?, ?, ?, ?, ?);",
                            params: [bookName, chapterNum, verseNum, verseText, "WEB"]
                        )
                    }
                }
            }
            
            executeRaw(sql: "COMMIT;")
            AppLogger.database.log("Imported full Bible into SQLite successfully.")
            
        } catch {
            executeRaw(sql: "ROLLBACK;")
            AppLogger.database.error("Failed to import Bible: \(error.localizedDescription)")
        }
    }
}

// Simple fallback mapping if we can't load the constant file
private let BOOK_MAPPING: [String: String] = [
    "gn": "Genesis", "ex": "Exodus", "lv": "Leviticus", "nm": "Numbers", "dt": "Deuteronomy",
    "js": "Joshua", "jud": "Judges", "rt": "Ruth", "1sm": "1 Samuel", "2sm": "2 Samuel",
    "1kgs": "1 Kings", "2kgs": "2 Kings", "1ch": "1 Chronicles", "2ch": "2 Chronicles",
    "ezr": "Ezra", "ne": "Nehemiah", "et": "Esther", "job": "Job", "ps": "Psalms", "prv": "Proverbs",
    "ec": "Ecclesiastes", "so": "Song of Solomon", "is": "Isaiah", "jr": "Jeremiah", "lm": "Lamentations",
    "ez": "Ezekiel", "dn": "Daniel", "ho": "Hosea", "jl": "Joel", "am": "Amos", "ob": "Obadiah",
    "jn": "Jonah", "mi": "Micah", "na": "Nahum", "hk": "Habakkuk", "zp": "Zephaniah", "hg": "Haggai",
    "zc": "Zechariah", "ml": "Malachi", "mt": "Matthew", "mk": "Mark", "lk": "Luke", "jo": "John",
    "act": "Acts", "rm": "Romans", "1co": "1 Corinthians", "2co": "2 Corinthians", "gl": "Galatians",
    "eph": "Ephesians", "ph": "Philippians", "cl": "Colossians", "1ts": "1 Thessalonians",
    "2ts": "2 Thessalonians", "1tm": "1 Timothy", "2tm": "2 Timothy", "tt": "Titus",
    "phm": "Philemon", "hb": "Hebrews", "jm": "James", "1pe": "1 Peter", "2pe": "2 Peter",
    "1jo": "1 John", "2jo": "2 John", "3jo": "3 John", "jd": "Jude", "re": "Revelation"
]
