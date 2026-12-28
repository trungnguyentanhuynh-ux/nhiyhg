import SwiftUI

struct BattleView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        ZStack {
            GameCanvasView(engine: engine)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topHUD
                    .padding(.horizontal, 12)
                    .padding(.top, 6)

                if let banner = engine.matchBanner, !engine.matchEnded {
                    Text(banner)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(engine.isPlayerTurn ? ArmyTheme.cyan : ArmyTheme.red)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .armyCard(border: (engine.isPlayerTurn ? ArmyTheme.cyan : ArmyTheme.red).opacity(0.6), fill: ArmyTheme.bg.opacity(0.82))
                        .padding(.top, 4)
                }

                Spacer()

                bottomControls
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
            }

            if engine.matchEnded {
                endOverlay
            }
        }
    }

    private var topHUD: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(engine.loadout.displayName)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(ArmyTheme.cyan)
                        .lineLimit(1)
                    if engine.playerShield > 0 {
                        Text("KHIÊN \(engine.playerShield)")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundColor(ArmyTheme.cyan)
                    }
                    Spacer()
                    Text("\(engine.playerHP)/\(engine.playerMaxHP)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(ArmyTheme.textPrimary)
                }
                hpBar(current: engine.playerHP, max: engine.playerMaxHP, color: ArmyTheme.green)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(width: 175)
            .armyCard(border: ArmyTheme.green.opacity(0.45), fill: ArmyTheme.bg.opacity(0.86))

            Spacer()

            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    if engine.wind < -0.05 {
                        Image(systemName: "arrow.left")
                            .foregroundColor(ArmyTheme.amber)
                    }
                    Text(String(format: "GIÓ %.1f", abs(engine.wind)))
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(ArmyTheme.amber)
                    if engine.wind > 0.05 {
                        Image(systemName: "arrow.right")
                            .foregroundColor(ArmyTheme.amber)
                    }
                }

                if engine.mode == .vsBot {
                    Text("\(engine.turnTimer)s")
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                        .foregroundColor(engine.turnTimer <= 6 ? ArmyTheme.red : ArmyTheme.cyan)
                } else {
                    Text("TẬP")
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .foregroundColor(ArmyTheme.green)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .armyCard(border: ArmyTheme.amber.opacity(0.5), fill: ArmyTheme.bg.opacity(0.86))

            Spacer()

            if engine.mode == .vsBot {
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("\(engine.botHP)/\(engine.botMaxHP)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(ArmyTheme.textPrimary)
                        Spacer()
                        Text("BOT \(engine.loadout.botDifficulty.label)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(ArmyTheme.red)
                    }
                    hpBar(current: engine.botHP, max: engine.botMaxHP, color: ArmyTheme.red)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .frame(width: 175)
                .armyCard(border: ArmyTheme.red.opacity(0.45), fill: ArmyTheme.bg.opacity(0.86))
            }

            HStack(spacing: 6) {
                Button {
                    engine.resetManualPan()
                } label: {
                    Image(systemName: "scope")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(ArmyTheme.cyan)
                        .frame(width: 30, height: 30)
                        .armyCard(border: ArmyTheme.border, fill: ArmyTheme.bg.opacity(0.86))
                }
                .buttonStyle(.plain)

                Button {
                    engine.openBattle(mode: engine.mode)
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(ArmyTheme.amber)
                        .frame(width: 30, height: 30)
                        .armyCard(border: ArmyTheme.border, fill: ArmyTheme.bg.opacity(0.86))
                }
                .buttonStyle(.plain)

                Button {
                    engine.screen = .charCreate
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(ArmyTheme.textPrimary)
                        .frame(width: 30, height: 30)
                        .armyCard(border: ArmyTheme.border, fill: ArmyTheme.bg.opacity(0.86))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var bottomControls: some View {
        let primaryGun = engine.loadout.gun
        return HStack(alignment: .bottom, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    holdPadButton(icon: "arrow.up", label: "\(Int(engine.aimAngleDeg))°", color: ArmyTheme.cyan, spritePath: "gui2/dpad_u.png") { held in
                        engine.aimUpHeld = held
                    }
                    holdPadButton(icon: "arrow.down", label: "GÓC", color: ArmyTheme.cyan, spritePath: "gui2/dpad_d.png") { held in
                        engine.aimDownHeld = held
                    }
                    Button {
                        engine.triggerJump()
                    } label: {
                        VStack(spacing: 1) {
                            Image(systemName: "arrow.up.to.line")
                                .font(.system(size: 14, weight: .bold))
                            Text("NHẢY")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(ArmyTheme.green)
                        .frame(width: 52, height: 42)
                        .armyCard(border: ArmyTheme.green.opacity(0.6), fill: ArmyTheme.bg.opacity(0.82))
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 6) {
                    holdPadButton(icon: "chevron.left", label: "TRÁI", color: ArmyTheme.textPrimary, width: 64, spritePath: "gui2/dpad_l.png") { held in
                        engine.moveLeftHeld = held
                    }
                    holdPadButton(icon: "chevron.right", label: "PHẢI", color: ArmyTheme.textPrimary, width: 64, spritePath: "gui2/dpad_r.png") { held in
                        engine.moveRightHeld = held
                    }
                }
            }

            Spacer()

            VStack(spacing: 5) {
                powerBar
                    .frame(width: 240, height: 14)

                HStack(spacing: 4) {
                    ForEach(WeaponKind.allCases) { w in
                        let active = engine.activeWeapon == w
                        let hex = w.accentHex(primaryGun: primaryGun)
                        Button {
                            engine.selectWeapon(w)
                        } label: {
                            Text(w.shortCode(primaryGun: primaryGun))
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundColor(active ? ArmyTheme.bg : Color(hex: hex))
                                .frame(width: 44, height: 24)
                                .background(RoundedRectangle(cornerRadius: 5).fill(active ? Color(hex: hex) : ArmyTheme.bg.opacity(0.85)))
                                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color(hex: hex).opacity(active ? 1 : 0.45), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 4) {
                    ForEach(BattleItem.allCases) { it in
                        let cnt = engine.activeItems[it] ?? 0
                        let armed = (it == .doubleShot && engine.pendingDoubleShot) || (it == .teleport && engine.pendingTeleport)
                        Button {
                            engine.useItem(it)
                        } label: {
                            HStack(spacing: 3) {
                                Text(it.label)
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                Text("\(cnt)")
                                    .font(.system(size: 9, weight: .black, design: .monospaced))
                                    .foregroundColor(armed ? ArmyTheme.bg : ArmyTheme.textMuted)
                            }
                            .foregroundColor(armed ? ArmyTheme.bg : Color(hex: it.accentHex))
                            .frame(width: 56, height: 22)
                            .background(RoundedRectangle(cornerRadius: 4).fill(armed ? Color(hex: it.accentHex) : ArmyTheme.bg.opacity(0.85)))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(hex: it.accentHex).opacity(cnt > 0 ? 0.55 : 0.2), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .opacity(cnt > 0 || armed ? 1.0 : 0.4)
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .armyCard(border: ArmyTheme.border, fill: ArmyTheme.bg.opacity(0.75))

            Spacer()

            VStack(spacing: 4) {
                Text("THỂ LỰC \(Int(engine.stamina))%")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundColor(ArmyTheme.textMuted)

                fireHoldButton
            }
        }
    }

    private var powerBar: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let fillVal = engine.isCharging ? engine.currentCharge : 0.0
            let lastPos = max(0.0, min(1.0, engine.playerLastPower))

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(ArmyTheme.card)
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(ArmyTheme.border, lineWidth: 1))

                RoundedRectangle(cornerRadius: 4)
                    .fill(engine.isCharging ? ArmyTheme.red : ArmyTheme.cyan.opacity(0.4))
                    .frame(width: max(0, w * CGFloat(fillVal)))

                Rectangle()
                    .fill(ArmyTheme.amber)
                    .frame(width: 2.5, height: h + 2)
                    .offset(x: max(0, w * CGFloat(lastPos) - 1.25))

                HStack {
                    Text(engine.isCharging ? "LỰC \(Int(engine.currentCharge * 100))%" : "LỰC TRƯỚC \(Int(lastPos * 100))%")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ArmyTheme.textPrimary)
                        .padding(.leading, 6)
                    Spacer()
                }
            }
        }
    }

    private var fireHoldButton: some View {
        let label = engine.canSplitChicky ? "CHIA!" : (engine.pendingTeleport ? "BAY!" : "BẮN")
        let bgColor: Color = engine.canSplitChicky ? ArmyTheme.amber : (engine.pendingTeleport ? ArmyTheme.cyan : ArmyTheme.red)
        let enabled = engine.canSplitChicky || (engine.isPlayerTurn && !engine.isResolvingShot && !engine.matchEnded)

        let fireImg = engine.loader.uiImage(relPath: engine.isCharging ? "gui2/fire_do.png" : "gui2/fire.png")
            ?? engine.loader.uiImage(relPath: "gui2/fire.png")

        return ZStack {
            if let fImg = fireImg, !engine.canSplitChicky, !engine.pendingTeleport {
                Image(uiImage: fImg)
                    .resizable()
                    .interpolation(.none)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 78, height: 78)
                    .opacity(enabled ? 1.0 : 0.45)
                if engine.isCharging {
                    Text("\(Int(engine.currentCharge * 100))%")
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.black.opacity(0.7))
                        .cornerRadius(4)
                }
            } else {
                Circle()
                    .fill(enabled ? bgColor.opacity(engine.isCharging ? 1.0 : 0.88) : ArmyTheme.card)
                    .frame(width: 78, height: 78)
                    .overlay(Circle().stroke(enabled ? Color.white.opacity(0.7) : ArmyTheme.border, lineWidth: 2))
                VStack(spacing: 2) {
                    Text(label)
                        .font(.system(size: 16, weight: .black, design: .monospaced))
                        .foregroundColor(enabled ? ArmyTheme.bg : ArmyTheme.textMuted)
                    Text(engine.isCharging ? "\(Int(engine.currentCharge * 100))%" : "GIỮ")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(enabled ? ArmyTheme.bg.opacity(0.85) : ArmyTheme.textMuted)
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !engine.isCharging {
                        engine.beginFireOrSplit()
                    }
                }
                .onEnded { _ in
                    engine.releaseFire()
                }
        )
    }

    private func holdPadButton(
        icon: String,
        label: String,
        color: Color,
        width: CGFloat = 52,
        spritePath: String? = nil,
        onHold: @escaping (Bool) -> Void
    ) -> some View {
        ZStack {
            if let sp = spritePath, let uiImg = engine.loader.uiImage(relPath: sp) {
                Image(uiImage: uiImg)
                    .resizable()
                    .interpolation(.none)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 44, height: 44)
                    .overlay(alignment: .bottom) {
                        Text(label)
                            .font(.system(size: 8.5, weight: .black, design: .monospaced))
                            .foregroundColor(ArmyTheme.textPrimary)
                            .padding(.horizontal, 3)
                            .background(Color.black.opacity(0.65))
                            .cornerRadius(3)
                    }
            } else {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(ArmyTheme.bg.opacity(0.82))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(color.opacity(0.45), lineWidth: 1)
                    )
                VStack(spacing: 1) {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .bold))
                    Text(label)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                }
                .foregroundColor(color)
            }
        }
        .frame(width: width, height: 44)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in onHold(true) }
                .onEnded { _ in onHold(false) }
        )
    }

    private func hpBar(current: Int, max maxVal: Int, color: Color) -> some View {
        GeometryReader { geo in
            let ratio = Swift.max(0.0, Swift.min(1.0, CGFloat(current) / Swift.max(1, CGFloat(maxVal))))
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3).fill(ArmyTheme.cardElevated)
                RoundedRectangle(cornerRadius: 3).fill(color).frame(width: geo.size.width * ratio)
            }
        }
        .frame(height: 6)
    }

    private var endOverlay: some View {
        ZStack {
            Color.black.opacity(0.68).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(engine.playerWon ? "CHIẾN THẮNG!" : "THẤT BẠI")
                    .font(.system(size: 28, weight: .black, design: .monospaced))
                    .foregroundColor(engine.playerWon ? ArmyTheme.green : ArmyTheme.red)

                Text("Bản đồ: \(engine.currentMapName) · Thắng \(engine.loadout.wins)/\(engine.loadout.matches)")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(ArmyTheme.textMuted)

                HStack(spacing: 12) {
                    Button {
                        engine.openBattle(mode: engine.mode)
                    } label: {
                        Text("CHƠI LẠI")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(ArmyTheme.bg)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 8).fill(ArmyTheme.cyan))
                    }
                    .buttonStyle(.plain)

                    Button {
                        engine.screen = .charCreate
                    } label: {
                        Text("CHỌN NHÂN VẬT")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(ArmyTheme.textPrimary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .armyCard(border: ArmyTheme.border, fill: ArmyTheme.cardElevated)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(24)
            .armyCard(border: engine.playerWon ? ArmyTheme.green : ArmyTheme.red, fill: ArmyTheme.card)
        }
    }
}
