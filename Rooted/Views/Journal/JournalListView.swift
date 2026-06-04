import SwiftUI

struct JournalListView: View {
    @EnvironmentObject var vm: JournalViewModel
    @EnvironmentObject var bibleVm: BibleViewModel
    
    @State private var showingEditSheet = false
    @State private var selectedEntryForEdit: JournalEntry? = nil
    @State private var entryToReflectOn: JournalEntry? = nil
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.charcoal.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    if vm.entries.isEmpty {
                        VStack(spacing: 20) {
                            Spacer()
                            Image(systemName: "square.and.pencil")
                                .font(.system(size: 50))
                                .foregroundColor(Theme.mutedGray.opacity(0.5))
                            Text("Begin your spiritual log")
                                .font(Theme.headingFont(size: 24))
                                .foregroundColor(Theme.sand)
                            Text("Journal about your day, attach scripture, and reflect on patterns with the Rooted mentor.")
                                .font(Theme.sansFont(size: 15))
                                .foregroundColor(Theme.mutedGray)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                            
                            Button(action: {
                                selectedEntryForEdit = JournalEntry()
                                showingEditSheet = true
                            }) {
                                Text("New Journal Entry")
                                    .font(Theme.sansFont(size: 16, weight: .bold))
                                    .foregroundColor(Theme.charcoal)
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.warmGold))
                            }
                            Spacer()
                        }
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 16) {
                                ForEach(vm.entries) { entry in
                                    VStack(alignment: .leading, spacing: 12) {
                                        // Header: Title & Date
                                        HStack {
                                            Text(entry.title.isEmpty ? "Untitled Reflection" : entry.title)
                                                .font(Theme.headingFont(size: 20))
                                                .foregroundColor(Theme.sand)
                                            Spacer()
                                            Text(formatDate(entry.createdAt))
                                                .font(Theme.sansFont(size: 12))
                                                .foregroundColor(Theme.mutedGray)
                                        }
                                        
                                        // Content Preview
                                        Text(entry.content)
                                            .font(Theme.sansFont(size: 14))
                                            .foregroundColor(Theme.sand.opacity(0.8))
                                            .lineLimit(3)
                                            .multilineTextAlignment(.leading)
                                        
                                        // Badges for attached verses
                                        if !entry.attachedVerses.isEmpty {
                                            HStack(spacing: 8) {
                                                ForEach(entry.attachedVerses, id: \.self) { verseRef in
                                                    HStack(spacing: 4) {
                                                        Image(systemName: "book.fill")
                                                            .font(.caption2)
                                                        Text(verseRef)
                                                            .font(Theme.sansFont(size: 11, weight: .semibold))
                                                    }
                                                    .foregroundColor(Theme.warmGold)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 4)
                                                    .background(Capsule().fill(Theme.forestGreen.opacity(0.4)))
                                                }
                                            }
                                        }
                                        
                                        Divider()
                                            .background(Theme.mutedGray.opacity(0.2))
                                        
                                        // Actions Row
                                        HStack {
                                            // Edit
                                            Button(action: {
                                                selectedEntryForEdit = entry
                                                showingEditSheet = true
                                            }) {
                                                Label("Edit", systemImage: "pencil")
                                                    .font(Theme.sansFont(size: 13, weight: .bold))
                                                    .foregroundColor(Theme.sand.opacity(0.8))
                                            }
                                            
                                            Spacer()
                                            
                                            // AI Reflection trigger
                                            Button(action: {
                                                entryToReflectOn = entry
                                            }) {
                                                HStack(spacing: 6) {
                                                    Image(systemName: "brain.head.profile")
                                                    Text(entry.aiReflection == nil ? "Reflect with AI" : "View AI Insights")
                                                }
                                                .font(Theme.sansFont(size: 13, weight: .bold))
                                                .foregroundColor(Theme.warmGold)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                                .background(Capsule().stroke(Theme.warmGold, lineWidth: 1))
                                            }
                                        }
                                    }
                                    .padding()
                                    .background(RoundedRectangle(cornerRadius: 16).fill(Color(hex: "131A17")))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Theme.forestGreen.opacity(0.3), lineWidth: 1)
                                    )
                                }
                            }
                            .padding()
                        }
                    }
                }
            }
            .navigationTitle("Journal Log")
            .toolbar {
                if !vm.entries.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Button(action: {
                            selectedEntryForEdit = JournalEntry()
                            showingEditSheet = true
                        }) {
                            Image(systemName: "plus")
                                .foregroundColor(Theme.warmGold)
                        }
                    }
                }
            }
            .sheet(isPresented: $showingEditSheet) {
                if let entry = selectedEntryForEdit {
                    JournalEditView(entry: entry, isPresented: $showingEditSheet)
                }
            }
            .navigationDestination(item: $entryToReflectOn) { entry in
                AIReflectionView(entry: entry)
            }
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}
