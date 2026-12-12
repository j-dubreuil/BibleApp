import Foundation

/// Correspondance entre les deux numérotations des Psaumes :
/// - grecque : Bible grecque (Septante), Vulgate latine, liturgie orthodoxe ;
/// - hébraïque : Bible hébraïque, Bibles protestantes, la plupart des Bibles catholiques récentes.
///
/// Les deux comptent 150 psaumes, mais regroupent certains textes différemment
/// (ex. le Psaume 9 grec réunit les Psaumes 9 et 10 hébreux).
enum PsalmNumbering {

    struct Match {
        /// Numéro(s) correspondant(s) dans l'autre numérotation.
        let numbers: [Int]
        /// Vrai quand ce psaume n'est qu'une partie de l'autre (ex. Ps 114 grec ⊂ Ps 116 hébreu).
        let isPart: Bool

        /// « Ce psaume porte le numéro 23 dans les Bibles hébraïques et protestantes. »
        func sentence(for place: String) -> String {
            if isPart, let n = numbers.first {
                return "Ce psaume fait partie du Psaume \(n) \(place)."
            }
            if numbers.count == 2 {
                return "Ce psaume correspond aux Psaumes \(numbers[0]) et \(numbers[1]) \(place)."
            }
            return "Ce psaume porte le numéro \(numbers[0]) \(place)."
        }
    }

    /// Numéro grec ou latin → numéro hébreu. `nil` quand les deux sont identiques.
    static func hebrew(fromGreek n: Int) -> Match? {
        switch n {
        case 9: return Match(numbers: [9, 10], isPart: false)
        case 10...112: return Match(numbers: [n + 1], isPart: false)
        case 113: return Match(numbers: [114, 115], isPart: false)
        case 114, 115: return Match(numbers: [116], isPart: true)
        case 116...145: return Match(numbers: [n + 1], isPart: false)
        case 146, 147: return Match(numbers: [147], isPart: true)
        default: return nil // 1-8 et 148-150 : même numéro
        }
    }

    /// Numéro hébreu → numéro grec ou latin. `nil` quand les deux sont identiques.
    static func greek(fromHebrew n: Int) -> Match? {
        switch n {
        case 9, 10: return Match(numbers: [9], isPart: true)
        case 11...113: return Match(numbers: [n - 1], isPart: false)
        case 114, 115: return Match(numbers: [113], isPart: true)
        case 116: return Match(numbers: [114, 115], isPart: false)
        case 117...146: return Match(numbers: [n - 1], isPart: false)
        case 147: return Match(numbers: [146, 147], isPart: false)
        default: return nil // 1-8 et 148-150 : même numéro
        }
    }
}
