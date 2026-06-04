import Foundation
import os

struct AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.rooted.app"
    
    static let database = Logger(subsystem: subsystem, category: "database")
    static let ai = Logger(subsystem: subsystem, category: "ai")
    static let notifications = Logger(subsystem: subsystem, category: "notifications")
    static let ui = Logger(subsystem: subsystem, category: "ui")
}
