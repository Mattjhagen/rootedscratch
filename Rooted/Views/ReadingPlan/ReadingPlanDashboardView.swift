import Foundation
import SwiftUI

struct ReadingPlanDashboardView: View {
    @EnvironmentObject var vm: ReadingPlanViewModel
    @EnvironmentObject var bibleVm: BibleViewModel
    
    @State private var selectedPlanId: String = "canonical"
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.charcoal.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        
                        // 1. STREAK HERO CARD
                        HStack(spacing: 20) {
                            Spacer()
                            
                            // Current Streak
                            VStack(spacing: 6) {
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(vm.streak.currentStreak > 0 ? Theme.warmGold : Theme.mutedGray.opacity(0.5))
                                
                                Text("\(vm.streak.currentStreak)")
                                    .font(Theme.sansFont(size: 32, weight: .bold))
                                    .foregroundColor(Theme.sand)
                                
                                Text("Current Streak")
                                    .font(Theme.sansFont(size: 12, weight: .bold))
                                    .foregroundColor(Theme.mutedGray)
                            }
                            
                            Spacer()
                            Divider()
                                .background(Theme.mutedGray.opacity(0.3))
                                .frame(height: 70)
                            Spacer()
                            
                            // Longest Streak
                            VStack(spacing: 6) {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 38))
                                    .foregroundColor(Theme.warmGold.opacity(0.8))
                                
                                Text("\(vm.streak.longestStreak)")
                                    .font(Theme.sansFont(size: 32, weight: .bold))
                                    .foregroundColor(Theme.sand)
                                
                                Text("Longest Streak")
                                    .font(Theme.sansFont(size: 12, weight: .bold))
                                    .foregroundColor(Theme.mutedGray)
                            }
                            
                            Spacer()
                        }
                        .padding()
                        .background(Color(hex: "131A17"))
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Theme.forestGreen.opacity(0.2), lineWidth: 1)
                        )
                        .padding(.horizontal)
                        
                        // 2. PROGRESS METRICS
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Your Growth Progress")
                                .font(Theme.headingFont(size: 20))
                                .foregroundColor(Theme.sand)
                                .padding(.horizontal)
                            
                            VStack(spacing: 12) {
                                // Canonical Bar
                                PlanProgressBar(
                                    title: "Canonical Plan (Gen → Rev)",
                                    completed: vm.canonicalProgress?.completedChapters.count ?? 0,
                                    total: 1189,
                                    percent: vm.getPercentCompleted(planId: "canonical")
                                )
                                
                                // Blend Bar
                                PlanProgressBar(
                                    title: "OT / NT Blended Plan",
                                    completed: vm.blendProgress?.completedChapters.count ?? 0,
                                    total: 1189,
                                    percent: vm.getPercentCompleted(planId: "blend")
                                )
                            }
                            .padding()
                            .background(Color.white.opacity(0.02))
                            .cornerRadius(16)
                            .padding(.horizontal)
                        }
                        
                        // 3. DAILY TRACK SELECTOR
                        VStack(spacing: 16) {
                            Picker("Reading Plan", selection: $selectedPlanId) {
                                Text("Canonical Track").tag("canonical")
                                Text("OT/NT Blend").tag("blend")
                            }
                            .pickerStyle(.segmented)
                            .padding(.horizontal)
                            
                            let planDays = selectedPlanId == "canonical" ? vm.canonicalPlan : vm.blendPlan
                            
                            LazyVStack(spacing: 14) {
                                ForEach(planDays.prefix(30)) { dayReading in // Show first 30 days for performance/preview, load more as completed
                                    VStack(alignment: .leading, spacing: 12) {
                                        HStack {
                                            Text("Day \(dayReading.day)")
                                                .font(Theme.headingFont(size: 18))
                                                .foregroundColor(Theme.warmGold)
                                            Spacer()
                                            
                                            // Check if all chapters on this day are completed
                                            let allDone = isDayFullyCompleted(dayReading)
                                            Text(allDone ? "Completed" : "In Progress")
                                                .font(Theme.sansFont(size: 11, weight: .bold))
                                                .foregroundColor(allDone ? Theme.mint : Theme.mutedGray)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(Capsule().fill(Color.white.opacity(0.04)))
                                        }
                                        
                                        // List chapters under this day
                                        ForEach(dayReading.readings, id: \.self) { item in
                                            VStack(alignment: .leading, spacing: 8) {
                                                ForEach(item.chapters, id: \.self) { chapterRef in
                                                    let isDone = vm.isChapterCompleted(planId: selectedPlanId, chapterRef: chapterRef)
                                                    
                                                    HStack {
                                                        // Checkbox button
                                                        Button(action: {
                                                            vm.toggleChapter(planId: selectedPlanId, chapterRef: chapterRef)
                                                        }) {
                                                            Image(systemName: isDone ? "checkmark.square.fill" : "square")
                                                                .font(.title3)
                                                                .foregroundColor(isDone ? Theme.mint : Theme.mutedGray)
                                                        }
                                                        
                                                        // Chapter navigation button
                                                        Button(action: {
                                                            openChapterInReader(chapterRef)
                                                        }) {
                                                            Text(chapterRef)
                                                                .font(Theme.sansFont(size: 14, weight: .semibold))
                                                                .foregroundColor(Theme.sand)
                                                            
                                                            Spacer()
                                                            
                                                            Image(systemName: "book.fill")
                                                                .font(.caption2)
                                                                .foregroundColor(Theme.mutedGray.opacity(0.7))
                                                        }
                                                    }
                                                    .padding(.vertical, 4)
                                                }
                                            }
                                            .padding(.leading, 4)
                                        }
                                    }
                                    .padding()
                                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.02)))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(Theme.forestGreen.opacity(0.15), lineWidth: 1)
                                    )
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle("Reading Tracks")
            .onAppear {
                vm.loadProgress()
            }
        }
    }
    
    private func isDayFullyCompleted(_ day: DailyReading) -> Bool {
        for reading in day.readings {
            for chapter in reading.chapters {
                if !vm.isChapterCompleted(planId: selectedPlanId, chapterRef: chapter) {
                    return false
                }
            }
        }
        return true
    }
    
    private func openChapterInReader(_ chapterRef: String) {
        // e.g. "1 Chronicles 15"
        guard let spaceIndex = chapterRef.lastIndex(of: " ") else { return }
        let book = String(chapterRef[..<spaceIndex]).trimmingCharacters(in: .whitespaces)
        let chapterStr = String(chapterRef[spaceIndex...]).trimmingCharacters(in: .whitespaces)
        guard let chapter = Int(chapterStr) else { return }
        
        bibleVm.selectedBook = book
        bibleVm.selectedChapter = chapter
        
        // Trigger SwiftUI tab bar transition. SwiftUI triggers tab change automatically if linked to shared state,
        // otherwise in a production app we communicate tab selection index via AppContainer or Notification Center.
        NotificationCenter.default.post(name: Notification.Name("SwitchToScriptureTab"), object: nil)
    }
}

// MARK: - Progress Bar Subview
struct PlanProgressBar: View {
    let title: String
    let completed: Int
    let total: Int
    let percent: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(Theme.sansFont(size: 13, weight: .bold))
                    .foregroundColor(Theme.sand)
                Spacer()
                Text("\(completed)/\(total) ch (\(Int(percent * 100))%)")
                    .font(Theme.sansFont(size: 12))
                    .foregroundColor(Theme.mutedGray)
            }
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.05))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Theme.warmGold)
                        .frame(width: max(0, min(geo.size.width * CGFloat(percent), geo.size.width)), height: 8)
                }
            }
            .frame(height: 8)
        }
    }
}
