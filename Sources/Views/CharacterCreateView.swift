import SwiftUI

struct CharacterCreateView: View {
    @ObservedObject var store: GameStore

    @State private var selectedPlanet: PlanetType = .earth
    @State private var selectedHair: HairStyleID = .gohan
    @State private var characterName: String = "gohan123"
    @State private var validationMessage: String? = nil
    @State private var bobPhase: Bool = false

    private let panelDark = Color(red: 0.11, green: 0.13, blue: 0.16).opacity(0.86)
    private let goldBorder = Color(red: 0.89, green: 0.69, blue: 0.27)

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ArenaBackdropView()

                HStack(spacing: 12) {
                    leftSelectionPanel(maxHeight: geo.size.height - 20)
                        .frame(width: min(max(geo.size.width * 0.28, 224), 270))

                    centerStage
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    rightStatsPanel(maxHeight: geo.size.height - 46)
                        .frame(width: min(max(geo.size.width * 0.29, 232), 285))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                bobPhase = true
            }
        }
    }

    private func leftSelectionPanel(maxHeight: CGFloat) -> some View {
        VStack(spacing: 8) {
            Text("CHỌN NHÂN VẬT")
                .font(.system(size: 14, weight: .black))
                .foregroundColor(Color(red: 0.36, green: 0.16, blue: 0.05))
                .padding(.horizontal, 18)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.93, blue: 0.72), Color(red: 0.95, green: 0.78, blue: 0.42)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(Capsule().stroke(goldBorder, lineWidth: 2))
                )

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 10) {
                    ForEach(PlanetType.allCases) { planet in
                        planetRow(for: planet)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }
        }
        .padding(.vertical, 10)
        .frame(maxHeight: maxHeight)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(panelDark)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(goldBorder, lineWidth: 2))
        )
    }

    private func planetRow(for planet: PlanetType) -> some View {
        let isSelectedPlanet = selectedPlanet == planet
        let styles = HairStyleID.styles(for: planet)

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Circle()
                    .fill(planet.badgeColor)
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(Color.white.opacity(0.7), lineWidth: 1))
                Text(planet.displayName)
                    .font(.system(size: 11, weight: .black))
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(planet.badgeColor.opacity(isSelectedPlanet ? 0.55 : 0.24))
                    .overlay(Capsule().stroke(isSelectedPlanet ? Color.yellow : Color.clear, lineWidth: 1.2))
            )

            HStack(spacing: 8) {
                ForEach(styles) { hair in
                    let isSelected = (selectedHair == hair)
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                            selectCharacter(planet: planet, hair: hair)
                        }
                    } label: {
                        VStack(spacing: 3) {
                            ZStack {
                                Circle()
                                    .fill(Color(red: 0.19, green: 0.16, blue: 0.14))
                                    .frame(width: 52, height: 52)
                                ChibiAvatarView(
                                    planet: planet,
                                    hair: hair,
                                    scale: 0.72,
                                    headOnly: true
                                )
                                .clipShape(Circle())
                                Circle()
                                    .stroke(isSelected ? Color.yellow : goldBorder.opacity(0.65), lineWidth: isSelected ? 2.8 : 1.4)
                                    .frame(width: 52, height: 52)
                            }
                            .shadow(color: isSelected ? Color.yellow.opacity(0.6) : .clear, radius: 5)

                            Text(hair.displayName)
                                .font(.system(size: 10, weight: isSelected ? .bold : .medium))
                                .foregroundColor(isSelected ? .yellow : .white.opacity(0.88))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var centerStage: some View {
        VStack(spacing: 8) {
            Spacer()

            HStack(spacing: 24) {
                arrowButton(direction: -1)

                VStack(spacing: 4) {
                    ChibiAvatarView(
                        planet: selectedPlanet,
                        hair: selectedHair,
                        scale: 1.05,
                        facingRight: true,
                        action: .idle,
                        bobOffset: bobPhase ? -2.5 : 0
                    )

                    Text(selectedPlanet.starterOutfitDescription)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.black.opacity(0.55)))
                }

                arrowButton(direction: 1)
            }

            VStack(spacing: 4) {
                HStack(spacing: 6) {
                    TextField("Nhập tên nhân vật...", text: $characterName)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)
                        .onChange(of: characterName) { _ in
                            validationMessage = nil
                        }
                }
                .padding(.horizontal, 12)
                .frame(width: 210, height: 34)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.black.opacity(0.68))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(goldBorder, lineWidth: 1.6))
                )

                if let msg = validationMessage {
                    Text(msg)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Color(red: 1.0, green: 0.4, blue: 0.4))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.black.opacity(0.72)))
                }
            }

            Button {
                submitCharacterCreation()
            } label: {
                Text("TẠO NHÂN VẬT")
                    .font(.system(size: 14, weight: .black))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.45), radius: 1, y: 1)
                    .frame(width: 176, height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 1.0, green: 0.78, blue: 0.22), Color(red: 0.90, green: 0.45, blue: 0.08)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(red: 1.0, green: 0.92, blue: 0.62), lineWidth: 2))
                    )
                    .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 4)
        }
    }

    private func arrowButton(direction: Int) -> some View {
        Button {
            cycleHair(by: direction)
        } label: {
            Image(systemName: direction < 0 ? "chevron.left" : "chevron.right")
                .font(.system(size: 15, weight: .black))
                .foregroundColor(Color(red: 0.36, green: 0.16, blue: 0.05))
                .frame(width: 30, height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.84, blue: 0.35), Color(red: 0.92, green: 0.56, blue: 0.12)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 0.45, green: 0.22, blue: 0.06), lineWidth: 1.8))
                )
        }
        .buttonStyle(.plain)
    }

    private func rightStatsPanel(maxHeight: CGFloat) -> some View {
        let stats = selectedPlanet.statRatings
        let skills = StarterDatabase.skills(for: selectedPlanet)

        return VStack(spacing: 10) {
            Text("THÔNG SỐ CƠ BẢN")
                .font(.system(size: 13, weight: .black))
                .foregroundColor(Color(red: 1.0, green: 0.90, blue: 0.55))

            VStack(spacing: 7) {
                statRow(label: "Tấn công", filled: stats.attack)
                statRow(label: "Sinh lực", filled: stats.hp)
                statRow(label: "KI", filled: stats.ki)
                statRow(label: "Nhanh nhẹn", filled: stats.speed)
                statRow(label: "Chí mạng", filled: stats.crit)
            }

            Divider()
                .background(goldBorder.opacity(0.45))

            Text("KỸ NĂNG CƠ BẢN")
                .font(.system(size: 12, weight: .black))
                .foregroundColor(Color(red: 1.0, green: 0.90, blue: 0.55))

            HStack(spacing: 8) {
                ForEach(skills) { skill in
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: skill.colorHex).opacity(0.28))
                                .frame(width: 44, height: 44)
                            Image(systemName: skill.symbol)
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(Color(hex: skill.colorHex))
                            Circle()
                                .stroke(goldBorder, lineWidth: 1.8)
                                .frame(width: 44, height: 44)
                        }
                        Text(skill.name)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white.opacity(0.9))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxHeight: maxHeight)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(panelDark)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(goldBorder, lineWidth: 2))
        )
    }

    private func statRow(label: String, filled: Int) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 68, alignment: .leading)

            HStack(spacing: 3) {
                ForEach(0..<8, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 2.5)
                        .fill(
                            index < filled
                                ? LinearGradient(
                                    colors: [Color(red: 1.0, green: 0.86, blue: 0.28), Color(red: 0.94, green: 0.62, blue: 0.12)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                                : LinearGradient(
                                    colors: [Color.white.opacity(0.10), Color.white.opacity(0.06)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                        )
                        .overlay(RoundedRectangle(cornerRadius: 2.5).stroke(goldBorder.opacity(0.45), lineWidth: 0.8))
                        .frame(height: 11)
                }
            }
        }
    }

    private func selectCharacter(planet: PlanetType, hair: HairStyleID) {
        let oldPlaceholder = selectedPlanet.defaultPlaceholderName
        selectedPlanet = planet
        selectedHair = hair
        if characterName.isEmpty || characterName == oldPlaceholder {
            characterName = planet.defaultPlaceholderName
        }
    }

    private func cycleHair(by delta: Int) {
        let list = HairStyleID.styles(for: selectedPlanet)
        guard let idx = list.firstIndex(of: selectedHair) else { return }
        let nextIdx = (idx + delta + list.count) % list.count
        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
            selectedHair = list[nextIdx]
        }
    }

    private func submitCharacterCreation() {
        let trimmed = characterName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let allowed = CharacterSet.alphanumerics
        guard trimmed.count >= 5 && trimmed.count <= 15 else {
            validationMessage = "Tên từ 5 đến 15 ký tự (chữ thường & số)"
            return
        }
        guard trimmed.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            validationMessage = "Tên không chứa dấu hoặc ký tự đặc biệt"
            return
        }
        store.createCharacter(name: trimmed, planet: selectedPlanet, hair: selectedHair)
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
