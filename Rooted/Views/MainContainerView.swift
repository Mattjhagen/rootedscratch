import SwiftUI

struct MainContainerView: View {
    @State private var selectedTab: Tab = .scripture
    
    enum Tab {
        case scripture, journal, plans, memory, settings
    }
    
    init() {
        #if os(iOS)
        // Clean tab bar defaults for premium styling
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Color(hex: "0D1210"))
        
        // Unselected items
        appearance.stackedLayoutAppearance.normal.iconColor = UIColor(Color(hex: "8D9C96"))
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor(Color(hex: "8D9C96"))]
        
        // Selected items
        appearance.stackedLayoutAppearance.selected.iconColor = UIColor(Color(hex: "D8B065"))
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor(Color(hex: "D8B065"))]
        
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
        #endif
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            BibleReaderView()
                .tabItem {
                    Label("Scripture", systemImage: "book.fill")
                }
                .tag(Tab.scripture)
            
            JournalListView()
                .tabItem {
                    Label("Journal", systemImage: "square.and.pencil")
                }
                .tag(Tab.journal)
            
            ReadingPlanDashboardView()
                .tabItem {
                    Label("Plans", systemImage: "calendar")
                }
                .tag(Tab.plans)
            
            MemoryDashboardView()
                .tabItem {
                    Label("Patterns", systemImage: "brain.head.profile")
                }
                .tag(Tab.memory)
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(Tab.settings)
        }
        .tint(Theme.warmGold)
        .background(Theme.charcoal.ignoresSafeArea())
    }
}

#Preview {
    MainContainerView()
        .environmentObject(AppContainer.shared.bibleViewModel)
        .environmentObject(AppContainer.shared.journalViewModel)
        .environmentObject(AppContainer.shared.memoryViewModel)
        .environmentObject(AppContainer.shared.readingPlanViewModel)
        .environmentObject(AppContainer.shared.settingsViewModel)
}
