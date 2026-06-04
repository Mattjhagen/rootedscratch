import SwiftUI

@main
struct RootedApp: App {
    // Initializer to bootstrap dependencies
    init() {
        // Run database initializer when the app starts
        AppContainer.shared.databaseManager.initializeDatabase()
    }
    
    var body: some Scene {
        WindowGroup {
            MainContainerView()
                .environmentObject(AppContainer.shared.bibleViewModel)
                .environmentObject(AppContainer.shared.journalViewModel)
                .environmentObject(AppContainer.shared.memoryViewModel)
                .environmentObject(AppContainer.shared.readingPlanViewModel)
                .environmentObject(AppContainer.shared.settingsViewModel)
        }
    }
}
