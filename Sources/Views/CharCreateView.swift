import SwiftUI
import UIKit
import CoreGraphics

// MARK: - Real Original 9-Slice Popup Box ($Sij::$wzo using ui/popup00..07.png + #009DE0)
private final class OriginalPopupBoxUIView: UIView {
    var logicalUnit: CGFloat = 1.65

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func blit(_ ctx: CGContext, img: CGImage, rect: CGRect) {
        ctx.saveGState()
        ctx.translateBy(x: rect.minX, y: rect.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: rect.width, height: rect.height))
        ctx.restoreGState()
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.interpolationQuality = .none
        let loader = ArmyAssetLoader.shared
        let tile = 22.0 * logicalUnit
        let w = bounds.width
        let h = bounds.height

        guard let p0 = loader.assetImage(relPath: "ui/popup00.png"),
              let p1 = loader.assetImage(relPath: "ui/popup01.png"),
              let p2 = loader.assetImage(relPath: "ui/popup02.png"),
              let p3 = loader.assetImage(relPath: "ui/popup03.png"),
              let p4 = loader.assetImage(relPath: "ui/popup04.png"),
              let p5 = loader.assetImage(relPath: "ui/popup05.png"),
              let p6 = loader.assetImage(relPath: "ui/popup06.png"),
              let p7 = loader.assetImage(relPath: "ui/popup07.png") else {
            ctx.setFillColor(UIColor.fromHex(0x009DE0).cgColor)
            ctx.fill(bounds)
            return
        }

        // Exact center fill color from $Sij::$wzo (IL_014C: 40416 = 0x009DE0)
        ctx.setFillColor(UIColor.fromHex(0x009DE0).cgColor)
        ctx.fill(CGRect(x: tile - 1, y: tile - 1, width: max(0, w - tile * 2 + 2), height: max(0, h - tile * 2 + 2)))

        // Top & bottom tiled horizontal edges
        var x = tile
        while x < w - tile {
            let segW = min(tile, w - tile - x)
            blit(ctx, img: p1, rect: CGRect(x: x, y: 0, width: segW + 0.5, height: tile))
            blit(ctx, img: p6, rect: CGRect(x: x, y: h - tile, width: segW + 0.5, height: tile))
            x += tile
        }

        // Left & right tiled vertical edges
        var y = tile
        while y < h - tile {
            let segH = min(tile, h - tile - y)
            blit(ctx, img: p3, rect: CGRect(x: 0, y: y, width: tile, height: segH + 0.5))
            blit(ctx, img: p4, rect: CGRect(x: w - tile, y: y, width: tile, height: segH + 0.5))
            y += tile
        }

        // 4 corners (exact $Sij::$wzo mapping: 00=TL, 02=TR, 07=BL, 05=BR!)
        blit(ctx, img: p0, rect: CGRect(x: 0, y: 0, width: tile, height: tile))
        blit(ctx, img: p2, rect: CGRect(x: w - tile, y: 0, width: tile, height: tile))
        blit(ctx, img: p7, rect: CGRect(x: 0, y: h - tile, width: tile, height: tile))
        blit(ctx, img: p5, rect: CGRect(x: w - tile, y: h - tile, width: tile, height: tile))
    }
}

private struct OriginalPopupBoxView: UIViewRepresentable {
    var logicalUnit: CGFloat
    func makeUIView(context: Context) -> OriginalPopupBoxUIView {
        let v = OriginalPopupBoxUIView()
        v.logicalUnit = logicalUnit
        return v
    }
    func updateUIView(_ uiView: OriginalPopupBoxUIView, context: Context) {
        uiView.logicalUnit = logicalUnit
        uiView.setNeedsDisplay()
    }
}

// MARK: - Real Original 3-Slice Gold Button ($YUE::$dnl using ui/btn0* & ui/btn1*)
private final class OriginalGoldButtonBgUIView: UIView {
    var isBtnPressed: Bool = false
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func blit(_ ctx: CGContext, img: CGImage, rect: CGRect) {
        ctx.saveGState()
        ctx.translateBy(x: rect.minX, y: rect.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: rect.width, height: rect.height))
        ctx.restoreGState()
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.interpolationQuality = .none
        let loader = ArmyAssetLoader.shared
        let prefix = isBtnPressed ? "ui/btn1" : "ui/btn0"
        let w = bounds.width
        let h = bounds.height
        let capW = h * (40.0 / 96.0) // exact 10:24 aspect ratio from original 40x96 PNG!

        guard let left = loader.assetImage(relPath: "\(prefix)left.png"),
              let mid = loader.assetImage(relPath: "\(prefix)mid.png"),
              let right = loader.assetImage(relPath: "\(prefix)right.png") else {
            ctx.setFillColor(UIColor.fromHex(isBtnPressed ? 0xD89B3C : 0xF2AE33).cgColor)
            ctx.fill(bounds)
            return
        }

        // Stretch/tile mid seamlessly between left & right caps
        let midW = max(1, w - capW * 2.0 + 1.5)
        blit(ctx, img: mid, rect: CGRect(x: capW - 0.75, y: 0, width: midW, height: h))
        blit(ctx, img: left, rect: CGRect(x: 0, y: 0, width: capW, height: h))
        blit(ctx, img: right, rect: CGRect(x: w - capW, y: 0, width: capW, height: h))
    }
}

private struct OriginalGoldButtonBgView: UIViewRepresentable {
    var pressed: Bool
    func makeUIView(context: Context) -> OriginalGoldButtonBgUIView {
        let v = OriginalGoldButtonBgUIView()
        v.isBtnPressed = pressed
        return v
    }
    func updateUIView(_ uiView: OriginalGoldButtonBgUIView, context: Context) {
        if uiView.isBtnPressed != pressed {
            uiView.isBtnPressed = pressed
            uiView.setNeedsDisplay()
        }
    }
}

private struct OriginalGoldButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(OriginalGoldButtonBgView(pressed: configuration.isPressed))
            .offset(y: configuration.isPressed ? 1.0 : 0.0)
    }
}

// MARK: - Real Original 3-Slice Khaki TextField ($fhd::$eau using ui/tf0.png & ui/tf1.png)
private final class OriginalTextFieldBgUIView: UIView {
    var isFieldFocused: Bool = false
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func blitCrop(_ ctx: CGContext, img: CGImage, src: CGRect, dst: CGRect) {
        guard let cropped = img.cropping(to: src.integral) else { return }
        ctx.saveGState()
        ctx.translateBy(x: dst.minX, y: dst.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(cropped, in: CGRect(x: 0, y: 0, width: dst.width, height: dst.height))
        ctx.restoreGState()
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.interpolationQuality = .none
        let loader = ArmyAssetLoader.shared
        // tf1.png = warm golden-khaki active box (matches video!), tf0.png = deep blue unfocused box
        let rel = isFieldFocused ? "ui/tf1.png" : "ui/tf1.png"
        guard let img = loader.assetImage(relPath: rel) ?? loader.assetImage(relPath: "ui/tf0.png") else {
            ctx.setFillColor(UIColor.fromHex(0xC8A555).cgColor)
            ctx.fill(bounds)
            return
        }
        let iw = CGFloat(img.width)
        let ih = CGFloat(img.height)
        // Original tf0/tf1 is 465x100 (= 4 slices of 116x100: [0]=left, [1]=mid, [3]=right)
        let sliceW = floor(iw / 4.0)
        let dstH = bounds.height
        let capW = dstH * (sliceW / max(1, ih)) * 0.72
        let midW = max(1, bounds.width - capW * 2.0 + 2.0)

        blitCrop(ctx, img: img, src: CGRect(x: sliceW, y: 0, width: sliceW, height: ih), dst: CGRect(x: capW - 1, y: 0, width: midW, height: dstH))
        blitCrop(ctx, img: img, src: CGRect(x: 0, y: 0, width: sliceW, height: ih), dst: CGRect(x: 0, y: 0, width: capW, height: dstH))
        blitCrop(ctx, img: img, src: CGRect(x: sliceW * 3, y: 0, width: iw - sliceW * 3, height: ih), dst: CGRect(x: bounds.width - capW, y: 0, width: capW, height: dstH))
    }
}

private struct OriginalTextFieldBgView: UIViewRepresentable {
    var isFieldFocused: Bool
    func makeUIView(context: Context) -> OriginalTextFieldBgUIView {
        let v = OriginalTextFieldBgUIView()
        v.isFieldFocused = isFieldFocused
        return v
    }
    func updateUIView(_ uiView: OriginalTextFieldBgUIView, context: Context) {
        if uiView.isFieldFocused != isFieldFocused {
            uiView.isFieldFocused = isFieldFocused
            uiView.setNeedsDisplay()
        }
    }
}

// MARK: - Main Character Creation Screen (Exact 1-to-1 Replica of $kfj in Mobi Army 3)
struct CharCreateView: View {
    @ObservedObject var engine: GameEngine
    @State private var demoTrigger: Int = 0
    @State private var selectedMode: GameMode = .vsBot
    @FocusState private var nameFieldFocused: Bool

    private var previewFighter: Fighter {
        let hair = engine.loadout.hair
        let outfit = engine.loadout.outfit
        let gun = engine.loadout.gun
        return Fighter(
            isPlayer: true,
            name: engine.loadout.displayName,
            x: 0,
            y: 0,
            facing: 1,
            aimAngleDeg: 22,
            grounded: true,
            isMoving: false,
            isAimingPose: false,
            hp: 1000 + outfit.bonusHP,
            maxHP: 1000 + outfit.bonusHP,
            atkBonus: outfit.bonusATK,
            defense: 12 + outfit.bonusDEF,
            luckBonus: outfit.bonusLuck,
            primaryGun: gun,
            weapon: .primary,
            headPartId: hair.headPartId,
            bodyPartId: outfit.bodyPartId,
            legPartId: outfit.legPartId,
            backPartId: outfit.backPartId,
            gunPartId: gun.gunPartId,
            items: [:]
        )
    }

    var body: some View {
        GeometryReader { geo in
            // Exact logical-to-point scale matching iPhone landscape video (~235 logical height)
            let u = max(1.15, min(geo.size.height / 236.0, geo.size.width / 460.0))

            ZStack {
                // 100% REAL animated Cyberpunk night city (b313->b312->air31->b311+holos->car31f->b310+lamps->car31n)
                CyberpunkBackdropView()
                    .ignoresSafeArea()

                // Top bar: Real back.png at top-left + subtle 60 FPS center + discreet map/mode pills at top-right
                VStack {
                    HStack(alignment: .top) {
                        Button {
                            nameFieldFocused = false
                            engine.screen = .mapSelect
                        } label: {
                            if let backImg = engine.loader.uiImage(relPath: "ui/back.png") {
                                Image(uiImage: backImg)
                                    .resizable()
                                    .interpolation(.none)
                                    .aspectRatio(contentMode: .fit)
                                    .frame(height: 22 * u)
                            } else {
                                Image(systemName: "arrow.left")
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundColor(.black)
                                    .frame(width: 34 * u, height: 22 * u)
                                    .background(Color(hex: 0xF2AE33))
                                    .cornerRadius(4)
                            }
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        VStack(spacing: 1) {
                            Text("60 FPS")
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .foregroundColor(Color.white.opacity(0.62))
                            Text("ARMY REBORN")
                                .font(.system(size: 8, weight: .medium, design: .monospaced))
                                .foregroundColor(Color.white.opacity(0.42))
                        }

                        Spacer()

                        HStack(spacing: 6) {
                            Button {
                                selectedMode = (selectedMode == .vsBot) ? .training : .vsBot
                            } label: {
                                Text(selectedMode == .vsBot ? "BOT" : "TẬP")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundColor(selectedMode == .vsBot ? ArmyTheme.cyan : ArmyTheme.green)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 4)
                                    .armyCard(border: (selectedMode == .vsBot ? ArmyTheme.cyan : ArmyTheme.green).opacity(0.5), fill: ArmyTheme.bg.opacity(0.62))
                            }
                            .buttonStyle(.plain)

                            Button {
                                nameFieldFocused = false
                                engine.screen = .mapSelect
                            } label: {
                                Text(engine.currentMapName)
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundColor(ArmyTheme.amber)
                                    .lineLimit(1)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 4)
                                    .armyCard(border: ArmyTheme.amber.opacity(0.5), fill: ArmyTheme.bg.opacity(0.62))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 8)

                    Spacer()
                }

                // CENTER: Exact 176 x 204 logical original dialog using real popup00..07, tf1, btn0/1, item/0..5!
                originalDialog(u: u)
            }
        }
        .ignoresSafeArea(.keyboard)
    }

    private func originalDialog(u: CGFloat) -> some View {
        let outfit = engine.loadout.outfit
        let gun = engine.loadout.gun
        let stats = outfit.statSlots(gun: gun)
        let dialogW = 176.0 * u
        let dialogH = 204.0 * u

        return ZStack(alignment: .topLeading) {
            OriginalPopupBoxView(logicalUnit: u)
                .frame(width: dialogW, height: dialogH)

            // 1. Khaki TextField at exact ($kfj::.ctor) pos (16, 10), size (144 x 25)
            ZStack(alignment: .leading) {
                OriginalTextFieldBgView(isFieldFocused: nameFieldFocused)
                if engine.loadout.callsign.isEmpty {
                    Text("Tên nhân vật")
                        .font(.system(size: 9.0 * u, weight: .bold))
                        .foregroundColor(Color(hex: 0x2B2412).opacity(0.85))
                        .padding(.horizontal, 8 * u)
                }
                TextField("", text: $engine.loadout.callsign)
                    .font(.system(size: 9.0 * u, weight: .bold))
                    .foregroundColor(Color(hex: 0x161209))
                    .tint(Color(hex: 0x7A1125))
                    .focused($nameFieldFocused)
                    .padding(.horizontal, 8 * u)
                    .submitLabel(.done)
                    .onChange(of: engine.loadout.callsign) { _ in
                        engine.saveLoadout()
                    }
            }
            .frame(width: 144.0 * u, height: 24.0 * u)
            .offset(x: 16.0 * u, y: 10.0 * u)

            // 2. "Số đạn: N" centered at x = 45, y = 46 (exact $kfj::$RIl)
            Text("Số đạn: \(gun.bulletCount)")
                .font(.system(size: 8.5 * u, weight: .heavy))
                .foregroundColor(Color(hex: 0x101720))
                .frame(width: 72.0 * u, alignment: .center)
                .offset(x: 9.0 * u, y: 45.0 * u)

            // 3. Live Original Character on real gui2/bong.png shadow (feet at x = 44, y = 109)
            CharacterPreviewView(
                fighter: previewFighter,
                loader: engine.loader,
                scaleFactor: u * 1.15,
                demoActionTrigger: demoTrigger
            )
            .frame(width: 76.0 * u, height: 64.0 * u)
            .contentShape(Rectangle())
            .onTapGesture {
                nameFieldFocused = false
                demoTrigger += 1
            }
            .offset(x: 8.0 * u, y: 54.0 * u)

            // 4. 3 Stacked Gold Option Buttons at exact x = 84, y = 40 / 68 / 96, size 76 x 24 ($kfj::$RIl)
            goldSpriteButton(title: engine.loadout.hair.name, u: u) {
                nameFieldFocused = false
                engine.cycleHair()
            }
            .offset(x: 84.0 * u, y: 40.0 * u)

            goldSpriteButton(title: outfit.name, u: u) {
                nameFieldFocused = false
                engine.cycleOutfit()
            }
            .offset(x: 84.0 * u, y: 68.0 * u)

            goldSpriteButton(title: gun.name, u: u) {
                nameFieldFocused = false
                engine.cycleGun()
                demoTrigger += 1
            }
            .offset(x: 84.0 * u, y: 96.0 * u)

            // 5. 6 Real Stat Icons (ui/stat0..5.png) at exact $kfj::$RIl grid: x = 15, 68, 121; y = 124, 148
            ForEach(0..<6, id: \.self) { idx in
                let col = idx % 3
                let row = idx / 3
                let sx = (15.0 + CGFloat(col) * 53.0) * u
                let sy = (124.0 + CGFloat(row) * 24.0) * u
                statIconItem(index: idx, value: stats[idx], u: u)
                    .offset(x: sx, y: sy)
            }

            // 6. Bottom Gold "Bắt đầu" Button (76 x 24) centered at bottom of dialog
            goldSpriteButton(title: "Bắt đầu", u: u) {
                nameFieldFocused = false
                engine.saveLoadout()
                engine.openBattle(mode: selectedMode)
            }
            .offset(x: 50.0 * u, y: 173.0 * u)
        }
        .frame(width: dialogW, height: dialogH)
        .shadow(color: Color.black.opacity(0.45), radius: 10, x: 0, y: 5)
    }

    private func goldSpriteButton(title: String, u: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 8.8 * u, weight: .heavy))
                .foregroundColor(Color(hex: 0x171208))
                .lineLimit(1)
                .frame(width: 76.0 * u, height: 24.0 * u)
        }
        .buttonStyle(OriginalGoldButtonStyle())
    }

    private func statIconItem(index: Int, value: Int, u: CGFloat) -> some View {
        HStack(spacing: 3.0 * u) {
            if let iconImg = engine.loader.uiImage(relPath: "ui/stat\(index).png") {
                Image(uiImage: iconImg)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: 20.0 * u, height: 20.0 * u)
            } else {
                Circle()
                    .fill(ArmyTheme.amber)
                    .frame(width: 18.0 * u, height: 18.0 * u)
            }
            Text("\(value)")
                .font(.system(size: 8.6 * u, weight: .heavy))
                .foregroundColor(Color(hex: 0x101720))
                .lineLimit(1)
        }
        .frame(width: 52.0 * u, height: 20.0 * u, alignment: .leading)
    }
}
