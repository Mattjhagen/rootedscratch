import SwiftUI

struct AIReflectionView: View {
    @EnvironmentObject var vm: JournalViewModel
    @EnvironmentObject var bibleVm: BibleViewModel
    @EnvironmentObject var settingsVm: SettingsViewModel
    
    let entry: JournalEntry
    
    @State private var localReflection: AIReflection?
    @State private var attachedVerseText: String = ""
    @State private var userQuestion: String = ""
    
    var body: some View {
        ZStack {
            Theme.charcoal.ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header Card
                    VStack(alignment: .leading, spacing: 8) {
                        Text(entry.title.isEmpty ? "Reflection Log" : entry.title)
                            .font(Theme.headingFont(size: 24))
                            .foregroundColor(Theme.sand)
                        
                        Text(entry.content)
                            .font(Theme.sansFont(size: 14))
                            .foregroundColor(Theme.sand.opacity(0.7))
                            .lineLimit(4)
                            .padding()
                            .background(Color.black.opacity(0.2))
                            .cornerRadius(10)
                        
                        if let firstRef = entry.attachedVerses.first {
                            HStack {
                                Image(systemName: "book.fill")
                                    .foregroundColor(Theme.warmGold)
                                Text("Anchored in:")
                                    .font(Theme.sansFont(size: 13))
                                    .foregroundColor(Theme.mutedGray)
                                Text(firstRef)
                                    .font(Theme.sansFont(size: 13, weight: .bold))
                                    .foregroundColor(Theme.warmGold)
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding()
                    .background(Color(hex: "131A17"))
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Theme.forestGreen.opacity(0.2), lineWidth: 1)
                    )
                    
                    // Main reflection body
                    if vm.isGeneratingReflection {
                        VStack(spacing: 20) {
                            Spacer()
                            ProgressView()
                                .tint(Theme.warmGold)
                                .scaleEffect(1.5)
                            
                            Text("Connecting to Rooted Mentor...")
                                .font(Theme.headingFont(size: 18))
                                .foregroundColor(Theme.sand)
                            
                            Text("Grounding reflection in Scripture and respect for your journey. This may take a few seconds.")
                                .font(Theme.sansFont(size: 14))
                                .foregroundColor(Theme.mutedGray)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                            Spacer()
                        }
                        .padding(.vertical, 80)
                    } else if let reflection = localReflection ?? entry.aiReflection {
                        // RENDER RESULTS
                        VStack(alignment: .leading, spacing: 24) {
                            // 1. Interpretation
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Scripture Interpretation", systemImage: "book.pages")
                                    .font(Theme.sansFont(size: 14, weight: .bold))
                                    .foregroundColor(Theme.warmGold)
                                
                                Text(reflection.interpretation)
                                    .font(Theme.sansFont(size: 15))
                                    .foregroundColor(Theme.sand.opacity(0.9))
                                    .lineSpacing(4)
                            }
                            .padding()
                            .background(Color.white.opacity(0.02))
                            .cornerRadius(12)
                            
                            // 2. Reflection
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Spiritual Mentor Reflection", systemImage: "brain.head.profile")
                                    .font(Theme.sansFont(size: 14, weight: .bold))
                                    .foregroundColor(Theme.warmGold)
                                
                                Text(reflection.reflection)
                                    .font(Theme.scriptureFont(size: 17))
                                    .foregroundColor(Theme.sand)
                                    .lineSpacing(6)
                            }
                            .padding()
                            .background(Color.white.opacity(0.02))
                            .cornerRadius(12)
                            
                            // 3. Practical Application
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Practical Practice", systemImage: "figure.walk")
                                    .font(Theme.sansFont(size: 14, weight: .bold))
                                    .foregroundColor(Theme.warmGold)
                                
                                Text(reflection.practicalApplication)
                                    .font(Theme.sansFont(size: 15))
                                    .foregroundColor(Theme.sand.opacity(0.9))
                                    .lineSpacing(4)
                            }
                            .padding()
                            .background(Color.white.opacity(0.02))
                            .cornerRadius(12)
                            
                            // 4. Follow-up meditations
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Meditations for the Heart", systemImage: "sparkles")
                                    .font(Theme.sansFont(size: 14, weight: .bold))
                                    .foregroundColor(Theme.warmGold)
                                
                                ForEach(reflection.followUpQuestions, id: \.self) { question in
                                    HStack(alignment: .top, spacing: 10) {
                                        Text("•")
                                            .font(.title3)
                                            .foregroundColor(Theme.warmGold)
                                        Text(question)
                                            .font(Theme.sansFont(size: 15))
                                            .foregroundColor(Theme.sand.opacity(0.85))
                                    }
                                }
                            }
                            .padding()
                            .background(Color.white.opacity(0.02))
                            .cornerRadius(12)
                            
                            // Privacy Memory Extraction Indicator
                            if settingsVm.memoryConsentEnabled {
                                HStack(spacing: 12) {
                                    Image(systemName: "brain.head.profile")
                                        .font(.title2)
                                        .foregroundColor(Theme.warmGold)
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Pattern Extraction Active")
                                            .font(Theme.sansFont(size: 13, weight: .bold))
                                            .foregroundColor(Theme.sand)
                                        Text("New candidate patterns have been extracted and are awaiting your review on the Pattern Dashboard tab.")
                                            .font(Theme.sansFont(size: 11))
                                            .foregroundColor(Theme.mutedGray)
                                    }
                                }
                                .padding()
                                .background(Theme.forestGreen.opacity(0.2))
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Theme.warmGold.opacity(0.3), lineWidth: 1)
                                )
                                .padding(.top, 16)
                            }
                        }
                    } else {
                        // NO REFLECTION YET & NOT LOADING
                        VStack(spacing: 24) {
                            Spacer()
                            Image(systemName: "sparkles")
                                .font(.system(size: 44))
                                .foregroundColor(Theme.warmGold.opacity(0.6))
                            
                            Text("A Deep Conversation Awaits")
                                .font(Theme.headingFont(size: 22))
                                .foregroundColor(Theme.sand)
                                .multilineTextAlignment(.center)
                            
                            Text("Would you like to ask the Rooted mentor to reflect on this journal entry, grounding its response in attached Scripture?")
                                .font(Theme.sansFont(size: 15))
                                .foregroundColor(Theme.mutedGray)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                            
                            // Consent Check
                            if !settingsVm.aiConsentEnabled {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Image(systemName: "info.circle.fill")
                                            .foregroundColor(Theme.warmGold)
                                        Text("AI Consent Required")
                                            .font(Theme.sansFont(size: 14, weight: .bold))
                                            .foregroundColor(Theme.sand)
                                    }
                                    Text("To run reflections, Rooted sends your verse reference and journal content securely to our AI model. We never store conclusions about you without permission.")
                                        .font(Theme.sansFont(size: 12))
                                        .foregroundColor(Theme.mutedGray)
                                    
                                    Button(action: {
                                        settingsVm.aiConsentEnabled = true
                                    }) {
                                        Text("Enable AI Reflections")
                                            .font(Theme.sansFont(size: 13, weight: .bold))
                                            .foregroundColor(Theme.charcoal)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 8)
                                            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.warmGold))
                                    }
                                }
                                .padding()
                                .background(Color.white.opacity(0.04))
                                .cornerRadius(12)
                            }
                            
                            // Optional custom question
                            if settingsVm.aiConsentEnabled {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Do you have a specific question?")
                                        .font(Theme.sansFont(size: 14, weight: .bold))
                                        .foregroundColor(Theme.mutedGray)
                                    
                                    TextField("Ask the mentor... (e.g. How does this apply to my career?)", text: $userQuestion)
                                        .foregroundColor(Theme.sand)
                                        .font(Theme.sansFont(size: 14))
                                        .padding()
                                        .background(Color.white.opacity(0.05))
                                        .cornerRadius(10)
                                }
                                .padding(.horizontal)
                                
                                Button(action: {
                                    triggerReflection()
                                }) {
                                    Text("Reflect with Rooted")
                                        .font(Theme.sansFont(size: 16, weight: .bold))
                                        .foregroundColor(Theme.charcoal)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 50)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.warmGold))
                                }
                                .padding(.horizontal)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 40)
                    }
                    
                    if let err = vm.reflectionError {
                        Text(err)
                            .font(Theme.sansFont(size: 13))
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Mentor Reflection")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadAttachedVerseText()
        }
    }
    
    private func triggerReflection() {
        Task {
            var selectedVerse: Verse? = nil
            if let firstRef = entry.attachedVerses.first {
                selectedVerse = fetchVerseFromDb(ref: firstRef)
            }
            
            await vm.requestReflection(
                for: entry,
                selectedVerse: selectedVerse,
                userQuestion: userQuestion.isEmpty ? nil : userQuestion
            )
            
            // Sync with local state once finished
            if let updated = vm.entries.first(where: { $0.id == entry.id }) {
                localReflection = updated.aiReflection
            }
        }
    }
    
    private func loadAttachedVerseText() {
        guard let firstRef = entry.attachedVerses.first else { return }
        if let verse = fetchVerseFromDb(ref: firstRef) {
            attachedVerseText = verse.text
        }
    }
    
    private func fetchVerseFromDb(ref: String) -> Verse? {
        // ref format: "Genesis 1:1" or "1 Samuel 2:3"
        // Let's parse with regex
        let parts = ref.components(separatedBy: " ")
        guard parts.count >= 2 else { return nil }
        
        let lastPart = parts.last! // "1:1"
        let bookName = parts.dropLast().joined(separator: " ") // "1 Samuel"
        
        let chVParts = lastPart.components(separatedBy: ":")
        guard chVParts.count == 2,
              let ch = Int(chVParts[0]),
              let v = Int(chVParts[1]) else {
            return nil
        }
        
        return AppContainer.shared.bibleRepository.getVerse(book: bookName, chapter: ch, verse: v)
    }
}
