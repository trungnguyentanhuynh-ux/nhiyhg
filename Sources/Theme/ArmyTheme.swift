import SwiftUI

enum ArmyTheme {
    static let bg = Color(hex: 0x0C0E12)
    static let card = Color(hex: 0x14171F)
    static let cardElevated = Color(hex: 0x1B202B)
    static let border = Color(hex: 0x2A3140)
    static let textPrimary = Color(hex: 0xEEF2F7)
    static let textMuted = Color(hex: 0x8B95A7)

    static let cyan = Color(hex: 0x56D6F8)
    static let green = Color(hex: 0x40E894)
    static let amber = Color(hex: 0xF8C040)
    static let red = Color(hex: 0xF8525E)

    // Authentic Mobi Army 3 dialog palette (from original character creation screen)
    static let panelBlueTop = Color(hex: 0x62849E)
    static let panelBlueBot = Color(hex: 0x4A677F)
    static let panelBevelLight = Color(hex: 0x8EB2CC)
    static let panelBevelDark = Color(hex: 0x1E2C3A)
    static let inputKhaki = Color(hex: 0x8F8C60)
    static let inputKhakiDark = Color(hex: 0x636141)
    static let goldBtnTop = Color(hex: 0xB89B54)
    static let goldBtnBot = Color(hex: 0x8A6F32)
    static let goldBtnBorder = Color(hex: 0x3A2C12)
    static let goldBtnHighlight = Color(hex: 0xDFC47B)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

struct ArmyCardModifier: ViewModifier {
    var borderColor: Color = ArmyTheme.border
    var fillColor: Color = ArmyTheme.card

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(fillColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
    }
}

extension View {
    func armyCard(border: Color = ArmyTheme.border, fill: Color = ArmyTheme.card) -> some View {
        modifier(ArmyCardModifier(borderColor: border, fillColor: fill))
    }
}
