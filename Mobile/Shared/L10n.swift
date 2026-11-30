import Foundation
import SwiftUI

/// English or German, following the phone's language; the same `t(en, de)` as in the Mac app.
func t(_ en: String, _ de: String) -> String {
    (Locale.preferredLanguages.first ?? "en").hasPrefix("de") ? de : en
}

/// The colours of the Mac app, so both feel like one product.
enum Desk {
    static func rgb(_ red: Double, _ green: Double, _ blue: Double) -> Color { Color(red: red / 255, green: green / 255, blue: blue / 255) }
    static let canvas = rgb(10, 10, 10)
    static let card = rgb(35, 35, 35)
    static let field = rgb(28, 28, 28)
    static let bubble = rgb(47, 107, 255)
    static let text = Color(white: 0.96)
    static let dim = Color(white: 0.96).opacity(0.66)
    static let faint = Color(white: 0.96).opacity(0.45)
    static let edge = Color(white: 0.96).opacity(0.10)
    static let primary = rgb(245, 245, 245)
    static let onPrimary = rgb(18, 18, 18)
    static let accent = rgb(77, 155, 255)
    /// Text and symbols on the blue accent: dark, since white on it reads at only 2.8:1 (this is 6.6:1).
    static let onAccent = rgb(18, 18, 18)
    static let success = rgb(0, 186, 105)
    static let working = rgb(14, 159, 90)
    static let warning = rgb(226, 134, 0)
}
