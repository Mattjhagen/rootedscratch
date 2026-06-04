import SwiftUI

struct BibleReaderView: View {
    @EnvironmentObject var vm: BibleViewModel
    @EnvironmentObject var journalVm: JournalViewModel
    
    @State private var showingBookPicker = false
    @State private var showingChapterPicker = false
    @State private var showingSearchView = false
    @State private var selectedVerseForActions: Verse? = nil
    
    // Curated highlight colors matching the theme
    private let highlightColors = [
        ("Green", "2E4F43"),
        ("Gold", "D8B065"),
        ("Sage", "8AB5A3"),
        ("Brown", "8B7E66")
    ]
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.charcoal.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header Bar
                    HStack {
                        Button(action: { showingBookPicker.toggle() }) {
                            HStack(spacing: 4) {
                                Text(vm.selectedBook)
                                    .font(Theme.headingFont(size: 20))
                                Image(systemName: "chevron.down")
                                    .font(.caption)
                            }
                            .foregroundColor(Theme.sand)
                        }
                        
                        Button(action: { showingChapterPicker.toggle() }) {
                            HStack(spacing: 4) {
                                Text("Chapter \(vm.selectedChapter)")
                                    .font(Theme.headingFont(size: 20))
                                Image(systemName: "chevron.down")
                                    .font(.caption)
                            }
                            .foregroundColor(Theme.sand)
                        }
                        
                        Spacer()
                        
                        Button(action: { showingSearchView.toggle() }) {
                            Image(systemName: "magnifyingglass")
                                .font(.title3)
                                .foregroundColor(Theme.warmGold)
                        }
                    }
                    .padding()
                    .background(Color(hex: "131A17"))
                    
                    // Scripture Text View
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("\(vm.selectedBook) \(vm.selectedChapter)")
                                .font(Theme.headingFont(size: 28))
                                .foregroundColor(Theme.warmGold)
                                .padding(.bottom, 8)
                            
                            if vm.currentVerses.isEmpty {
                                HStack {
                                    Spacer()
                                    VStack(spacing: 12) {
                                        ProgressView()
                                            .tint(Theme.warmGold)
                                        Text("Initializing Bible database...")
                                            .font(Theme.sansFont(size: 14))
                                            .foregroundColor(Theme.mutedGray)
                                    }
                                    Spacer()
                                }
                                .padding(.top, 100)
                            } else {
                                ForEach(vm.currentVerses) { verse in
                                    let key = "\(verse.book) \(verse.chapter):\(verse.verse)"
                                    let highlightColor = vm.highlights[key]
                                    let isBookmarked = vm.isBookmarked(verse: verse)
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(alignment: .top, spacing: 12) {
                                            Text("\(verse.verse)")
                                                .font(Theme.sansFont(size: 14, weight: .bold))
                                                .foregroundColor(Theme.warmGold.opacity(0.8))
                                                .frame(width: 24, alignment: .trailing)
                                                .padding(.top, 2)
                                            
                                            Text(verse.text)
                                                .font(Theme.scriptureFont(size: 18))
                                                .foregroundColor(Theme.sand)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .padding(6)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 6)
                                                        .fill(highlightColor != nil ? Color(hex: highlightColor!).opacity(0.25) : Color.clear)
                                                )
                                                .onTapGesture {
                                                    withAnimation(.spring()) {
                                                        selectedVerseForActions = verse
                                                    }
                                                }
                                            
                                            if isBookmarked {
                                                Image(systemName: "bookmark.fill")
                                                    .font(.caption)
                                                    .foregroundColor(Theme.warmGold)
                                                    .padding(.top, 6)
                                            }
                                        }
                                    }
                                }
                            }
                            
                            // Navigation Buttons (Bottom)
                            HStack {
                                Button(action: { vm.prevChapter() }) {
                                    HStack {
                                        Image(systemName: "arrow.left")
                                        Text("Previous")
                                    }
                                    .font(Theme.sansFont(size: 15, weight: .semibold))
                                    .foregroundColor(Theme.sand)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.forestGreen))
                                }
                                
                                Spacer()
                                
                                Button(action: { vm.nextChapter() }) {
                                    HStack {
                                        Text("Next")
                                        Image(systemName: "arrow.right")
                                    }
                                    .font(Theme.sansFont(size: 15, weight: .semibold))
                                    .foregroundColor(Theme.sand)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.forestGreen))
                                }
                            }
                            .padding(.top, 32)
                            .padding(.bottom, 40)
                        }
                        .padding()
                    }
                }
                
                // Verse Options Drawer/Overlay
                if let selectedVerse = selectedVerseForActions {
                    ZStack {
                        Color.black.opacity(0.4)
                            .ignoresSafeArea()
                            .onTapGesture {
                                selectedVerseForActions = nil
                            }
                        
                        VStack(spacing: 20) {
                            // Title
                            HStack {
                                Text(selectedVerse.reference)
                                    .font(Theme.headingFont(size: 20))
                                    .foregroundColor(Theme.sand)
                                Spacer()
                                Button(action: { selectedVerseForActions = nil }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(Theme.mutedGray)
                                        .font(.title2)
                                }
                            }
                            .padding(.horizontal)
                            
                            // Verse Preview
                            Text("\"\(selectedVerse.text)\"")
                                .font(Theme.scriptureFont(size: 16))
                                .foregroundColor(Theme.sand.opacity(0.8))
                                .padding()
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: "0D1210")))
                                .padding(.horizontal)
                            
                            // Highlight Palette
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Highlight Color")
                                    .font(Theme.sansFont(size: 14, weight: .bold))
                                    .foregroundColor(Theme.mutedGray)
                                    .padding(.horizontal)
                                
                                HStack(spacing: 16) {
                                    // None/Trash icon to clear highlight
                                    Button(action: {
                                        vm.removeHighlight(verse: selectedVerse)
                                        selectedVerseForActions = nil
                                    }) {
                                        Image(systemName: "nosign")
                                            .font(.title3)
                                            .foregroundColor(.red)
                                            .frame(width: 40, height: 40)
                                            .background(Circle().fill(Color.white.opacity(0.1)))
                                    }
                                    
                                    ForEach(highlightColors, id: \.1) { name, hex in
                                        Button(action: {
                                            vm.toggleHighlight(verse: selectedVerse, colorHex: hex)
                                            selectedVerseForActions = nil
                                        }) {
                                            Circle()
                                                .fill(Color(hex: hex))
                                                .frame(width: 40, height: 40)
                                                .overlay(
                                                    Circle()
                                                        .stroke(Theme.warmGold, lineWidth: vm.highlights["\(selectedVerse.book) \(selectedVerse.chapter):\(selectedVerse.verse)"] == hex ? 3 : 0)
                                                )
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                            
                            // Action Buttons
                            HStack(spacing: 16) {
                                // Bookmark
                                Button(action: {
                                    vm.toggleBookmark(verse: selectedVerse)
                                    selectedVerseForActions = nil
                                }) {
                                    HStack {
                                        Image(systemName: vm.isBookmarked(verse: selectedVerse) ? "bookmark.fill" : "bookmark")
                                        Text("Bookmark")
                                    }
                                    .font(Theme.sansFont(size: 14, weight: .bold))
                                    .foregroundColor(Theme.sand)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.forestGreen))
                                }
                                
                                // Copy
                                Button(action: {
                                    UIPasteboard.general.string = "\(selectedVerse.reference) - \(selectedVerse.text)"
                                    selectedVerseForActions = nil
                                }) {
                                    HStack {
                                        Image(systemName: "doc.on.doc")
                                        Text("Copy")
                                    }
                                    .font(Theme.sansFont(size: 14, weight: .bold))
                                    .foregroundColor(Theme.sand)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.sage))
                                }
                            }
                            .padding(.horizontal)
                            .padding(.bottom, 12)
                        }
                        .padding(.vertical, 20)
                        .background(Color(hex: "17201D"))
                        .cornerRadius(20)
                        .padding()
                        .shadow(radius: 20)
                    }
                }
            }
            .sheet(isPresented: $showingBookPicker) {
                BookPickerView(selectedBook: $vm.selectedBook, books: vm.books, isPresented: $showingBookPicker)
            }
            .sheet(isPresented: $showingChapterPicker) {
                ChapterPickerView(
                    selectedChapter: $vm.selectedChapter,
                    maxChapters: vm.getChapterCount(),
                    isPresented: $showingChapterPicker
                )
            }
            .sheet(isPresented: $showingSearchView) {
                BibleSearchView(isPresented: $showingSearchView)
            }
        }
    }
}

// MARK: - Book Picker Subview
struct BookPickerView: View {
    @Binding var selectedBook: String
    let books: [String]
    @Binding var isPresented: Bool
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.charcoal.ignoresSafeArea()
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(books, id: \.self) { book in
                            Button(action: {
                                selectedBook = book
                                isPresented = false
                            }) {
                                Text(book)
                                    .font(Theme.sansFont(size: 16, weight: .medium))
                                    .foregroundColor(book == selectedBook ? Theme.charcoal : Theme.sand)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(book == selectedBook ? Theme.warmGold : Color.white.opacity(0.05))
                                    )
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Select Book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { isPresented = false }
                        .foregroundColor(Theme.warmGold)
                }
            }
        }
    }
}

// MARK: - Chapter Picker Subview
struct ChapterPickerView: View {
    @Binding var selectedChapter: Int
    let maxChapters: Int
    @Binding var isPresented: Bool
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.charcoal.ignoresSafeArea()
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(1...maxChapters, id: \.self) { ch in
                            Button(action: {
                                selectedChapter = ch
                                isPresented = false
                            }) {
                                Text("\(ch)")
                                    .font(Theme.sansFont(size: 16, weight: .bold))
                                    .foregroundColor(ch == selectedChapter ? Theme.charcoal : Theme.sand)
                                    .frame(width: 50, height: 50)
                                    .background(
                                        Circle()
                                            .fill(ch == selectedChapter ? Theme.warmGold : Color.white.opacity(0.05))
                                    )
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Select Chapter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { isPresented = false }
                        .foregroundColor(Theme.warmGold)
                }
            }
        }
    }
}
