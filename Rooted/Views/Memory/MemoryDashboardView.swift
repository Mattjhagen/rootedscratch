import SwiftUI

struct MemoryDashboardView: View {
    @EnvironmentObject var vm: MemoryViewModel
    @EnvironmentObject var journalVm: JournalViewModel
    @EnvironmentObject var settingsVm: SettingsViewModel
    
    @State private var showingAddNoteSheet = false
    @State private var newNoteContent = ""
    @State private var newNoteTags = ""
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.charcoal.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Search Bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(Theme.mutedGray)
                        
                        TextField("Search your patterns and memories...", text: $vm.searchText)
                            .foregroundColor(Theme.sand)
                            .font(Theme.sansFont(size: 15))
                            .autocorrectionDisabled()
                        
                        if !vm.searchText.isEmpty {
                            Button(action: { vm.searchText = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(Theme.mutedGray)
                            }
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                    .padding()
                    
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            
                            // 1. Consent State Banner
                            if !settingsVm.memoryConsentEnabled {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Image(systemName: "exclamationmark.shield.fill")
                                            .foregroundColor(Theme.warmGold)
                                        Text("Pattern Tracking is Off")
                                            .font(Theme.sansFont(size: 15, weight: .bold))
                                            .foregroundColor(Theme.sand)
                                    }
                                    
                                    Text("Rooted does not infer habits or build a psychological profile of you by default. Enable memory in Settings if you want to identify growth trends and spiritual themes over time.")
                                        .font(Theme.sansFont(size: 13))
                                        .foregroundColor(Theme.mutedGray)
                                        .lineSpacing(3)
                                }
                                .padding()
                                .background(Color.white.opacity(0.03))
                                .cornerRadius(16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Theme.mutedGray.opacity(0.2), lineWidth: 1)
                                )
                                .padding(.horizontal)
                            }
                            
                            // 2. Candidate Review Pipeline (Only if memory consent is on and candidates exist)
                            if settingsVm.memoryConsentEnabled && !journalVm.activeCandidates.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Image(systemName: "brain.head.profile")
                                            .foregroundColor(Theme.warmGold)
                                        Text("New Growth Patterns Found (\(journalVm.activeCandidates.count))")
                                            .font(Theme.sansFont(size: 16, weight: .bold))
                                            .foregroundColor(Theme.sand)
                                    }
                                    .padding(.horizontal)
                                    
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 16) {
                                            ForEach(journalVm.activeCandidates) { candidate in
                                                VStack(alignment: .leading, spacing: 12) {
                                                    HStack {
                                                        Text("Observation Candidate")
                                                            .font(Theme.sansFont(size: 11, weight: .bold))
                                                            .foregroundColor(Theme.warmGold)
                                                        Spacer()
                                                        Text("Conf: \(Int(candidate.confidence * 100))%")
                                                            .font(Theme.sansFont(size: 11))
                                                            .foregroundColor(Theme.mutedGray)
                                                    }
                                                    
                                                    Text(candidate.content)
                                                        .font(Theme.scriptureFont(size: 15))
                                                        .foregroundColor(Theme.sand)
                                                        .lineLimit(3)
                                                        .multilineTextAlignment(.leading)
                                                    
                                                    if let reason = candidate.reason {
                                                        Text("Reason: \(reason)")
                                                            .font(Theme.sansFont(size: 12))
                                                            .foregroundColor(Theme.mutedGray)
                                                            .lineLimit(2)
                                                    }
                                                    
                                                    Spacer()
                                                    
                                                    HStack(spacing: 12) {
                                                        Button(action: {
                                                            journalVm.rejectCandidate(candidate)
                                                            vm.loadMemories()
                                                        }) {
                                                            Text("Discard")
                                                                .font(Theme.sansFont(size: 12, weight: .bold))
                                                                .foregroundColor(.red)
                                                                .padding(.vertical, 8)
                                                                .frame(maxWidth: .infinity)
                                                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.1)))
                                                        }
                                                        
                                                        Button(action: {
                                                            journalVm.approveCandidate(candidate)
                                                            vm.loadMemories()
                                                        }) {
                                                            Text("Approve")
                                                                .font(Theme.sansFont(size: 12, weight: .bold))
                                                                .foregroundColor(Theme.charcoal)
                                                                .padding(.vertical, 8)
                                                                .frame(maxWidth: .infinity)
                                                                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.warmGold))
                                                        }
                                                    }
                                                }
                                                .padding()
                                                .frame(width: 280, height: 210)
                                                .background(Color(hex: "131A17"))
                                                .cornerRadius(16)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 16)
                                                        .stroke(Theme.forestGreen.opacity(0.3), lineWidth: 1)
                                                )
                                            }
                                        }
                                        .padding(.horizontal)
                                    }
                                }
                            }
                            
                            // 3. Active Memories / Notes List
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Active Spiritual Insights")
                                    .font(Theme.headingFont(size: 20))
                                    .foregroundColor(Theme.sand)
                                    .padding(.horizontal)
                                
                                if vm.filteredMemories.isEmpty {
                                    HStack {
                                        Spacer()
                                        Text(vm.searchText.isEmpty ? "No active observations. Log entries or add notes to start." : "No matching patterns found.")
                                            .font(Theme.sansFont(size: 14))
                                            .foregroundColor(Theme.mutedGray)
                                            .padding(.top, 24)
                                        Spacer()
                                    }
                                } else {
                                    ForEach(vm.filteredMemories) { memory in
                                        VStack(alignment: .leading, spacing: 10) {
                                            HStack {
                                                Text(memory.type.displayName)
                                                    .font(Theme.sansFont(size: 11, weight: .bold))
                                                    .foregroundColor(memory.type == .note ? Theme.warmGold : Theme.mint)
                                                Spacer()
                                                
                                                Button(action: {
                                                    vm.toggleMemoryActive(memory)
                                                }) {
                                                    Text(memory.status == .approved ? "Active" : "Disabled")
                                                        .font(Theme.sansFont(size: 11, weight: .bold))
                                                        .foregroundColor(memory.status == .approved ? Theme.mint : Theme.mutedGray)
                                                        .padding(.horizontal, 8)
                                                        .padding(.vertical, 4)
                                                        .background(Capsule().fill(Color.white.opacity(0.05)))
                                                }
                                                
                                                Button(action: {
                                                    vm.deleteMemory(id: memory.id)
                                                }) {
                                                    Image(systemName: "trash")
                                                        .font(.caption)
                                                        .foregroundColor(Theme.mutedGray)
                                                }
                                            }
                                            
                                            Text(memory.content)
                                                .font(Theme.sansFont(size: 15))
                                                .foregroundColor(Theme.sand)
                                                .lineSpacing(3)
                                            
                                            // Tags
                                            if !memory.tags.isEmpty {
                                                HStack(spacing: 6) {
                                                    ForEach(memory.tags, id: \.self) { tag in
                                                        Text("#\(tag)")
                                                            .font(Theme.sansFont(size: 11))
                                                            .foregroundColor(Theme.mutedGray)
                                                    }
                                                }
                                            }
                                        }
                                        .padding()
                                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.02)))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14)
                                                .stroke(Theme.forestGreen.opacity(0.15), lineWidth: 1)
                                        )
                                        .padding(.horizontal)
                                    }
                                }
                            }
                        }
                        .padding(.vertical)
                    }
                }
            }
            .navigationTitle("Pattern Dashboard")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { showingAddNoteSheet.toggle() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                            Text("Note")
                                .font(Theme.sansFont(size: 14, weight: .bold))
                        }
                        .foregroundColor(Theme.warmGold)
                    }
                }
            }
            .sheet(isPresented: $showingAddNoteSheet) {
                AddNoteView(isPresented: $showingAddNoteSheet)
            }
            .onAppear {
                vm.loadMemories()
                journalVm.loadCandidates()
            }
        }
    }
}

// MARK: - Add Note Subview
struct AddNoteView: View {
    @EnvironmentObject var vm: MemoryViewModel
    @Binding var isPresented: Bool
    
    @State private var content = ""
    @State private var tagsString = ""
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.charcoal.ignoresSafeArea()
                
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Add User Note")
                            .font(Theme.headingFont(size: 22))
                            .foregroundColor(Theme.sand)
                        
                        Text("User Notes have the highest priority in AI reflection context and will override matching AI observations.")
                            .font(Theme.sansFont(size: 13))
                            .foregroundColor(Theme.mutedGray)
                            .lineSpacing(3)
                        
                        TextEditor(text: $content)
                            .font(Theme.sansFont(size: 15))
                            .foregroundColor(Theme.sand)
                            .frame(height: 150)
                            .padding(10)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                            .overlay(
                                VStack {
                                    if content.isEmpty {
                                        HStack {
                                            Text("e.g. I prefer focus on historical theology and scripture linkages...")
                                                .font(Theme.sansFont(size: 14))
                                                .foregroundColor(Theme.mutedGray.opacity(0.5))
                                                .padding(14)
                                            Spacer()
                                        }
                                        Spacer()
                                    }
                                }
                            )
                        
                        TextField("Tags (comma separated, e.g. grace, trust, prayer)", text: $tagsString)
                            .foregroundColor(Theme.sand)
                            .font(Theme.sansFont(size: 14))
                            .padding()
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(10)
                    }
                    .padding()
                    
                    Spacer()
                    
                    Button(action: {
                        let tags = tagsString
                            .components(separatedBy: ",")
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                            .filter { !$0.isEmpty }
                        
                        vm.addNote(content: content, tags: tags)
                        isPresented = false
                    }) {
                        Text("Save User Note")
                            .font(Theme.sansFont(size: 16, weight: .bold))
                            .foregroundColor(Theme.charcoal)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(content.isEmpty ? Theme.mutedGray : Theme.warmGold)
                            )
                    }
                    .disabled(content.isEmpty)
                    .padding()
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                        .foregroundColor(Theme.warmGold)
                }
            }
        }
    }
}

#Preview {
    MemoryDashboardView()
        .environmentObject(AppContainer.shared.memoryViewModel)
        .environmentObject(AppContainer.shared.journalViewModel)
        .environmentObject(AppContainer.shared.settingsViewModel)
}
