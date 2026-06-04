import Foundation
import UserNotifications

protocol NotificationServiceProtocol {
    func requestPermission() async -> Bool
    func scheduleDailyReminder(id: String, title: String, body: String, hour: Int, minute: Int)
    func cancelReminder(id: String)
    func checkPermissionStatus() async -> UNAuthorizationStatus
}

class NotificationService: NotificationServiceProtocol {
    
    init() {
        // Initial setup if needed
    }
    
    func requestPermission() async -> Bool {
        do {
            let center = UNUserNotificationCenter.current()
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            AppLogger.notifications.log("Notification permission status: \(granted)")
            return granted
        } catch {
            AppLogger.notifications.error("Failed to request notification permission: \(error.localizedDescription)")
            return false
        }
    }
    
    func scheduleDailyReminder(id: String, title: String, body: String, hour: Int, minute: Int) {
        let center = UNUserNotificationCenter.current()
        
        // Remove existing notification with same identifier
        center.removePendingNotificationRequests(withIdentifiers: [id])
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        
        center.add(request) { error in
            if let error = error {
                AppLogger.notifications.error("Error scheduling notification '\(id)': \(error.localizedDescription)")
            } else {
                AppLogger.notifications.log("Successfully scheduled daily notification '\(id)' at \(hour):\(minute)")
            }
        }
    }
    
    func cancelReminder(id: String) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        AppLogger.notifications.log("Cancelled notification request: \(id)")
    }
    
    func checkPermissionStatus() async -> UNAuthorizationStatus {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        return settings.authorizationStatus
    }
}
