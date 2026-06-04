import SwiftUI

struct JournalEditView: View {
    @EnvironmentObject var vm: JournalViewModel
    @EnvironmentObject var bibleVm: BibleViewModel
    
    @State var entry: JournalEntry
    @Binding var isPresented: Bool
    
    @State private var attachedVerse: String = ""
    @State private var isAttachingCurrentVerse = false
    
    init(entry: JournalEntry, isPresented: Binding<Bool>) {
        self._entry = State(initialValue: entry)
        self._isPresented = isPresented
        
        // If entry already has attached verses, seed the toggle/state
        if let first = entry.attachedVerses.first {
            self._attachedVerse = State(initialValue: first)
            self._isAttachingCurrentVerse = State(initialValue: true)
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.charcoal.ignoresSafeArea()
                
                VStack(spacing: 20) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            // Title
                            TextField("Title (e.g. Morning Prayer, Reflection on Trust)", text: $entry.title)
                                .font(Theme.headingFont(size: 20))
                                .foregroundColor(Theme.sand)
                                .padding()
                                .background(Color.white.opacity(0.05))
                                .cornerRadius(12)
                            
                            // Content
                            TextEditor(text: $entry.content)
                                .font(Theme.sansFont(size: 15))
                                .foregroundColor(Theme.sand)
                                .frame(minHeight: 250)
                                .padding(12)
                                .background(Color.white.opacity(0.05))
                                .cornerRadius(12)
                                .overlay(
                                    VStack {
                                        if entry.content.isEmpty {
                                            HStack {
                                                Text("Pour out your heart here...")
                                                    .font(Theme.sansFont(size: 15))
                                                    .foregroundColor(Theme.mutedGray.opacity(0.6))
                                                    .padding(.leading, 16)
                                                    .padding(.top, 20)
                                                Spacer()
                                            }
                                            Spacer()
                                        }
                                    }
                                )
                            
                            // Attach Verse Selector
                            VStack(alignment: .leading, spacing: 10) {
                                Toggle(isOn: $isAttachingCurrentVerse) {
                                    HStack {
                                        Image(systemName: "book.fill")
                                            .foregroundColor(Theme.warmGold)
                                        VStack(alignment: .leading) {
                                            Text("Attach Scripture")
                                                .font(Theme.sansFont(size: 15, weight: .bold))
                                                .foregroundColor(Theme.sand)
                                            Text("Anchor your reflection in God's Word")
                                                .font(Theme.sansFont(size: 12))
                                                .foregroundColor(Theme.mutedGray)
                                        }
                                    }
                                }
                                .tint(Theme.warmGold)
                                .onChange(of: isAttachingCurrentVerse) { _, newValue in
                                    if newValue {
                                        // Fetch current verse reference from BibleViewModel
                                        if let firstVerse = bibleVm.currentVerses.first {
                                            attachedVerse = "\(firstVerse.book) \(firstVerse.chapter):\(firstVerse.verse)"
                                        } else {
                                            attachedVerse = "\(bibleVm.selectedBook) \(bibleVm.selectedChapter):1"
                                        }
                                    } else {
                                        attachedVerse = ""
                                    }
                                }
                                
                                if isAttachingCurrentVerse {
                                    HStack {
                                        Text("Attached:")
                                            .font(Theme.sansFont(size: 13))
                                            .foregroundColor(Theme.mutedGray)
                                        Text(attachedVerse)
                                            .font(Theme.sansFont(size: 13, weight: .bold))
                                            .foregroundColor(Theme.warmGold)
                                        Spacer()
                                        Button(action: {
                                            // Open a prompt or cycle chapter verses
                                        }) {
                                            Text("Matches current reader")
                                                .font(Theme.sansFont(size: 11))
                                                .foregroundColor(Theme.mutedGray.opacity(0.7))
                                        }
                                    }
                                    .padding(.leading, 32)
                                    .padding(.top, 4)
                                }
                            }
                            .padding()
                            .background(Color.white.opacity(0.03))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Theme.forestGreen.opacity(0.2), lineWidth: 1)
                            )
                        }
                        .padding()
                    }
                    
                    Spacer()
                    
                    // Delete / Save Actions
                    HStack(spacing: 16) {
                        if !entry.title.isEmpty || !entry.content.isEmpty {
                            // If editing an existing entry, support deleting
                            let exists = vm.entries.contains(where: { $0.id == entry.id })
                            if exists {
                                Button(action: {
                                    vm.deleteEntry(id: entry.id)
                                    isPresented = false
                                }) {
                                    Image(systemName: "trash.fill")
                                        .font(.title3)
                                        .foregroundColor(.red)
                                        .frame(width: 50, height: 50)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.red.opacity(0.1)))
                                }
                            }
                        }
                        
                        Button(action: {
                            // Save
                            if isAttachingCurrentVerse && !attachedVerse.isEmpty {
                                entry.attachedVerses = [attachedVerse]
                            } else {
                                entry.attachedVerses = []
                            }
                            entry.updatedAt = Date()
                            vm.saveEntry(entry)
                            isPresented = false
                        }) {
                            Text("Save Journal Entry")
                                .font(Theme.sansFont(size: 16, weight: .bold))
                                .foregroundColor(Theme.charcoal)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(entry.content.isEmpty ? Theme.mutedGray : Theme.warmGold)
                                )
                        }
                        .disabled(entry.content.isEmpty)
                    }
                    .padding()
                }
            }
            .navigationTitle(entry.title.isEmpty ? "New Log" : "Edit Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                    .foregroundColor(Theme.warmGold)
                }
            }
        }
    }
}
