import Foundation

struct Verse: Identifiable, Codable, Hashable {
    var id: Int? // SQLite row id
    let book: String
    let chapter: Int
    let verse: Int
    let text: String
    let translation: String // 'KJV', 'WEB', 'LLT'
    
    var reference: String {
        "\(book) \(chapter):\(verse)"
    }
}
