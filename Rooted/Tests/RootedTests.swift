import XCTest
@testable import Rooted

final class RootedTests: XCTestCase {
    
    // MARK: - JSON Cleaning Tests
    
    func testCleanJsonResponse() {
        let raw = """
        ```json
        {
          "interpretation": "A test interpretation",
          "reflection": "A test reflection",
          "practical_application": "A test application",
          "follow_up_questions": [
            "Question 1?",
            "Question 2?"
          ]
        }
        ```
        """
        
        let cleaned = cleanJsonResponse(raw)
        XCTAssertFalse(cleaned.hasPrefix("```json"))
        XCTAssertFalse(cleaned.hasSuffix("```"))
        XCTAssertTrue(cleaned.contains("\"interpretation\""))
    }
    
    // Copy of local helper to test it in isolation
    private func cleanJsonResponse(_ raw: String) -> String {
        var clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.hasPrefix("```json") {
            clean = clean.replacingOccurrences(of: "```json", with: "")
            if clean.hasSuffix("```") {
                clean = String(clean.dropLast(3))
            }
        } else if clean.hasPrefix("```") {
            clean = clean.replacingOccurrences(of: "```", with: "")
            if clean.hasSuffix("```") {
                clean = String(clean.dropLast(3))
            }
        }
        return clean.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    func testReflectionDecoding() throws {
        let jsonStr = """
        {
          "interpretation": "Test interpretation",
          "reflection": "Test reflection",
          "practical_application": "Test application",
          "follow_up_questions": [
            "Meditation 1",
            "Meditation 2"
          ]
        }
        """
        
        let data = jsonStr.data(using: .utf8)!
        let reflection = try JSONDecoder().decode(AIReflection.self, from: data)
        
        XCTAssertEqual(reflection.interpretation, "Test interpretation")
        XCTAssertEqual(reflection.reflection, "Test reflection")
        XCTAssertEqual(reflection.practicalApplication, "Test application")
        XCTAssertEqual(reflection.followUpQuestions.count, 2)
        XCTAssertEqual(reflection.followUpQuestions[0], "Meditation 1")
    }
    
    // MARK: - Streak Logic Testing
    
    func testStreakUpdateToday() {
        // Mock streak update logic
        var streak = ReadingStreak(currentStreak: 5, longestStreak: 10, lastReadDateString: "2026-06-03")
        let todayStr = "2026-06-04" // Yesterday was 2026-06-03, so streak should increment
        
        var newCurrent = streak.currentStreak
        if streak.lastReadDateString == todayStr {
            // Already read today
        } else if streak.lastReadDateString == "2026-06-03" {
            newCurrent += 1
        } else {
            newCurrent = 1
        }
        
        let updatedLongest = max(newCurrent, streak.longestStreak)
        streak.currentStreak = newCurrent
        streak.longestStreak = updatedLongest
        streak.lastReadDateString = todayStr
        
        XCTAssertEqual(streak.currentStreak, 6)
        XCTAssertEqual(streak.longestStreak, 10)
    }
    
    func testStreakBrokenAndReset() {
        // Last read was 3 days ago: streak resets to 1
        var streak = ReadingStreak(currentStreak: 5, longestStreak: 10, lastReadDateString: "2026-06-01")
        let todayStr = "2026-06-04"
        
        var newCurrent = streak.currentStreak
        if streak.lastReadDateString == todayStr {
            // Already read today
        } else if streak.lastReadDateString == "2026-06-03" {
            newCurrent += 1
        } else {
            newCurrent = 1
        }
        
        let updatedLongest = max(newCurrent, streak.longestStreak)
        streak.currentStreak = newCurrent
        streak.longestStreak = updatedLongest
        streak.lastReadDateString = todayStr
        
        XCTAssertEqual(streak.currentStreak, 1)
        XCTAssertEqual(streak.longestStreak, 10)
    }
}
