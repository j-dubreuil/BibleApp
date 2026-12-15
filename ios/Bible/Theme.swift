import SwiftUI
import UIKit

/// Couleurs de l'app, inspirées des manuscrits enluminés (comme la version web) :
/// bleu lapis pour les bandeaux, or pour les lettrines, rouge « rubrique » pour les numéros de verset.
enum Theme {
    static let lapis = Color(uiLapis)
    static let lapisDeep = Color(light: 0x142A57, dark: 0x0D1A38)
    static let gold = Color(light: 0xB8901F, dark: 0xD9B64A)
    static let goldLight = Color(uiGoldLight)
    static let rubric = Color(light: 0xA3241F, dark: 0xE57F6A)
    static let vellum = Color(light: 0xFFFDF9, dark: 0x171D2C)
    static let mist = Color(light: 0xE8ECF3, dark: 0x0D1A38)
    static let onLapis = Color(uiOnLapis)
    /// Liens et boutons : lapis en mode clair, or en mode sombre.
    static let accent = Color(light: 0x1D3A75, dark: 0xECD27E)

    static let uiLapis = UIColor(light: 0x1D3A75, dark: 0x223F7C)
    static let uiGoldLight = UIColor(light: 0xE2C45C, dark: 0xECD27E)
    static let uiOnLapis = UIColor(hex: 0xF4F1E8)

    /// Police de lecture : la serif du système (New York).
    static func serif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func kindColor(_ kind: ParallelKind) -> Color {
        switch kind {
        case .parallel: Color(light: 0x2C7A55, dark: 0x6FCF9B)
        case .quote: Color(light: 0x2A63A8, dark: 0x86B4EC)
        case .divergence: rubric
        }
    }

    /// Barres de navigation bleu lapis, titres en serif, boutons dorés.
    static func applyNavigationBarStyle() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = uiLapis
        appearance.shadowColor = .clear
        appearance.titleTextAttributes = [.foregroundColor: uiOnLapis, .font: serifUIFont(18, weight: .semibold)]
        appearance.largeTitleTextAttributes = [.foregroundColor: uiOnLapis, .font: serifUIFont(32, weight: .semibold)]
        let bar = UINavigationBar.appearance()
        bar.standardAppearance = appearance
        bar.scrollEdgeAppearance = appearance
        bar.compactAppearance = appearance
        bar.tintColor = uiGoldLight
    }

    private static func serifUIFont(_ size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = base.fontDescriptor.withDesign(.serif) else { return base }
        return UIFont(descriptor: descriptor, size: size)
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }

    convenience init(light: UInt32, dark: UInt32) {
        self.init { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        }
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(UIColor(light: light, dark: dark))
    }
}

/// Texte dont la première lettre est une grande initiale dorée (ouverture de chapitre, verset du jour).
func textWithInitial(_ text: String, size: CGFloat, initialColor: Color) -> Text {
    guard let index = text.firstIndex(where: { $0.isLetter }) else {
        return Text(text).font(Theme.serif(size))
    }
    let before = String(text[..<index])
    let letter = String(text[index])
    let after = String(text[text.index(after: index)...])
    return Text(before).font(Theme.serif(size))
        + Text(letter).font(Theme.serif(size * 2.6)).foregroundStyle(initialColor)
        + Text(after).font(Theme.serif(size))
}
