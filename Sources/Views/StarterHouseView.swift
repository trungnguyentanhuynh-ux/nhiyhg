import SwiftUI
import Combine

private struct KiBlastProjectile: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var direction: CGFloat
    var color: Color
}

struct StarterHouseView: View {
    @ObservedObject var store: GameStore

    @State private var playerX: CGFloat = 0.38
    @State private var playerY: CGFloat = 0.72
    @State private var facingRight: Bool = true
    @State private var actionState: ChibiActionState = .idle
    @State private var moveDX: CGFloat = 0
    @State private var moveDY: CGFloat = 0

    @State private var showNPCDialog: Bool = true
    @State private var showInventorySheet: Bool = false
    @State private var showChestSheet: Bool = false
    @State private var showMenuSheet: Bool = false
    @State private var confirmDeleteStep: Int = 0
    @State private var blasts: [KiBlastProjectile] = []
    @State private var lastTick: Date = Date()

    private let timer = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()
    private let regenTimer = Timer.publish(every: 1.2, on: .main, in: .common).autoconnect()

    private let npcX: CGFloat = 0.58
    private let npcY: CGFloat = 0.71
    private let chestX: CGFloat = 0.87
    private let chestY: CGFloat = 0.71

    var body: some View {
        if let char = store.character {
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height

                ZStack {
                    houseInteriorBackdrop(planet: char.planet, width: w, height: h)

                    Button {
                        store.appendLog("[Hệ thống]: Cổng ra \(char.planet.starterVillageName) sẽ mở ở bản v1.1 (kèm Mộc Nhân & Boss)!")
                    } label: {
                        doorPortalView(villageName: char.planet.starterVillageName)
                    }
                    .buttonStyle(.plain)
                    .position(x: w * 0.11, y: h * 0.57)

                    dragonBallTable
                        .position(x: w * 0.72, y: h * 0.72)

                    Button {
                        showChestSheet = true
                    } label: {
                        chestNode
                    }
                    .buttonStyle(.plain)
                    .position(x: w * chestX, y: h * chestY)

                    Button {
                        showNPCDialog = true
                    } label: {
                        npcNode(planet: char.planet, showExclamation: char.questStep < 2)
                    }
                    .buttonStyle(.plain)
                    .position(x: w * npcX, y: h * npcY)

                    ForEach(blasts) { blast in
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.white, blast.color, blast.color.opacity(0.2)],
                                    startPoint: blast.direction > 0 ? .trailing : .leading,
                                    endPoint: blast.direction > 0 ? .leading : .trailing
                                )
                            )
                            .frame(width: 58, height: 14)
                            .shadow(color: blast.color, radius: 8)
                            .position(x: w * blast.x, y: h * blast.y)
                    }

                    VStack(spacing: 2) {
                        Text(char.name)
                            .font(.system(size: 11, weight: .black))
                            .foregroundColor(Color(red: 0.45, green: 0.96, blue: 1.0))
                            .shadow(color: .black, radius: 2)

                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.black.opacity(0.65)).frame(width: 44, height: 5)
                            Capsule()
                                .fill(Color.green)
                                .frame(width: 44 * CGFloat(char.hp) / CGFloat(max(char.maxHP, 1)), height: 5)
                        }

                        ChibiAvatarView(
                            planet: char.planet,
                            hair: char.hair,
                            scale: 0.88,
                            facingRight: facingRight,
                            action: actionState
                        )
                    }
                    .position(x: w * playerX, y: h * playerY)

                    VStack {
                        HStack(alignment: .top) {
                            topLeftHUD(char: char)
                            Spacer()
                            topRightHUD(char: char)
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, 8)

                        Spacer()

                        if showNPCDialog {
                            npcDialogBox(char: char)
                                .padding(.bottom, 6)
                        }

                        HStack(alignment: .bottom) {
                            VStack(alignment: .leading, spacing: 6) {
                                dPadControls
                                if let latestLog = store.systemLogs.last {
                                    Text(latestLog)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(Color(red: 1.0, green: 0.92, blue: 0.56))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.62)))
                                        .lineLimit(1)
                                }
                            }
                            Spacer()
                            actionButtons(char: char)
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 10)
                    }

                    if showInventorySheet {
                        inventoryOverlay(char: char)
                    }
                    if showChestSheet {
                        chestOverlay(char: char)
                    }
                    if showMenuSheet {
                        menuOverlay(char: char)
                    }
                }
            }
            .ignoresSafeArea()
            .onReceive(timer) { now in
                let dt = min(CGFloat(now.timeIntervalSince(lastTick)), 0.05)
                lastTick = now
                updatePhysics(dt: dt)
            }
            .onReceive(regenTimer) { _ in
                store.regenTick()
            }
        }
    }

    private func updatePhysics(dt: CGFloat) {
        if moveDX != 0 || moveDY != 0 {
            let speed: CGFloat = 0.26
            playerX = min(max(playerX + moveDX * speed * dt, 0.14), 0.90)
            playerY = min(max(playerY + moveDY * speed * dt, 0.44), 0.78)
            if moveDX > 0 { facingRight = true }
            if moveDX < 0 { facingRight = false }

            if playerY < 0.68 {
                actionState = .fly
            } else if actionState != .punch && actionState != .blast {
                actionState = .walk
            }
        } else {
            if playerY < 0.68 {
                actionState = .fly
            } else if actionState == .walk || actionState == .fly {
                actionState = .idle
            }
        }

        if !blasts.isEmpty {
            for i in blasts.indices {
                blasts[i].x += blasts[i].direction * 0.95 * dt
            }
            blasts.removeAll { $0.x < -0.1 || $0.x > 1.1 }
        }
    }

    private func houseInteriorBackdrop(planet: PlanetType, width: CGFloat, height: CGFloat) -> some View {
        let wallTop: Color = {
            switch planet {
            case .earth: return Color(red: 0.72, green: 0.62, blue: 0.45)
            case .namek: return Color(red: 0.42, green: 0.62, blue: 0.56)
            case .saiyan: return Color(red: 0.48, green: 0.42, blue: 0.44)
            }
        }()

        let floorColor: Color = {
            switch planet {
            case .earth: return Color(red: 0.64, green: 0.44, blue: 0.25)
            case .namek: return Color(red: 0.36, green: 0.52, blue: 0.42)
            case .saiyan: return Color(red: 0.34, green: 0.30, blue: 0.32)
            }
        }()

        return VStack(spacing: 0) {
            ZStack {
                LinearGradient(
                    colors: [wallTop.opacity(0.95), wallTop.opacity(0.75)],
                    startPoint: .top,
                    endPoint: .bottom
                )

                Canvas { context, size in
                    for i in 1...5 {
                        let x = size.width * CGFloat(i) / 6.0
                        var p = Path()
                        p.move(to: CGPoint(x: size.width * 0.5, y: 0))
                        p.addLine(to: CGPoint(x: x, y: size.height * 0.45))
                        context.stroke(p, with: .color(Color.brown.opacity(0.45)), lineWidth: 5)
                    }
                    let winRect1 = CGRect(x: size.width * 0.26, y: size.height * 0.42, width: 54, height: 42)
                    let winRect2 = CGRect(x: size.width * 0.68, y: size.height * 0.42, width: 54, height: 42)
                    for rect in [winRect1, winRect2] {
                        context.fill(Path(rect), with: .color(Color(red: 0.66, green: 0.88, blue: 0.96)))
                        context.stroke(Path(rect), with: .color(Color(red: 0.38, green: 0.23, blue: 0.12)), lineWidth: 4)
                    }
                }
            }
            .frame(height: height * 0.62)

            ZStack {
                LinearGradient(
                    colors: [floorColor, floorColor.opacity(0.82)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(red: 0.68, green: 0.72, blue: 0.48).opacity(0.65))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.brown.opacity(0.55), lineWidth: 2))
                    .frame(width: width * 0.34, height: height * 0.22)
                    .offset(x: width * 0.12, y: -height * 0.02)
            }
            .frame(height: height * 0.38)
        }
    }

    private func doorPortalView(villageName: String) -> some View {
        VStack(spacing: 4) {
            Text(villageName)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.black.opacity(0.6)))

            RoundedRectangle(cornerRadius: 28)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.42, green: 0.80, blue: 0.98), Color(red: 0.46, green: 0.78, blue: 0.34)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color(red: 0.45, green: 0.26, blue: 0.12), lineWidth: 5))
                .frame(width: 68, height: 112)
        }
    }

    private var dragonBallTable: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5)
                .fill(Color(red: 0.50, green: 0.30, blue: 0.14))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.black.opacity(0.65), lineWidth: 2))
                .frame(width: 68, height: 24)
                .offset(y: 12)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(red: 1.0, green: 0.88, blue: 0.25), Color(red: 0.95, green: 0.48, blue: 0.06)],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: 16
                    )
                )
                .overlay(Circle().stroke(Color(red: 0.65, green: 0.26, blue: 0.04), lineWidth: 1.5))
                .overlay(
                    Text("★★★★")
                        .font(.system(size: 6, weight: .black))
                        .foregroundColor(.red)
                )
                .frame(width: 24, height: 24)
                .offset(y: -4)
        }
    }

    private var chestNode: some View {
        VStack(spacing: 3) {
            Text("Rương đồ")
                .font(.system(size: 10, weight: .black))
                .foregroundColor(.yellow)
                .shadow(color: .black, radius: 2)
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(red: 0.56, green: 0.34, blue: 0.16))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.black, lineWidth: 2))
                    .frame(width: 44, height: 32)
                Rectangle()
                    .fill(Color.yellow)
                    .frame(width: 10, height: 8)
                    .overlay(Rectangle().stroke(Color.black, lineWidth: 1.2))
            }
        }
    }

    private func npcNode(planet: PlanetType, showExclamation: Bool) -> some View {
        VStack(spacing: 2) {
            if showExclamation {
                Text("!")
                    .font(.system(size: 18, weight: .black))
                    .foregroundColor(.yellow)
                    .shadow(color: .black, radius: 2)
            }
            Text(planet.npcName)
                .font(.system(size: 11, weight: .black))
                .foregroundColor(.yellow)
                .shadow(color: .black, radius: 2)

            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(planet == .namek ? Color(red: 0.38, green: 0.28, blue: 0.55) : Color(red: 0.78, green: 0.35, blue: 0.15))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.black, lineWidth: 2))
                    .frame(width: 30, height: 32)
                    .offset(y: 12)
                Circle()
                    .fill(planet == .namek ? Color(red: 0.42, green: 0.72, blue: 0.24) : Color(red: 0.98, green: 0.84, blue: 0.72))
                    .overlay(Circle().stroke(Color.black, lineWidth: 2))
                    .frame(width: 28, height: 28)
                    .offset(y: -12)
                Capsule()
                    .fill(Color.white)
                    .overlay(Capsule().stroke(Color.black.opacity(0.6), lineWidth: 1.2))
                    .frame(width: 18, height: 11)
                    .offset(y: -2)
                Capsule()
                    .fill(Color(red: 0.22, green: 0.20, blue: 0.28))
                    .overlay(Capsule().stroke(Color.yellow, lineWidth: 1.5))
                    .frame(width: 26, height: 10)
                    .offset(y: -24)
            }
            .frame(width: 44, height: 64)
        }
    }

    private func topLeftHUD(char: PlayerCharacter) -> some View {
        HStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(red: 0.22, green: 0.17, blue: 0.12))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.yellow, lineWidth: 2))
                    .frame(width: 46, height: 46)
                ChibiAvatarView(planet: char.planet, hair: char.hair, scale: 0.65, headOnly: true)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(char.name)
                    .font(.system(size: 12, weight: .black))
                    .foregroundColor(.white)
                    .shadow(color: .black, radius: 1)

                hudBar(value: char.hp, maxVal: char.maxHP, color: .green)
                hudBar(value: char.ki, maxVal: char.maxKI, color: .cyan)

                Text("Sức mạnh: \(char.power)  •  Tiềm năng: \(char.potential)")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundColor(Color(red: 1.0, green: 0.94, blue: 0.72))
                    .shadow(color: .black, radius: 1)
            }
        }
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.45)))
    }

    private func hudBar(value: Int, maxVal: Int, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.black.opacity(0.75))
                .frame(width: 118, height: 12)
            GeometryReader { g in
                RoundedRectangle(cornerRadius: 4)
                    .fill(color)
                    .frame(width: g.size.width * CGFloat(value) / CGFloat(max(maxVal, 1)))
            }
            .frame(width: 118, height: 12)
            Text("\(value)/\(maxVal)")
                .font(.system(size: 9, weight: .black))
                .foregroundColor(.white)
        }
    }

    private func topRightHUD(char: PlayerCharacter) -> some View {
        VStack(alignment: .trailing, spacing: 6) {
            VStack(alignment: .trailing, spacing: 1) {
                Text(char.planet.starterHouseName)
                    .font(.system(size: 12, weight: .black))
                    .foregroundColor(.white)
                Text("Khu 0")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.yellow)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(red: 0.25, green: 0.16, blue: 0.09).opacity(0.88))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.yellow.opacity(0.8), lineWidth: 1.5))
            )

            HStack(spacing: 6) {
                hudMiniButton(title: "Hành trang") { showInventorySheet = true }
                hudMiniButton(title: "Rương đồ") { showChestSheet = true }
                hudMiniButton(title: "Menu") {
                    confirmDeleteStep = 0
                    showMenuSheet = true
                }
            }
        }
    }

    private func hudMiniButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .black))
                .foregroundColor(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color(red: 0.36, green: 0.22, blue: 0.12).opacity(0.92))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.yellow.opacity(0.8), lineWidth: 1.4))
                )
        }
        .buttonStyle(.plain)
    }

    private func npcDialogBox(char: PlayerCharacter) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(char.planet.npcName):")
                .font(.system(size: 12, weight: .black))
                .foregroundColor(.yellow)

            Text(StarterDatabase.npcGreeting(for: char.planet, playerName: char.name, questStep: char.questStep))
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                if char.questStep < 2 {
                    dialogButton(title: char.questStep == 0 ? "Nhận nhiệm vụ" : "Báo cáo nhiệm vụ", highlight: true) {
                        store.advanceStarterQuest()
                    }
                }
                dialogButton(title: "Mở Rương đồ", highlight: false) {
                    showNPCDialog = false
                    showChestSheet = true
                }
                dialogButton(title: "Đóng", highlight: false) {
                    showNPCDialog = false
                }
            }
        }
        .padding(10)
        .frame(maxWidth: 440)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.16, green: 0.11, blue: 0.08).opacity(0.92))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.yellow.opacity(0.85), lineWidth: 2))
        )
    }

    private func dialogButton(title: String, highlight: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("[ \(title) ]")
                .font(.system(size: 11, weight: .black))
                .foregroundColor(highlight ? Color(red: 0.26, green: 0.12, blue: 0.04) : .white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(highlight ? Color.yellow : Color.white.opacity(0.15))
                )
        }
        .buttonStyle(.plain)
    }

    private var dPadControls: some View {
        VStack(spacing: 4) {
            holdButton(symbol: "chevron.up", dx: 0, dy: -1)
            HStack(spacing: 28) {
                holdButton(symbol: "chevron.left", dx: -1, dy: 0)
                holdButton(symbol: "chevron.right", dx: 1, dy: 0)
            }
            holdButton(symbol: "chevron.down", dx: 0, dy: 1)
        }
    }

    private func holdButton(symbol: String, dx: CGFloat, dy: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .black))
            .foregroundColor(.white)
            .frame(width: 34, height: 34)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.black.opacity(0.48))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.5), lineWidth: 1.4))
            )
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        moveDX = dx
                        moveDY = dy
                    }
                    .onEnded { _ in
                        moveDX = 0
                        moveDY = 0
                    }
            )
    }

    private func actionButtons(char: PlayerCharacter) -> some View {
        let skills = StarterDatabase.skills(for: char.planet)
        let blastSkill = skills.first
        let beanCount = char.inventory.first(where: { $0.id == 13 })?.quantity ?? 0

        return HStack(alignment: .bottom, spacing: 10) {
            VStack(spacing: 8) {
                roundSkillButton(
                    title: "Đậu (\(beanCount))",
                    color: Color(red: 0.22, green: 0.68, blue: 0.28),
                    size: 46
                ) {
                    store.useSenzuBean()
                }
            }

            VStack(spacing: 8) {
                roundSkillButton(
                    title: blastSkill?.name ?? "Chưởng",
                    color: char.planet.auraColor,
                    size: 50
                ) {
                    triggerBlast(char: char)
                }

                roundSkillButton(
                    title: "Khinh công",
                    color: Color(red: 0.82, green: 0.56, blue: 0.18),
                    size: 46
                ) {
                    withAnimation(.easeOut(duration: 0.25)) {
                        playerY = playerY > 0.58 ? 0.50 : 0.72
                        actionState = playerY < 0.68 ? .fly : .idle
                    }
                }
            }

            roundSkillButton(
                title: "Đấm",
                color: Color(red: 0.90, green: 0.42, blue: 0.12),
                size: 62
            ) {
                triggerPunch(char: char)
            }
        }
    }

    private func roundSkillButton(title: String, color: Color, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: size > 55 ? 13 : 9.5, weight: .black))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding(4)
                .frame(width: size, height: size)
                .background(
                    Circle()
                        .fill(color.opacity(0.88))
                        .overlay(Circle().stroke(Color.yellow.opacity(0.9), lineWidth: 2.2))
                )
                .shadow(color: .black.opacity(0.45), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
    }

    private func triggerPunch(char: PlayerCharacter) {
        actionState = .punch
        store.appendLog("[Chiến đấu]: \(char.name) tung đòn đấm cơ bản (Sức đánh \(char.planet.baseDamage))!")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            if actionState == .punch {
                actionState = playerY < 0.68 ? .fly : .idle
            }
        }
    }

    private func triggerBlast(char: PlayerCharacter) {
        guard store.consumeKI(15) else { return }
        actionState = .blast
        let dir: CGFloat = facingRight ? 1 : -1
        blasts.append(
            KiBlastProjectile(
                x: playerX + dir * 0.06,
                y: playerY - 0.01,
                direction: dir,
                color: char.planet.auraColor
            )
        )
        let skillName = StarterDatabase.skills(for: char.planet).first?.name ?? "Chưởng"
        store.appendLog("[Kỹ năng]: \(char.name) thi triển \(skillName)!")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            if actionState == .blast {
                actionState = playerY < 0.68 ? .fly : .idle
            }
        }
    }

    private func inventoryOverlay(char: PlayerCharacter) -> some View {
        modalShell(title: "HÀNH TRANG (\(char.gold) Vàng • \(char.gems) Ngọc)", onClose: { showInventorySheet = false }) {
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(char.inventory) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(item.name) (ID: \(item.id))")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.yellow)
                                Text("\(item.category) • \(item.statText) • Yêu cầu SM: \(item.requiredPower)")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.85))
                            }
                            Spacer()
                            Text(item.isEquipped ? "Đang mặc" : "x\(item.quantity)")
                                .font(.system(size: 10, weight: .black))
                                .foregroundColor(item.isEquipped ? .green : .cyan)
                        }
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.08)))
                    }
                }
            }
        }
    }

    private func chestOverlay(char: PlayerCharacter) -> some View {
        modalShell(title: "RƯƠNG ĐỒ KHỞI ĐẦU", onClose: { showChestSheet = false }) {
            if char.chestItems.isEmpty {
                Text("Rương đồ đã trống. Bạn đã lấy toàn bộ vật phẩm sơ sinh!")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
                    .padding()
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(Array(char.chestItems.enumerated()), id: \.element.id) { idx, item in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(item.name) (ID: \(item.id))")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.yellow)
                                    Text("\(item.statText) • Yêu cầu SM: \(item.requiredPower)")
                                        .font(.system(size: 10))
                                        .foregroundColor(.white.opacity(0.85))
                                }
                                Spacer()
                                Button("Lấy ra") {
                                    store.claimChestItem(at: idx)
                                }
                                .font(.system(size: 11, weight: .black))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.yellow))
                            }
                            .padding(8)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.08)))
                        }
                    }
                }
            }
        }
    }

    private func menuOverlay(char: PlayerCharacter) -> some View {
        modalShell(title: "MENU HỆ THỐNG (v1.0)", onClose: { showMenuSheet = false }) {
            VStack(spacing: 10) {
                Text("Nhân vật: \(char.name) • Hành tinh: \(char.planet.shortName)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)

                if confirmDeleteStep == 0 {
                    Button {
                        confirmDeleteStep = 1
                    } label: {
                        Text("Tạo lại nhân vật mới")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.8)))
                    }
                } else {
                    HStack(spacing: 8) {
                        Button("Hủy") { confirmDeleteStep = 0 }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.gray.opacity(0.6)))

                        Button("Xác nhận xóa & tạo lại") {
                            showMenuSheet = false
                            store.deleteSavedCharacter()
                        }
                        .font(.system(size: 12, weight: .black))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.red))
                    }
                }
            }
        }
    }

    private func modalShell<Content: View>(title: String, onClose: @escaping () -> Void, @ViewBuilder content: () -> Content) -> some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { onClose() }

            VStack(spacing: 10) {
                HStack {
                    Text(title)
                        .font(.system(size: 13, weight: .black))
                        .foregroundColor(.yellow)
                    Spacer()
                    Button {
                        onClose()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                }

                content()
            }
            .padding(14)
            .frame(maxWidth: 380, maxHeight: 260)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(red: 0.14, green: 0.12, blue: 0.11).opacity(0.96))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.yellow, lineWidth: 2))
            )
        }
    }
}
