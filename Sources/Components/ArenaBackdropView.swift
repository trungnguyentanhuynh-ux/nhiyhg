import SwiftUI

struct ArenaBackdropView: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.15, green: 0.64, blue: 0.96),
                        Color(red: 0.56, green: 0.86, blue: 0.99),
                        Color(red: 0.86, green: 0.96, blue: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                cloudCluster(width: w * 0.26)
                    .position(x: w * 0.22, y: h * 0.16)
                cloudCluster(width: w * 0.24)
                    .position(x: w * 0.76, y: h * 0.14)

                Path { p in
                    p.move(to: CGPoint(x: 0, y: h * 0.62))
                    p.addLine(to: CGPoint(x: w * 0.16, y: h * 0.44))
                    p.addLine(to: CGPoint(x: w * 0.34, y: h * 0.56))
                    p.addLine(to: CGPoint(x: w * 0.74, y: h * 0.46))
                    p.addLine(to: CGPoint(x: w, y: h * 0.58))
                    p.addLine(to: CGPoint(x: w, y: h * 0.70))
                    p.addLine(to: CGPoint(x: 0, y: h * 0.70))
                    p.closeSubpath()
                }
                .fill(Color(red: 0.36, green: 0.72, blue: 0.45).opacity(0.65))

                VStack(spacing: 0) {
                    Spacer()
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.98, green: 0.86, blue: 0.42), Color(red: 0.84, green: 0.62, blue: 0.20)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color(red: 0.52, green: 0.33, blue: 0.12), lineWidth: 2))
                            .frame(width: w * 0.72, height: h * 0.22)
                            .offset(y: -h * 0.17)

                        HStack(spacing: 0) {
                            wallSegment(width: w * 0.42, height: h * 0.16)
                            Spacer().frame(width: w * 0.16)
                            wallSegment(width: w * 0.42, height: h * 0.16)
                        }

                        VStack(spacing: 0) {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 1.0, green: 0.90, blue: 0.46), Color(red: 0.85, green: 0.60, blue: 0.16)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: w * 0.16, height: h * 0.22)
                                    .offset(y: -14)
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color(red: 0.74, green: 0.16, blue: 0.14))
                                    .frame(width: w * 0.15, height: h * 0.08)
                                    .offset(y: 10)
                            }

                            ZStack {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color(red: 0.98, green: 0.92, blue: 0.78))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(Color(red: 0.78, green: 0.16, blue: 0.14), lineWidth: 4)
                                    )
                                Text("天下一武道会")
                                    .font(.system(size: min(w * 0.028, 24), weight: .black, design: .serif))
                                    .foregroundColor(Color(red: 0.22, green: 0.12, blue: 0.07))
                            }
                            .frame(width: w * 0.24, height: h * 0.10)

                            HStack(spacing: 0) {
                                gatePillar(height: h * 0.34)
                                ZStack {
                                    Color(red: 0.94, green: 0.88, blue: 0.76)
                                    Circle()
                                        .stroke(Color(red: 0.75, green: 0.14, blue: 0.14), lineWidth: 3)
                                        .frame(width: w * 0.075, height: w * 0.075)
                                    Text("武")
                                        .font(.system(size: min(w * 0.04, 34), weight: .black, design: .serif))
                                        .foregroundColor(Color(red: 0.75, green: 0.14, blue: 0.14))
                                }
                                .frame(width: w * 0.13, height: h * 0.24)
                                .offset(y: -h * 0.03)
                                gatePillar(height: h * 0.34)
                            }
                        }
                    }
                    .frame(height: h * 0.66)

                    ZStack {
                        LinearGradient(
                            colors: [Color(red: 0.95, green: 0.92, blue: 0.86), Color(red: 0.86, green: 0.80, blue: 0.72)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        Canvas { context, size in
                            let rows = 6
                            for r in 0...rows {
                                let y = size.height * CGFloat(r) / CGFloat(rows)
                                var path = Path()
                                path.move(to: CGPoint(x: 0, y: y))
                                path.addLine(to: CGPoint(x: size.width, y: y))
                                context.stroke(path, with: .color(Color.brown.opacity(0.18)), lineWidth: 1)
                            }
                            let cols = 12
                            for c in 0...cols {
                                let topX = size.width * CGFloat(c) / CGFloat(cols)
                                let botX = size.width * 0.5 + (topX - size.width * 0.5) * 1.45
                                var path = Path()
                                path.move(to: CGPoint(x: topX, y: 0))
                                path.addLine(to: CGPoint(x: botX, y: size.height))
                                context.stroke(path, with: .color(Color.brown.opacity(0.16)), lineWidth: 1)
                            }
                        }
                    }
                    .frame(height: h * 0.34)
                }
            }
        }
        .ignoresSafeArea()
    }

    private func cloudCluster(width: CGFloat) -> some View {
        ZStack {
            Capsule()
                .fill(Color.white.opacity(0.85))
                .frame(width: width, height: width * 0.24)
            Circle()
                .fill(Color.white.opacity(0.9))
                .frame(width: width * 0.34, height: width * 0.34)
                .offset(x: -width * 0.16, y: -width * 0.08)
            Circle()
                .fill(Color.white.opacity(0.92))
                .frame(width: width * 0.40, height: width * 0.40)
                .offset(x: width * 0.12, y: -width * 0.10)
        }
    }

    private func wallSegment(width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .top) {
            Rectangle()
                .fill(Color(red: 0.78, green: 0.41, blue: 0.24))
                .overlay(Rectangle().stroke(Color(red: 0.45, green: 0.21, blue: 0.11), lineWidth: 2))
            Rectangle()
                .fill(Color(red: 0.94, green: 0.80, blue: 0.46))
                .frame(height: 8)
        }
        .frame(width: width, height: height)
    }

    private func gatePillar(height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(
                LinearGradient(
                    colors: [Color(red: 0.98, green: 0.88, blue: 0.68), Color(red: 0.85, green: 0.68, blue: 0.42)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(red: 0.56, green: 0.34, blue: 0.15), lineWidth: 2))
            .frame(width: 22, height: height)
    }
}
