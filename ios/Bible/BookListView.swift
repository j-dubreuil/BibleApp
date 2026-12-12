import SwiftUI

/// Liste des livres (groupés par testament) puis grille des chapitres.
struct BookListView: View {
    @Environment(BibleStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var filter = ""
    let onSelect: (_ bookCode: String, _ chapter: Int) -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        CanonInfoView()
                    } label: {
                        Label("Pourquoi certaines Bibles ont plus de livres ?", systemImage: "books.vertical")
                    }
                }

                ForEach(Testament.allCases, id: \.self) { testament in
                    let books = filteredBooks.filter { $0.testament == testament }
                    if !books.isEmpty {
                        Section(testament.title) {
                            ForEach(books) { book in
                                NavigationLink(value: book) {
                                    HStack {
                                        Text(book.name)
                                        if book.isDeuterocanonical {
                                            Text("Deutérocanonique")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color(.tertiarySystemFill), in: Capsule())
                                        }
                                        Spacer()
                                        if book.code == store.position.bookCode {
                                            Image(systemName: "bookmark.fill")
                                                .foregroundStyle(.tint)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Livres")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $filter, prompt: "Filtrer les livres")
            .navigationDestination(for: Book.self) { book in
                ChapterGridView(book: book, onSelect: onSelect)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }

    private var filteredBooks: [Book] {
        let query = filter.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return store.books }
        return store.books.filter {
            $0.name.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }
}

struct ChapterGridView: View {
    @Environment(BibleStore.self) private var store
    let book: Book
    let onSelect: (_ bookCode: String, _ chapter: Int) -> Void

    private let columns = [GridItem(.adaptive(minimum: 56), spacing: 10)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(1...max(book.chapterCount, 1), id: \.self) { chapter in
                    let isCurrent = book.code == store.position.bookCode && chapter == store.position.chapter
                    Button {
                        onSelect(book.code, chapter)
                    } label: {
                        Text("\(chapter)")
                            .font(.body.monospacedDigit().weight(isCurrent ? .bold : .regular))
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered)
                    .tint(isCurrent ? .accentColor : .secondary)
                }
            }
            .padding()
        }
        .navigationTitle(book.name)
    }
}
