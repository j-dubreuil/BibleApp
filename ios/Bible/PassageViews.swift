import SwiftUI

/// Un passage affiché dans une ou plusieurs traductions (ex. Coran en arabe + anglais).
struct PassageCard: View {
    @Environment(BibleStore.self) private var store
    @AppStorage("fontSize") private var fontSize: Double = 19
    let passage: Passage
    let corpus: Corpus
    let translations: [Translation]
    var collapseAfter: Int = 8
    @State private var expanded = false

    private struct Block: Identifiable {
        let translation: Translation
        let verses: [Verse]
        var id: String { translation.id }
    }

    private var blocks: [Block] {
        translations.map { Block(translation: $0, verses: store.text(of: passage, in: $0)) }
    }

    var body: some View {
        let loaded = blocks
        let isLong = loaded.contains { $0.verses.count > collapseAfter }

        VStack(alignment: .leading, spacing: 12) {
            Text(store.reference(passage, corpus: corpus))
                .font(.subheadline.bold())
                .foregroundStyle(.tint)

            ForEach(loaded) { block in
                VStack(alignment: block.translation.isRightToLeft ? .trailing : .leading, spacing: 4) {
                    if translations.count > 1 {
                        Text(block.translation.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if block.verses.isEmpty {
                        Text("Texte non disponible dans cette traduction.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        let shown = expanded || !isLong ? block.verses : Array(block.verses.prefix(3))
                        PassageText(verses: shown,
                                    isRightToLeft: block.translation.isRightToLeft,
                                    fontSize: fontSize * 0.9)
                    }
                }
            }

            if isLong {
                Button(expanded ? "Réduire" : "Afficher tout le passage") {
                    withAnimation { expanded.toggle() }
                }
                .font(.footnote)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

/// Versets mis bout à bout, avec leurs numéros en petit ; gère l'hébreu et l'arabe (droite à gauche).
struct PassageText: View {
    let verses: [Verse]
    let isRightToLeft: Bool
    let fontSize: Double

    var body: some View {
        Text(attributed)
            .lineSpacing(fontSize * 0.3)
            .multilineTextAlignment(isRightToLeft ? .trailing : .leading)
            .frame(maxWidth: .infinity, alignment: isRightToLeft ? .trailing : .leading)
            .environment(\.layoutDirection, isRightToLeft ? .rightToLeft : .leftToRight)
            .textSelection(.enabled)
    }

    private var attributed: AttributedString {
        var result = AttributedString()
        var previousChapter: Int?
        for verse in verses {
            let label = previousChapter == nil || previousChapter == verse.chapter
                ? "\(verse.number)" : "\(verse.chapter):\(verse.number)"
            previousChapter = verse.chapter

            var number = AttributedString(label + " ")
            number.font = .system(size: fontSize * 0.6, weight: .semibold)
            number.foregroundColor = .secondary
            number.baselineOffset = fontSize * 0.3

            var body = AttributedString(verse.text + " ")
            body.font = isRightToLeft ? Font.system(size: fontSize * 1.15) : Font.system(size: fontSize, design: .serif)
            result += number + body
        }
        return result
    }
}

/// En-tête d'un thème parallèle : titre, nature du rapprochement, note.
struct ParallelHeader: View {
    let parallel: Parallel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(parallel.theme)
                .font(.title3.bold())
            Label(parallel.kind.label, systemImage: parallel.kind.symbol)
                .font(.caption.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(kindColor.opacity(0.15), in: Capsule())
                .foregroundStyle(kindColor)
            if !parallel.note.isEmpty {
                Text(parallel.note)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            if !parallel.period.isEmpty {
                Label(parallel.period, systemImage: "hourglass")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var kindColor: Color {
        switch parallel.kind {
        case .parallel: .blue
        case .quote: .green
        case .divergence: .orange
        }
    }
}

/// Encadré « Contexte » : époque racontée et époques de rédaction des textes affichés.
struct ContextBox: View {
    var period: String = ""
    let writings: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Contexte", systemImage: "clock")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            if !period.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Époque racontée").font(.caption.bold())
                    Text(period).font(.footnote)
                }
            }
            if !writings.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Mise par écrit").font(.caption.bold())
                    ForEach(writings, id: \.self) { line in
                        Text(line).font(.footnote)
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
    }
}

struct SectionTitle: View {
    let title: String
    var body: some View {
        Text(title)
            .font(.headline)
            .padding(.top, 8)
    }
}
