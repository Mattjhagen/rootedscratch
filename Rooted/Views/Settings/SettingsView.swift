import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var vm: SettingsViewModel
    
    @State private var showingWipeAlert = false
    @State private var showingExportSheet = false
    @State private var exportText: String? = nil
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.charcoal.ignoresSafeArea()
                
                Form {
                    // SECTION 1: PRIVACY & CONSENT
                    Section(header: Text("Privacy & Consents").foregroundColor(Theme.mutedGray)) {
                        
                        // AI Reflection Consent
                        VStack(alignment: .leading, spacing: 6) {
                            Toggle("Enable AI Reflections", isOn: $vm.aiConsentEnabled)
                                .font(Theme.sansFont(size: 15, weight: .bold))
                                .tint(Theme.warmGold)
                            
                            Text("When enabled, your journal content and selected verses are securely processed by the AI to provide contextual interpretations and reflections.")
                                .font(Theme.sansFont(size: 12))
                                .foregroundColor(Theme.mutedGray)
                        }
                        .padding(.vertical, 6)
                        
                        // Memory System Consent
                        VStack(alignment: .leading, spacing: 6) {
                            Toggle("Enable Pattern Memory", isOn: $vm.memoryConsentEnabled)
                                .font(Theme.sansFont(size: 15, weight: .bold))
                                .tint(Theme.warmGold)
                            
                            Text("When enabled, the AI extract candidates from your logs (e.g. repeated focus on trust). Candidates must be approved by you before being stored and used for future AI context.")
                                .font(Theme.sansFont(size: 12))
                                .foregroundColor(Theme.mutedGray)
                        }
                        .padding(.vertical, 6)
                    }
                    .listRowBackground(Color(hex: "131A17"))
                    
                    // SECTION 2: DAILY REMINDERS
                    Section(header: Text("Daily Reminders").foregroundColor(Theme.mutedGray)) {
                        Toggle("Daily Reminder Notification", isOn: $vm.notificationsEnabled)
                            .font(Theme.sansFont(size: 15, weight: .bold))
                            .tint(Theme.warmGold)
                            .onChange(of: vm.notificationsEnabled) { _, newValue in
                                if newValue {
                                    Task {
                                        _ = await vm.requestNotificationPermission()
                                    }
                                }
                            }
                        
                        if vm.notificationsEnabled {
                            HStack {
                                Text("Reminder Time")
                                    .font(Theme.sansFont(size: 15))
                                    .foregroundColor(Theme.sand)
                                Spacer()
                                
                                Picker("Hour", selection: $vm.reminderHour) {
                                    ForEach(0..<24) { h in
                                        Text(String(format: "%02d", h)).tag(h)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(Theme.warmGold)
                                
                                Text(":")
                                    .foregroundColor(Theme.sand)
                                
                                Picker("Minute", selection: $vm.reminderMinute) {
                                    ForEach(0..<60) { m in
                                        Text(String(format: "%02d", m)).tag(m)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(Theme.warmGold)
                            }
                        }
                    }
                    .listRowBackground(Color(hex: "131A17"))
                    
                    // SECTION 3: DATA CONTROLS (EXPORT / WIPE)
                    Section(header: Text("Data Controls").foregroundColor(Theme.mutedGray)) {
                        // Export logs
                        Button(action: {
                            if let data = vm.exportUserData() {
                                exportText = data
                                shareText(data)
                            }
                        }) {
                            HStack {
                                Image(systemName: "square.and.arrow.up")
                                Text("Export My Spiritual Log (JSON)")
                                    .font(Theme.sansFont(size: 15, weight: .bold))
                            }
                            .foregroundColor(Theme.warmGold)
                        }
                        
                        // Clear All Logs
                        Button(action: {
                            showingWipeAlert = true
                        }) {
                            HStack {
                                Image(systemName: "trash.fill")
                                Text("Wipe All Application Data")
                                    .font(Theme.sansFont(size: 15, weight: .bold))
                            }
                            .foregroundColor(.red)
                        }
                    }
                    .listRowBackground(Color(hex: "131A17"))
                    
                    // ABOUT SECTION
                    Section(header: Text("About Rooted").foregroundColor(Theme.mutedGray)) {
                        HStack {
                            Text("Version")
                                .font(Theme.sansFont(size: 14))
                                .foregroundColor(Theme.sand)
                            Spacer()
                            Text("1.0.0 (Local-First)")
                                .font(Theme.sansFont(size: 14))
                                .foregroundColor(Theme.mutedGray)
                        }
                        HStack {
                            Text("Translation")
                                .font(Theme.sansFont(size: 14))
                                .foregroundColor(Theme.sand)
                            Spacer()
                            Text("World English Bible (WEB)")
                                .font(Theme.sansFont(size: 14))
                                .foregroundColor(Theme.mutedGray)
                        }
                    }
                    .listRowBackground(Color(hex: "131A17"))
                }
                .scrollContentBackground(.hidden)
                .background(Theme.charcoal)
            }
            .navigationTitle("App Settings")
            .alert("Wipe All Data?", isPresented: $showingWipeAlert) {
                Button("Wipe Everything", role: .destructive) {
                    vm.wipeAllUserData()
                    // Force refresh other view models in AppContainer
                    AppContainer.shared.journalViewModel.loadEntries()
                    AppContainer.shared.journalViewModel.loadCandidates()
                    AppContainer.shared.memoryViewModel.loadMemories()
                    AppContainer.shared.readingPlanViewModel.loadProgress()
                    AppContainer.shared.bibleViewModel.loadBookmarks()
                    AppContainer.shared.bibleViewModel.loadHighlights()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This permanently deletes all your journal entries, reading progress, streaks, verse highlights, and saved memory patterns. This action cannot be undone.")
            }
        }
    }
    
    private func shareText(_ text: String) {
        #if os(iOS)
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            return
        }
        
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("rooted_spiritual_log.json")
        try? text.write(to: tempURL, atomically: true, encoding: .utf8)
        
        let activityVC = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)
        
        // iPad popover presentation config
        if let popoverController = activityVC.popoverPresentationController {
            popoverController.sourceView = rootViewController.view
            popoverController.sourceRect = CGRect(x: rootViewController.view.bounds.midX, y: rootViewController.view.bounds.midY, width: 0, height: 0)
            popoverController.permittedArrowDirections = []
        }
        
        rootViewController.present(activityVC, animated: true, completion: nil)
        #else
        print("Data exported successfully.")
        #endif
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppContainer.shared.settingsViewModel)
}
