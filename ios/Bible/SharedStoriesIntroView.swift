import SwiftUI

/// Explique ce que l'app rapproche, et ce qu'elle ne prétend pas faire.
/// Affiché automatiquement la première fois, puis via le bouton (i).
struct SharedStoriesIntroView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("La Bible, la Torah et le Coran sont des textes d'origines et d'époques différentes. Ils partagent pourtant de nombreux personnages et récits : Adam, Noé, Abraham, Joseph, Moïse, Marie, Jésus…")
                        .font(.body)

                    IntroSection(title: "Ce que fait l'app", symbol: "checkmark.circle", tint: .blue, points: [
                        "Elle rapproche des passages qui parlent du même personnage ou du même récit.",
                        "La Torah correspond aux cinq premiers livres de la Bible (Genèse à Deutéronome) : pour ces livres, l'app montre le même passage en hébreu et dans sa traduction anglaise de référence pour les lecteurs juifs (JPS 1917).",
                        "Chaque thème indique l'époque racontée et l'époque où chaque texte a été mis par écrit.",
                    ])

                    IntroSection(title: "Ce qu'elle ne prétend pas faire", symbol: "xmark.circle", tint: .orange, points: [
                        "Affirmer que ces textes disent la même chose : les récits diffèrent souvent, et l'app le signale (« Divergence »).",
                        "Établir une chronologie commune : le Coran ne suit pas l'ordre des récits bibliques, et les textes ont été écrits à des siècles d'écart.",
                        "Trancher entre les traditions : chacune lit et interprète ces textes à sa manière.",
                    ])

                    Text("Les dates de rédaction sont des estimations d'historiens ; la tradition de chaque religion est indiquée quand elle diffère.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("Récits en commun")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                Button {
                    dismiss()
                } label: {
                    Text("J'ai compris")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .padding()
                .background(.bar)
            }
        }
    }
}

private struct IntroSection: View {
    let title: String
    let symbol: String
    let tint: Color
    let points: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            ForEach(points, id: \.self) { point in
                Label {
                    Text(point)
                } icon: {
                    Image(systemName: symbol)
                        .foregroundStyle(tint)
                }
                .font(.callout)
            }
        }
    }
}

/// Bouton (i) qui ouvre l'explication.
struct SharedStoriesInfoButton: View {
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Image(systemName: "info.circle")
        }
        .accessibilityLabel("À propos des récits en commun")
        .sheet(isPresented: $showing) {
            SharedStoriesIntroView()
        }
    }
}
