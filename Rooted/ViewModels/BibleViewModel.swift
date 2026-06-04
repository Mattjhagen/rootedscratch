import Foundation
import Combine

class BibleViewModel: ObservableObject {
    @Published var selectedBook: String = "Genesis" {
        didSet {
            selectedChapter = 1
            loadChapter()
        }
    }
    @Published var selectedChapter: Int = 1 {
        didSet {
            loadChapter()
        }
    }
    
    @Published var currentVerses: [Verse] = []
    @Published var highlights: [String: String] = [:] // Key: "Book Chapter:Verse", Value: ColorHex
    @Published var bookmarkedVerses: [Verse] = []
    
    @Published var searchQuery: String = "" {
        didSet {
            if searchQuery.count > 2 {
                performSearch()
            } else {
                searchResults = []
            }
        }
    }
    @Published var searchResults: [Verse] = []
    
    private let bibleRepo: BibleRepositoryProtocol
    
    let books = [
        "Genesis", "Exodus", "Leviticus", "Numbers", "Deuteronomy",
        "Joshua", "Judges", "Ruth", "1 Samuel", "2 Samuel",
        "1 Kings", "2 Kings", "1 Chronicles", "2 Chronicles",
        "Ezra", "Nehemiah", "Esther", "Job", "Psalms", "Proverbs",
        "Ecclesiastes", "Song of Solomon", "Isaiah", "Jeremiah", "Lamentations",
        "Ezekiel", "Daniel", "Hosea", "Joel", "Amos", "Obadiah",
        "Jonah", "Micah", "Nahum", "Habakkuk", "Zephaniah", "Haggai",
        "Zechariah", "Malachi", "Matthew", "Mark", "Luke", "John",
        "Acts", "Romans", "1 Corinthians", "2 Corinthians", "Galatians",
        "Ephesians", "Philippians", "Colossians", "1 Thessalonians",
        "2 Thessalonians", "1 Timothy", "2 Timothy", "Titus",
        "Philemon", "Hebrews", "James", "1 Peter", "2 Peter",
        "1 John", "2 John", "3 John", "Jude", "Revelation"
    ]
    
    init(bibleRepo: BibleRepositoryProtocol) {
        self.bibleRepo = bibleRepo
        loadChapter()
        loadHighlights()
        loadBookmarks()
    }
    
    func loadChapter() {
        // Run in background if database not loaded, otherwise sync is fine
        let verses = bibleRepo.getChapter(book: selectedBook, chapter: selectedChapter)
        
        // SQLite might be loading asynchronously on first launch, so if empty let's wait/retry
        if verses.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.loadChapter()
            }
        } else {
            self.currentVerses = verses
        }
    }
    
    func performSearch() {
        searchResults = bibleRepo.searchVerses(query: searchQuery)
    }
    
    func toggleHighlight(verse: Verse, colorHex: String) {
        let key = "\(verse.book) \(verse.chapter):\(verse.verse)"
        if highlights[key] == colorHex {
            highlights.removeValue(forKey: key)
            bibleRepo.removeHighlight(book: verse.book, chapter: verse.chapter, verse: verse.verse)
        } else {
            highlights[key] = colorHex
            bibleRepo.addHighlight(book: verse.book, chapter: verse.chapter, verse: verse.verse, color: colorHex)
        }
    }
    
    func removeHighlight(verse: Verse) {
        let key = "\(verse.book) \(verse.chapter):\(verse.verse)"
        highlights.removeValue(forKey: key)
        bibleRepo.removeHighlight(book: verse.book, chapter: verse.chapter, verse: verse.verse)
    }
    
    func toggleBookmark(verse: Verse) {
        bibleRepo.toggleBookmark(book: verse.book, chapter: verse.chapter, verse: verse.verse)
        loadBookmarks()
    }
    
    func isBookmarked(verse: Verse) -> Bool {
        return bibleRepo.isBookmarked(book: verse.book, chapter: verse.chapter, verse: verse.verse)
    }
    
    func loadHighlights() {
        self.highlights = bibleRepo.getHighlights()
    }
    
    func loadBookmarks() {
        self.bookmarkedVerses = bibleRepo.getBookmarks()
    }
    
    // Helper to get number of chapters in current book
    func getChapterCount() -> Int {
        // Fallback or count based on a hardcoded list of chapter counts for standard KJV books
        let index = books.firstIndex(of: selectedBook) ?? 0
        return chapterCounts[index]
    }
    
    func nextChapter() {
        let maxChapters = getChapterCount()
        if selectedChapter < maxChapters {
            selectedChapter += 1
        } else {
            let bookIndex = books.firstIndex(of: selectedBook) ?? 0
            if bookIndex < books.count - 1 {
                selectedBook = books[bookIndex + 1]
                selectedChapter = 1
            }
        }
    }
    
    func prevChapter() {
        if selectedChapter > 1 {
            selectedChapter -= 1
        } else {
            let bookIndex = books.firstIndex(of: selectedBook) ?? 0
            if bookIndex > 0 {
                selectedBook = books[bookIndex - 1]
                selectedChapter = chapterCounts[bookIndex - 1]
            }
        }
    }
}

// Chapter counts in order of the Protestant Bible books
private let chapterCounts = [
    50, 40, 27, 36, 34, 24, 21, 4, 31, 24, 22, 25, 29, 36, 10, 13, 10, 42, 150, 31,
    12, 8, 66, 52, 5, 48, 12, 14, 3, 9, 1, 4, 7, 3, 3, 3, 2, 14, 4, 28, 16, 24, 21,
    28, 16, 16, 13, 6, 6, 4, 4, 5, 3, 6, 4, 3, 1, 13, 5, 5, 3, 5, 1, 1, 1, 22
]
