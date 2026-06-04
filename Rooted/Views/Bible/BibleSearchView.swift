import SwiftUI

struct BibleSearchView: View {
    @EnvironmentObject var vm: BibleViewModel
    @Binding var isPresented: Bool
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.charcoal.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Custom Search Input
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(Theme.mutedGray)
                        
                        TextField("Search keywords (e.g. faith, covenant)", text: $vm.searchQuery)
                            .foregroundColor(Theme.sand)
                            .font(Theme.sansFont(size: 16))
                            .autocorrectionDisabled()
                        
                        if !vm.searchQuery.isEmpty {
                            Button(action: { vm.searchQuery = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(Theme.mutedGray)
                            }
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                    .padding()
                    
                    // Search Results List
                    if vm.searchQuery.isEmpty {
                        VStack(spacing: 12) {
                            Spacer()
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 40))
                                .foregroundColor(Theme.mutedGray.opacity(0.5))
                            Text("Search the offline KJV Bible")
                                .font(Theme.sansFont(size: 16, weight: .semibold))
                                .foregroundColor(Theme.mutedGray)
                            Text("Results are displayed instantly as you type.")
                                .font(Theme.sansFont(size: 14))
                                .foregroundColor(Theme.mutedGray.opacity(0.8))
                                .multilineTextAlignment(.center)
                            Spacer()
                        }
                        .padding()
                    } else if vm.searchResults.isEmpty {
                        VStack(spacing: 12) {
                            Spacer()
                            Image(systemName: "questionmark.circle")
                                .font(.system(size: 40))
                                .foregroundColor(Theme.mutedGray.opacity(0.5))
                            Text("No verses found")
                                .font(Theme.sansFont(size: 16, weight: .semibold))
                                .foregroundColor(Theme.mutedGray)
                            Text("Try searching for different keywords.")
                                .font(Theme.sansFont(size: 14))
                                .foregroundColor(Theme.mutedGray.opacity(0.8))
                            Spacer()
                        }
                        .padding()
                    } else {
                        List(vm.searchResults) { verse in
                            Button(action: {
                                vm.selectedBook = verse.book
                                vm.selectedChapter = verse.chapter
                                isPresented = false
                            }) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(verse.reference)
                                        .font(Theme.sansFont(size: 14, weight: .bold))
                                        .foregroundColor(Theme.warmGold)
                                    
                                    Text(verse.text)
                                        .font(Theme.scriptureFont(size: 16))
                                        .foregroundColor(Theme.sand)
                                        .multilineTextAlignment(.leading)
                                }
                                .padding(.vertical, 8)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparatorTint(Theme.mutedGray.opacity(0.3))
                        }
                        .listStyle(.plain)
                    }
                }
            }
            .navigationTitle("Search Scripture")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        isPresented = false
                    }
                    .foregroundColor(Theme.warmGold)
                }
            }
        }
    }
}

#Preview {
    BibleSearchView(isPresented: .constant(true))
        .environmentObject(AppContainer.shared.bibleViewModel)
}
