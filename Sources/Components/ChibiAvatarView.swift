import SwiftUI

struct ChibiAvatarView: View {
    let planet: PlanetType
    let hair: HairStyleID
    var scale: CGFloat = 1.0
    var facingRight: Bool = true
    var action: ChibiActionState = .idle
    var headOnly: Bool = false
    var bobOffset: CGFloat = 0

    private let outline = Color(red: 0.09, green: 0.09, blue: 0.11)

    private var skinColor: Color {
        switch planet {
        case .earth, .saiyan:
            return Color(red: 0.99, green: 0.84, blue: 0.72)
        case .namek:
            return hair == .kami
                ? Color(red: 0.45, green: 0.67, blue: 0.25)
                : Color(red: 0.43, green: 0.76, blue: 0.22)
        }
    }

    private var skinShadow: Color {
        switch planet {
        case .earth, .saiyan:
            return Color(red: 0.90, green: 0.70, blue: 0.56)
        case .namek:
            return Color(red: 0.30, green: 0.56, blue: 0.16)
        }
    }

    var body: some View {
        ZStack {
            if headOnly {
                chibiHead
                    .scaleEffect(scale * 1.15)
            } else {
                ZStack(alignment: .bottom) {
                    Ellipse()
                        .fill(Color.black.opacity(action == .fly ? 0.14 : 0.32))
                        .frame(width: 44, height: 10)
                        .offset(y: action == .fly ? 18 : 2)

                    if action == .fly || action == .blast {
                        auraGlow
                    }

                    // Ghép 3 phần chuẩn NRO: Đuôi -> Chân (Leg) -> Thân (Body) -> Đầu (Head)
                    ZStack {
                        if planet == .saiyan {
                            saiyanTail
                                .offset(x: -17, y: 14)
                        }

                        chibiLegs
                            .offset(y: 22)

                        chibiBody
                            .offset(y: 7)

                        chibiHead
                            .offset(y: -17 + bobOffset * 0.6)
                    }
                    .offset(y: action == .fly ? -10 + bobOffset : bobOffset)
                    .rotationEffect(.degrees(action == .fly ? 8 : (action == .walk ? 3 : 0)))
                }
                .scaleEffect(x: facingRight ? scale : -scale, y: scale)
            }
        }
        .frame(width: headOnly ? 60 * scale : 90 * scale, height: headOnly ? 60 * scale : 112 * scale)
    }

    private var auraGlow: some View {
        ZStack {
            Capsule()
                .fill(planet.auraColor.opacity(0.28))
                .frame(width: 58, height: 76)
                .blur(radius: 6)
            Capsule()
                .stroke(planet.auraColor.opacity(0.75), lineWidth: 2)
                .frame(width: 50, height: 68)
                .blur(radius: 1.5)
        }
        .offset(y: -6)
    }

    // MARK: - Leg (Quần vải đen / Quần sợi len / Quần vải thô)
    private var chibiLegs: some View {
        let pantColor: Color = {
            switch planet {
            case .earth: return Color(red: 0.17, green: 0.19, blue: 0.23)
            case .namek: return Color(red: 0.38, green: 0.27, blue: 0.20)
            case .saiyan: return Color(red: 0.25, green: 0.24, blue: 0.25)
            }
        }()

        let shoeColor: Color = {
            switch planet {
            case .earth: return Color(red: 0.20, green: 0.23, blue: 0.30)
            case .namek: return Color(red: 0.32, green: 0.22, blue: 0.16)
            case .saiyan: return Color(red: 0.22, green: 0.20, blue: 0.20)
            }
        }()

        let walkShift: CGFloat = action == .walk ? 3.5 : 0

        return ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(pantColor)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(outline, lineWidth: 2))
                .frame(width: 14, height: 18)
                .rotationEffect(.degrees(action == .walk ? -14 : 6))
                .offset(x: -7 - walkShift * 0.4, y: 0)

            RoundedRectangle(cornerRadius: 6)
                .fill(pantColor)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(outline, lineWidth: 2))
                .frame(width: 14, height: 18)
                .rotationEffect(.degrees(action == .walk ? 14 : -6))
                .offset(x: 7 + walkShift * 0.4, y: 0)

            Capsule()
                .fill(shoeColor)
                .overlay(Capsule().stroke(outline, lineWidth: 2))
                .frame(width: 15, height: 8)
                .offset(x: -9 - walkShift * 0.5, y: 10)

            Capsule()
                .fill(shoeColor)
                .overlay(Capsule().stroke(outline, lineWidth: 2))
                .frame(width: 15, height: 8)
                .offset(x: 9 + walkShift * 0.5, y: 10)
        }
    }

    // MARK: - Body (Áo vải 3 lỗ / Áo sợi len / Áo vải thô)
    private var chibiBody: some View {
        let shirtColor: Color = {
            switch planet {
            case .earth: return Color(red: 0.95, green: 0.96, blue: 0.98)
            case .namek: return Color(red: 0.67, green: 0.56, blue: 0.41)
            case .saiyan: return Color(red: 0.36, green: 0.33, blue: 0.31)
            }
        }()

        let sashColor: Color = {
            switch planet {
            case .earth: return Color(red: 0.48, green: 0.23, blue: 0.16)
            case .namek: return Color(red: 0.25, green: 0.19, blue: 0.15)
            case .saiyan: return Color(red: 0.22, green: 0.27, blue: 0.36)
            }
        }()

        return ZStack {
            Capsule()
                .fill(planet == .namek ? Color(red: 0.88, green: 0.52, blue: 0.58) : skinColor)
                .overlay(Capsule().stroke(outline, lineWidth: 2))
                .frame(width: 9, height: 16)
                .rotationEffect(.degrees(action == .punch ? -35 : 22))
                .offset(x: -14, y: 2)

            RoundedRectangle(cornerRadius: 7)
                .fill(shirtColor)
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(outline, lineWidth: 2.2))
                .frame(width: 24, height: 22)

            if planet == .earth {
                Circle()
                    .fill(skinColor)
                    .frame(width: 11, height: 8)
                    .offset(y: -9)
            } else {
                Path { p in
                    p.move(to: CGPoint(x: 6, y: 0))
                    p.addLine(to: CGPoint(x: 12, y: 9))
                    p.addLine(to: CGPoint(x: 18, y: 0))
                }
                .stroke(outline, lineWidth: 1.8)
                .frame(width: 24, height: 22)
            }

            RoundedRectangle(cornerRadius: 2)
                .fill(sashColor)
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(outline, lineWidth: 1.5))
                .frame(width: 25, height: 5)
                .offset(y: 9)

            Capsule()
                .fill(planet == .namek ? Color(red: 0.88, green: 0.52, blue: 0.58) : skinColor)
                .overlay(Capsule().stroke(outline, lineWidth: 2))
                .frame(width: action == .punch || action == .blast ? 18 : 9, height: 9)
                .rotationEffect(.degrees(action == .punch || action == .blast ? 0 : -26))
                .offset(x: action == .punch || action == .blast ? 17 : 14, y: action == .punch ? -1 : 2)

            Circle()
                .fill(skinColor)
                .overlay(Circle().stroke(outline, lineWidth: 2))
                .frame(width: 9, height: 9)
                .offset(x: action == .punch || action == .blast ? 24 : 15, y: action == .punch ? -1 : 7)
        }
    }

    private var saiyanTail: some View {
        Path { path in
            path.move(to: CGPoint(x: 18, y: 8))
            path.addCurve(
                to: CGPoint(x: 0, y: 0),
                control1: CGPoint(x: 8, y: 14),
                control2: CGPoint(x: 2, y: 10)
            )
        }
        .stroke(outline, style: StrokeStyle(lineWidth: 8, lineCap: .round))
        .overlay(
            Path { path in
                path.move(to: CGPoint(x: 18, y: 8))
                path.addCurve(
                    to: CGPoint(x: 0, y: 0),
                    control1: CGPoint(x: 8, y: 14),
                    control2: CGPoint(x: 2, y: 10)
                )
            }
            .stroke(Color(red: 0.45, green: 0.28, blue: 0.17), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        )
        .frame(width: 22, height: 18)
    }

    // MARK: - Head (9 kiểu đầu chuẩn NRO)
    private var chibiHead: some View {
        ZStack {
            if planet == .namek {
                namekEars
            } else {
                Circle()
                    .fill(skinColor)
                    .overlay(Circle().stroke(outline, lineWidth: 2))
                    .frame(width: 9, height: 9)
                    .offset(x: -16, y: 2)
                Circle()
                    .fill(skinColor)
                    .overlay(Circle().stroke(outline, lineWidth: 2))
                    .frame(width: 9, height: 9)
                    .offset(x: 16, y: 2)
            }

            RoundedRectangle(cornerRadius: 15)
                .fill(
                    LinearGradient(
                        colors: [skinColor, skinShadow.opacity(0.85)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(RoundedRectangle(cornerRadius: 15).stroke(outline, lineWidth: 2.3))
                .frame(width: 33, height: 30)

            if planet == .namek {
                namekAntennae
            }

            chibiFaceFeatures
            hairOverlay
        }
    }

    private var namekEars: some View {
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: 8, y: 4))
                p.addLine(to: CGPoint(x: -4, y: 0))
                p.addLine(to: CGPoint(x: 6, y: 12))
                p.closeSubpath()
            }
            .fill(skinColor)
            .overlay(
                Path { p in
                    p.move(to: CGPoint(x: 8, y: 4))
                    p.addLine(to: CGPoint(x: -4, y: 0))
                    p.addLine(to: CGPoint(x: 6, y: 12))
                    p.closeSubpath()
                }.stroke(outline, lineWidth: 2)
            )
            .frame(width: 12, height: 14)
            .offset(x: -18, y: 0)

            Path { p in
                p.move(to: CGPoint(x: 4, y: 4))
                p.addLine(to: CGPoint(x: 16, y: 0))
                p.addLine(to: CGPoint(x: 6, y: 12))
                p.closeSubpath()
            }
            .fill(skinColor)
            .overlay(
                Path { p in
                    p.move(to: CGPoint(x: 4, y: 4))
                    p.addLine(to: CGPoint(x: 16, y: 0))
                    p.addLine(to: CGPoint(x: 6, y: 12))
                    p.closeSubpath()
                }.stroke(outline, lineWidth: 2)
            )
            .frame(width: 12, height: 14)
            .offset(x: 18, y: 0)
        }
    }

    private var namekAntennae: some View {
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: 10, y: 12))
                p.addQuadCurve(to: CGPoint(x: 2, y: 2), control: CGPoint(x: 8, y: 1))
            }
            .stroke(outline, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            .overlay(
                Path { p in
                    p.move(to: CGPoint(x: 10, y: 12))
                    p.addQuadCurve(to: CGPoint(x: 2, y: 2), control: CGPoint(x: 8, y: 1))
                }
                .stroke(skinColor, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            )
            .frame(width: 14, height: 14)
            .offset(x: -7, y: -13)

            Path { p in
                p.move(to: CGPoint(x: 4, y: 12))
                p.addQuadCurve(to: CGPoint(x: 12, y: 2), control: CGPoint(x: 6, y: 1))
            }
            .stroke(outline, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            .overlay(
                Path { p in
                    p.move(to: CGPoint(x: 4, y: 12))
                    p.addQuadCurve(to: CGPoint(x: 12, y: 2), control: CGPoint(x: 6, y: 1))
                }
                .stroke(skinColor, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            )
            .frame(width: 14, height: 14)
            .offset(x: 7, y: -13)
        }
    }

    private var chibiFaceFeatures: some View {
        ZStack {
            HStack(spacing: 6) {
                eyeView
                eyeView
            }
            .offset(x: 1.5, y: 2)

            HStack(spacing: 5) {
                Rectangle()
                    .fill(outline)
                    .frame(width: 9, height: 2.4)
                    .rotationEffect(.degrees(14))
                Rectangle()
                    .fill(outline)
                    .frame(width: 9, height: 2.4)
                    .rotationEffect(.degrees(-14))
            }
            .offset(x: 1.5, y: -4.5)

            if hair == .yamcha {
                Path { p in
                    p.move(to: CGPoint(x: 0, y: 0))
                    p.addLine(to: CGPoint(x: 6, y: 4))
                    p.move(to: CGPoint(x: 2, y: 4))
                    p.addLine(to: CGPoint(x: 4, y: 0))
                }
                .stroke(Color(red: 0.65, green: 0.25, blue: 0.22), lineWidth: 1.3)
                .frame(width: 8, height: 6)
                .offset(x: -7, y: 7)
            }

            if hair == .krillin {
                VStack(spacing: 2.5) {
                    HStack(spacing: 4) {
                        Circle().fill(Color.brown).frame(width: 2.4, height: 2.4)
                        Circle().fill(Color.brown).frame(width: 2.4, height: 2.4)
                    }
                    HStack(spacing: 4) {
                        Circle().fill(Color.brown).frame(width: 2.4, height: 2.4)
                        Circle().fill(Color.brown).frame(width: 2.4, height: 2.4)
                    }
                    HStack(spacing: 4) {
                        Circle().fill(Color.brown).frame(width: 2.4, height: 2.4)
                        Circle().fill(Color.brown).frame(width: 2.4, height: 2.4)
                    }
                }
                .offset(x: 1, y: -9)
            }

            if hair == .kami {
                Path { p in
                    p.move(to: CGPoint(x: 0, y: 2))
                    p.addLine(to: CGPoint(x: 12, y: 2))
                    p.move(to: CGPoint(x: 2, y: 5))
                    p.addLine(to: CGPoint(x: 10, y: 5))
                }
                .stroke(outline.opacity(0.65), lineWidth: 1.1)
                .frame(width: 12, height: 7)
                .offset(x: 1, y: -9)
            }

            Path { p in
                p.move(to: CGPoint(x: 0, y: 1))
                p.addQuadCurve(to: CGPoint(x: 7, y: 0), control: CGPoint(x: 3.5, y: 3))
            }
            .stroke(outline, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            .frame(width: 8, height: 4)
            .offset(x: 1.5, y: 9.5)
        }
    }

    private var eyeView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(outline, lineWidth: 1.5))
                .frame(width: 8, height: 8.5)
            Circle()
                .fill(outline)
                .frame(width: 4.2, height: 4.8)
                .offset(x: 0.6, y: 0.4)
            Circle()
                .fill(Color.white)
                .frame(width: 1.6, height: 1.6)
                .offset(x: -0.5, y: -1)
        }
    }

    @ViewBuilder
    private var hairOverlay: some View {
        let hairDark = Color(red: 0.13, green: 0.14, blue: 0.18)

        switch hair {
        case .gohan:
            SpikyHairShape(style: .gohan)
                .fill(hairDark)
                .overlay(SpikyHairShape(style: .gohan).stroke(outline, lineWidth: 2))
                .frame(width: 48, height: 34)
                .offset(y: -15)

        case .krillin:
            Ellipse()
                .fill(Color.white.opacity(0.35))
                .frame(width: 10, height: 4)
                .offset(x: -5, y: -10)

        case .yamcha:
            SpikyHairShape(style: .yamcha)
                .fill(hairDark)
                .overlay(SpikyHairShape(style: .yamcha).stroke(outline, lineWidth: 2))
                .frame(width: 52, height: 42)
                .offset(y: -8)

        case .octieu, .kami:
            EmptyView()

        case .piccolo:
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(red: 0.94, green: 0.95, blue: 0.97))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(outline, lineWidth: 2))
                    .frame(width: 38, height: 15)
                    .offset(y: -14)
                Rectangle()
                    .fill(Color(red: 0.56, green: 0.34, blue: 0.78))
                    .frame(width: 34, height: 3.5)
                    .offset(y: -9)
            }

        case .cadic:
            SpikyHairShape(style: .cadic)
                .fill(hairDark)
                .overlay(SpikyHairShape(style: .cadic).stroke(outline, lineWidth: 2))
                .frame(width: 44, height: 40)
                .offset(y: -19)

        case .radic:
            ZStack {
                SpikyHairShape(style: .radic)
                    .fill(hairDark)
                    .overlay(SpikyHairShape(style: .radic).stroke(outline, lineWidth: 2))
                    .frame(width: 54, height: 46)
                    .offset(y: -10)
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(red: 0.25, green: 0.85, blue: 0.45).opacity(0.75))
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(Color.gray, lineWidth: 1.5))
                    .frame(width: 11, height: 7)
                    .offset(x: 9, y: 1.5)
            }

        case .kakalot:
            SpikyHairShape(style: .kakalot)
                .fill(hairDark)
                .overlay(SpikyHairShape(style: .kakalot).stroke(outline, lineWidth: 2))
                .frame(width: 56, height: 36)
                .offset(y: -15)
        }
    }
}

private struct SpikyHairShape: Shape {
    enum Variant { case gohan, yamcha, cadic, radic, kakalot }
    let style: Variant

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()

        switch style {
        case .gohan:
            p.move(to: CGPoint(x: w * 0.16, y: h * 0.86))
            p.addLine(to: CGPoint(x: w * 0.04, y: h * 0.46))
            p.addLine(to: CGPoint(x: w * 0.22, y: h * 0.42))
            p.addLine(to: CGPoint(x: w * 0.14, y: h * 0.08))
            p.addLine(to: CGPoint(x: w * 0.42, y: h * 0.24))
            p.addLine(to: CGPoint(x: w * 0.52, y: h * 0.02))
            p.addLine(to: CGPoint(x: w * 0.68, y: h * 0.28))
            p.addLine(to: CGPoint(x: w * 0.90, y: h * 0.16))
            p.addLine(to: CGPoint(x: w * 0.82, y: h * 0.50))
            p.addLine(to: CGPoint(x: w * 0.94, y: h * 0.68))
            p.addLine(to: CGPoint(x: w * 0.78, y: h * 0.82))
            p.addLine(to: CGPoint(x: w * 0.64, y: h * 0.58))
            p.addLine(to: CGPoint(x: w * 0.52, y: h * 0.80))
            p.addLine(to: CGPoint(x: w * 0.36, y: h * 0.58))
            p.closeSubpath()

        case .cadic:
            p.move(to: CGPoint(x: w * 0.18, y: h * 0.88))
            p.addLine(to: CGPoint(x: w * 0.10, y: h * 0.32))
            p.addLine(to: CGPoint(x: w * 0.28, y: h * 0.42))
            p.addLine(to: CGPoint(x: w * 0.28, y: h * 0.08))
            p.addLine(to: CGPoint(x: w * 0.46, y: h * 0.22))
            p.addLine(to: CGPoint(x: w * 0.52, y: h * 0.0))
            p.addLine(to: CGPoint(x: w * 0.68, y: h * 0.24))
            p.addLine(to: CGPoint(x: w * 0.86, y: h * 0.12))
            p.addLine(to: CGPoint(x: w * 0.88, y: h * 0.62))
            p.addLine(to: CGPoint(x: w * 0.80, y: h * 0.88))
            p.addLine(to: CGPoint(x: w * 0.68, y: h * 0.66))
            p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.82))
            p.addLine(to: CGPoint(x: w * 0.32, y: h * 0.66))
            p.closeSubpath()

        case .kakalot:
            p.move(to: CGPoint(x: w * 0.18, y: h * 0.86))
            p.addLine(to: CGPoint(x: w * 0.0, y: h * 0.58))
            p.addLine(to: CGPoint(x: w * 0.16, y: h * 0.46))
            p.addLine(to: CGPoint(x: w * 0.04, y: h * 0.20))
            p.addLine(to: CGPoint(x: w * 0.32, y: h * 0.26))
            p.addLine(to: CGPoint(x: w * 0.48, y: h * 0.0))
            p.addLine(to: CGPoint(x: w * 0.64, y: h * 0.26))
            p.addLine(to: CGPoint(x: w * 0.94, y: h * 0.16))
            p.addLine(to: CGPoint(x: w * 0.82, y: h * 0.44))
            p.addLine(to: CGPoint(x: w * 1.0, y: h * 0.58))
            p.addLine(to: CGPoint(x: w * 0.80, y: h * 0.78))
            p.addLine(to: CGPoint(x: w * 0.64, y: h * 0.58))
            p.addLine(to: CGPoint(x: w * 0.48, y: h * 0.78))
            p.addLine(to: CGPoint(x: w * 0.34, y: h * 0.58))
            p.closeSubpath()

        case .yamcha, .radic:
            p.move(to: CGPoint(x: w * 0.04, y: h * 0.95))
            p.addLine(to: CGPoint(x: w * 0.10, y: h * 0.58))
            p.addLine(to: CGPoint(x: w * 0.02, y: h * 0.36))
            p.addLine(to: CGPoint(x: w * 0.22, y: h * 0.30))
            p.addLine(to: CGPoint(x: w * 0.26, y: h * 0.05))
            p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.18))
            p.addLine(to: CGPoint(x: w * 0.64, y: h * 0.02))
            p.addLine(to: CGPoint(x: w * 0.80, y: h * 0.26))
            p.addLine(to: CGPoint(x: w * 0.98, y: h * 0.34))
            p.addLine(to: CGPoint(x: w * 0.90, y: h * 0.62))
            p.addLine(to: CGPoint(x: w * 0.96, y: h * 0.95))
            p.addLine(to: CGPoint(x: w * 0.78, y: h * 0.76))
            p.addLine(to: CGPoint(x: w * 0.76, y: h * 0.44))
            p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.54))
            p.addLine(to: CGPoint(x: w * 0.24, y: h * 0.44))
            p.addLine(to: CGPoint(x: w * 0.22, y: h * 0.76))
            p.closeSubpath()
        }

        return p
    }
}
