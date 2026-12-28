import SwiftUI
import UIKit
import CoreGraphics

@MainActor
final class DisplayLinkProxy: NSObject {
    weak var target: BattleCanvasUIView?
    init(target: BattleCanvasUIView) { self.target = target }
    @objc func tick(_ link: CADisplayLink) {
        target?.onTick(link)
    }
}

@MainActor
final class PreviewLinkProxy: NSObject {
    weak var target: CharacterPreviewUIView?
    init(target: CharacterPreviewUIView) { self.target = target }
    @objc func tick(_ link: CADisplayLink) {
        target?.onTick(link)
    }
}

@MainActor
final class CyberpunkLinkProxy: NSObject {
    weak var target: CyberpunkBackdropUIView?
    init(target: CyberpunkBackdropUIView) { self.target = target }
    @objc func tick(_ link: CADisplayLink) {
        target?.onTick(link)
    }
}

// MARK: - Animated Cyberpunk Night City Background (100% Original Army 3 Assets & Exact $YTa Timings)
final class CyberpunkBackdropUIView: UIView {
    private var link: CADisplayLink?
    private var elapsed: Double = 0
    private var lastTS: CFTimeInterval = 0

    // Exact 26 deterministic stars matching $YTa::$PUs (seed=3: xFrac, y, phase, speed)
    private struct Star {
        let xFrac: CGFloat
        let yLogical: CGFloat
        let phase: Double
        let speed: Double
    }
    private let stars: [Star]

    // Exact 6 building beacon lights ($YTa::$pHs) & 4 street lamps ($YTa::$EPN)
    private let bldgLights: [(CGFloat, CGFloat)] = [
        (18, 20), (66, 1), (85, 4), (129, 30), (169, 13), (178, 1)
    ]
    private let streetLamps: [(CGFloat, CGFloat)] = [
        (28, 6), (157, 6), (177, 12), (263, 12)
    ]

    // Exact 10 futuristic cars from $YTa::$nCP, $IaF, $hHA, $Gxq
    private struct CarLane {
        let spriteIdx: Int
        let isNear: Bool
        let yFromBottom: CGFloat
        let speed: Double
        let phase: Double
        let dir: CGFloat
    }
    private let cars: [CarLane] = [
        // 6 far cars (car31f0..4)
        CarLane(spriteIdx: 0, isNear: false, yFromBottom: 22, speed: 31.0, phase: 0.10, dir: 1),
        CarLane(spriteIdx: 1, isNear: false, yFromBottom: 15, speed: 36.0, phase: 0.55, dir: -1),
        CarLane(spriteIdx: 2, isNear: false, yFromBottom: 18, speed: 27.0, phase: 0.30, dir: 1),
        CarLane(spriteIdx: 3, isNear: false, yFromBottom: 24, speed: 39.0, phase: 0.80, dir: -1),
        CarLane(spriteIdx: 4, isNear: false, yFromBottom: 20, speed: 33.0, phase: 0.65, dir: 1),
        CarLane(spriteIdx: 0, isNear: false, yFromBottom: 14, speed: 29.0, phase: 0.95, dir: -1),
        // 4 near cars (car31n0..3)
        CarLane(spriteIdx: 0, isNear: true,  yFromBottom: 6,  speed: 62.0, phase: 0.20, dir: 1),
        CarLane(spriteIdx: 1, isNear: true,  yFromBottom: 3,  speed: 74.0, phase: 0.70, dir: -1),
        CarLane(spriteIdx: 2, isNear: true,  yFromBottom: 8,  speed: 57.0, phase: 0.45, dir: 1),
        CarLane(spriteIdx: 3, isNear: true,  yFromBottom: 4,  speed: 69.0, phase: 0.90, dir: -1)
    ]

    override init(frame: CGRect) {
        var sList: [Star] = []
        var seed: UInt64 = 3
        func nextUnit() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) & 0x7FFFFFFF) / Double(0x7FFFFFFF)
        }
        for _ in 0..<26 {
            let xf = CGFloat(nextUnit())
            let yl = CGFloat(3.0 + nextUnit() * 88.0)
            let ph = nextUnit() * 6.28318
            let sp = 0.7 + nextUnit() * 1.1
            sList.append(Star(xFrac: xf, yLogical: yl, phase: ph, speed: sp))
        }
        self.stars = sList
        super.init(frame: frame)
        backgroundColor = UIColor.fromHex(0x1D1E3A)
        isOpaque = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { start() } else { stop() }
    }

    private func start() {
        guard link == nil else { return }
        lastTS = 0
        let proxy = CyberpunkLinkProxy(target: self)
        let dl = CADisplayLink(target: proxy, selector: #selector(CyberpunkLinkProxy.tick(_:)))
        dl.preferredFramesPerSecond = 60
        dl.add(to: .main, forMode: .common)
        link = dl
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    fileprivate func onTick(_ dl: CADisplayLink) {
        if lastTS == 0 { lastTS = dl.timestamp; return }
        elapsed += min(0.05, dl.timestamp - lastTS)
        lastTS = dl.timestamp
        setNeedsDisplay()
    }

    private func drawBlit(_ ctx: CGContext, img: CGImage, rect: CGRect, flipX: Bool = false) {
        ctx.saveGState()
        if flipX {
            ctx.translateBy(x: rect.maxX, y: rect.maxY)
            ctx.scaleBy(x: -1, y: -1)
        } else {
            ctx.translateBy(x: rect.minX, y: rect.maxY)
            ctx.scaleBy(x: 1, y: -1)
        }
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: rect.width, height: rect.height))
        ctx.restoreGState()
    }

    private func drawTiledBottomLayer(
        ctx: CGContext,
        img: CGImage,
        viewW: CGFloat,
        viewH: CGFloat,
        scale: CGFloat,
        scrollX: CGFloat,
        bottomOffset: CGFloat = 0,
        alpha: CGFloat = 1.0
    ) -> (tileW: CGFloat, tileH: CGFloat, startX: CGFloat, topY: CGFloat) {
        let drawW = max(1, CGFloat(img.width) * scale)
        let drawH = max(1, CGFloat(img.height) * scale)
        let yTop = viewH - drawH - bottomOffset
        let startX = scrollX.truncatingRemainder(dividingBy: drawW)
        ctx.saveGState()
        ctx.setAlpha(alpha)
        var x = startX - drawW
        while x < viewW + drawW {
            drawBlit(ctx, img: img, rect: CGRect(x: x, y: yTop, width: drawW, height: drawH))
            x += drawW
        }
        ctx.restoreGState()
        return (drawW, drawH, startX, yTop)
    }

    private func drawGlowDot(ctx: CGContext, x: CGFloat, y: CGFloat, radius: CGFloat, hex: UInt32, alpha: CGFloat) {
        guard alpha > 0.02 else { return }
        ctx.setFillColor(UIColor.fromHex(hex, alpha: alpha * 0.35).cgColor)
        ctx.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
        let r2 = radius * 0.45
        ctx.setFillColor(UIColor.fromHex(hex, alpha: min(1.0, alpha)).cgColor)
        ctx.fillEllipse(in: CGRect(x: x - r2, y: y - r2, width: r2 * 2, height: r2 * 2))
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let w = bounds.width
        let h = bounds.height
        let loader = ArmyAssetLoader.shared

        // Base deep purple night gradient behind b313
        let cs = CGColorSpaceCreateDeviceRGB()
        if let grad = CGGradient(
            colorsSpace: cs,
            colors: [UIColor.fromHex(0x1B1A36).cgColor, UIColor.fromHex(0x3D3768).cgColor] as CFArray,
            locations: [0.0, 1.0]
        ) {
            ctx.drawLinearGradient(grad, start: .zero, end: CGPoint(x: 0, y: h), options: [])
        }

        // Exact pixel scale: b313 is 840px tall (= 210 logical px at x4)
        let refH = CGFloat(loader.cyberLayer(index: 3)?.height ?? 840)
        let pxScale = h / max(200.0, refH)     // converts x4 PNG pixels -> screen points
        let logicalScale = pxScale * 4.0       // converts 1x logical pixels -> screen points

        // 1. Layer 3: Night sky + far horizon (b313.png)
        if let l3 = loader.cyberLayer(index: 3) {
            _ = drawTiledBottomLayer(ctx: ctx, img: l3, viewW: w, viewH: h, scale: pxScale, scrollX: -CGFloat(elapsed * 2.0))
        }

        // 2. 26 twinkling stars ($YTa::$PMp)
        for st in stars {
            let tw = 0.45 + 0.55 * sin(elapsed * 2.0 * st.speed + st.phase)
            let sx = st.xFrac * w
            let sy = st.yLogical * logicalScale
            drawGlowDot(ctx: ctx, x: sx, y: sy, radius: 2.2 * logicalScale * 0.45, hex: 0xE6EBFF, alpha: CGFloat(tw * 0.85))
        }

        // 3. Soft drifting night clouds (fog1 / fog0)
        if let fog = loader.cyberFog(index: 1) {
            _ = drawTiledBottomLayer(
                ctx: ctx,
                img: fog,
                viewW: w,
                viewH: h,
                scale: pxScale * 0.95,
                scrollX: -CGFloat(elapsed * 7.5),
                bottomOffset: h * 0.34,
                alpha: 0.22
            )
        }

        // 4. Layer 2: Mid skyscrapers (b312.png)
        if let l2 = loader.cyberLayer(index: 2) {
            _ = drawTiledBottomLayer(ctx: ctx, img: l2, viewW: w, viewH: h, scale: pxScale, scrollX: -CGFloat(elapsed * 4.2))
        }

        // 5. Real Airship (air31.png) drifting right-to-left across purple sky + pulsing cyan beacon
        if let air = loader.cyberAirship() {
            let aw = CGFloat(air.width) * pxScale
            let ah = CGFloat(air.height) * pxScale
            let span = Double(w + aw + 120)
            // Start clearly visible on right third of screen at t=0 just like video 00:00.667!
            let travel = (elapsed * 13.5 + Double(w * 0.16)).truncatingRemainder(dividingBy: span)
            let ax = w + 40 - CGFloat(travel)
            let ay = h * 0.39 + CGFloat(sin(elapsed * 1.4) * 3.5)
            drawBlit(ctx, img: air, rect: CGRect(x: ax, y: ay, width: aw, height: ah))
            let beaconAlpha = CGFloat(0.55 + 0.45 * sin(elapsed * 4.2))
            drawGlowDot(ctx, x: ax + aw * 0.12, y: ay + ah * 0.52, radius: 5.5, hex: 0x5AFF8C, alpha: beaconAlpha)
            drawGlowDot(ctx, x: ax + aw * 0.88, y: ay + ah * 0.45, radius: 4.5, hex: 0x8CE6FF, alpha: beaconAlpha * 0.8)
        }

        // 6. Layer 1: Near neon skyscrapers (b311.png) + 6 pulsing tower lights + 4 holograms!
        if let l1 = loader.cyberLayer(index: 1) {
            let info1 = drawTiledBottomLayer(ctx: ctx, img: l1, viewW: w, viewH: h, scale: pxScale, scrollX: -CGFloat(elapsed * 7.5))
            var tx = info1.startX - info1.tileW
            while tx < w + info1.tileW {
                // Pulsing tower beacons ($pHs)
                for (idx, pt) in bldgLights.enumerated() {
                    let bx = tx + pt.0 * logicalScale * 2.5
                    let by = info1.topY + pt.1 * logicalScale
                    if bx > -20 && bx < w + 20 {
                        let a = CGFloat(0.4 + 0.6 * max(0.0, sin(elapsed * 2.6 + Double(idx) * 1.1)))
                        drawGlowDot(ctx, x: bx, y: by, radius: 4.5 * logicalScale * 0.45, hex: 0x8CE6FF, alpha: a)
                    }
                }
                // Floating glowing holograms (holo31tank / planet / robot / trophy)
                let holoOffsets: [(CGFloat, CGFloat)] = [(0.11, 0.22), (0.37, 0.28), (0.64, 0.20), (0.86, 0.26)]
                for (hi, off) in holoOffsets.enumerated() {
                    if let himg = loader.cyberHolo(index: hi) {
                        let hw = CGFloat(himg.width) * pxScale * 0.85
                        let hh = CGFloat(himg.height) * pxScale * 0.85
                        let hx = tx + info1.tileW * off.0
                        let hy = info1.topY + info1.tileH * off.1 + CGFloat(sin(elapsed * 2.0 + Double(hi)) * 2.5)
                        if hx + hw > 0 && hx < w {
                            let hAlpha = CGFloat(0.62 + 0.28 * sin(elapsed * 2.8 + Double(hi) * 1.5))
                            ctx.saveGState()
                            ctx.setAlpha(hAlpha)
                            drawBlit(ctx, img: himg, rect: CGRect(x: hx, y: hy, width: hw, height: hh))
                            ctx.restoreGState()
                        }
                    }
                }
                tx += info1.tileW
            }
        }

        // 7. 6 Far futuristic cars (car31f0..4) driving behind foreground road railing
        for car in cars where !car.isNear {
            if let cimg = loader.cyberCar(far: true, index: car.spriteIdx) {
                let cw = CGFloat(cimg.width) * pxScale
                let ch = CGFloat(cimg.height) * pxScale
                let span = Double(w + cw + 120)
                let travel = (elapsed * car.speed * Double(logicalScale) * 0.42 + car.phase * span).truncatingRemainder(dividingBy: span)
                let cx = car.dir > 0 ? CGFloat(travel) - cw - 60 : (w + 60 - CGFloat(travel))
                let cy = h - car.yFromBottom * logicalScale - ch
                drawBlit(ctx, img: cimg, rect: CGRect(x: cx, y: cy, width: cw, height: ch), flipX: car.dir < 0)
            }
        }

        // 8. Layer 0: Foreground elevated cyberpunk street & lamps (b310.png) + 4 pulsing cyan streetlamps
        if let l0 = loader.cyberLayer(index: 0) {
            let info0 = drawTiledBottomLayer(ctx: ctx, img: l0, viewW: w, viewH: h, scale: pxScale, scrollX: -CGFloat(elapsed * 11.5))
            var tx = info0.startX - info0.tileW
            while tx < w + info0.tileW {
                for (li, lp) in streetLamps.enumerated() {
                    let lx = tx + lp.0 * logicalScale
                    let ly = info0.topY + lp.1 * logicalScale
                    if lx > -30 && lx < w + 30 {
                        let a = CGFloat(0.35 + 0.18 * sin(elapsed * 2.2 + Double(li) * 0.9))
                        drawGlowDot(ctx, x: lx, y: ly, radius: 9.0 * logicalScale * 0.45, hex: 0x8CE6FF, alpha: a)
                    }
                }
                tx += info0.tileW
            }
        }

        // 9. 4 Near futuristic cars (car31n0..3) zipping fast along foreground street!
        for car in cars where car.isNear {
            if let cimg = loader.cyberCar(far: false, index: car.spriteIdx) {
                let cw = CGFloat(cimg.width) * pxScale
                let ch = CGFloat(cimg.height) * pxScale
                let span = Double(w + cw + 160)
                let travel = (elapsed * car.speed * Double(logicalScale) * 0.48 + car.phase * span).truncatingRemainder(dividingBy: span)
                let cx = car.dir > 0 ? CGFloat(travel) - cw - 80 : (w + 80 - CGFloat(travel))
                let cy = h - car.yFromBottom * logicalScale - ch
                drawBlit(ctx, img: cimg, rect: CGRect(x: cx, y: cy, width: cw, height: ch), flipX: car.dir < 0)
                let headX = car.dir > 0 ? cx + cw : cx
                drawGlowDot(ctx, x: headX, y: cy + ch * 0.55, radius: 6.0, hex: 0x8CE6FF, alpha: 0.65)
            }
        }
    }
}

struct CyberpunkBackdropView: UIViewRepresentable {
    func makeUIView(context: Context) -> CyberpunkBackdropUIView {
        CyberpunkBackdropUIView()
    }
    func updateUIView(_ uiView: CyberpunkBackdropUIView, context: Context) {}
    static func dismantleUIView(_ uiView: CyberpunkBackdropUIView, coordinator: ()) {
        uiView.stop()
    }
}

// MARK: - 60 FPS Battle Canvas
final class BattleCanvasUIView: UIView {
    var engine: GameEngine?
    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0
    private var elapsed: Double = 0
    private var lastPanPoint: CGPoint = .zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor.fromHex(0x0C0E12)
        isOpaque = true

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.minimumNumberOfTouches = 1
        addGestureRecognizer(pan)

        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        addGestureRecognizer(pinch)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { startLoop() } else { stopLoop() }
    }

    private func startLoop() {
        guard displayLink == nil else { return }
        lastTimestamp = 0
        let proxy = DisplayLinkProxy(target: self)
        let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkProxy.tick(_:)))
        link.preferredFramesPerSecond = 60
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func stopLoop() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func handlePan(_ gr: UIPanGestureRecognizer) {
        guard let engine = engine else { return }
        let pt = gr.translation(in: self)
        if gr.state == .began {
            lastPanPoint = .zero
            engine.cameraFollowAuto = false
        }
        let dx = pt.x - lastPanPoint.x
        let dy = pt.y - lastPanPoint.y
        lastPanPoint = pt
        let z = max(0.6, engine.camZoom)
        engine.manualPanOffset = CGPoint(
            x: engine.manualPanOffset.x - dx / CGFloat(z),
            y: engine.manualPanOffset.y - dy / CGFloat(z)
        )
    }

    @objc private func handlePinch(_ gr: UIPinchGestureRecognizer) {
        guard let engine = engine else { return }
        if gr.state == .changed {
            engine.camZoom = max(0.65, min(1.85, engine.camZoom * Double(gr.scale)))
            gr.scale = 1.0
        }
    }

    func onTick(_ link: CADisplayLink) {
        if lastTimestamp == 0 {
            lastTimestamp = link.timestamp
            return
        }
        let dt = min(0.05, max(0.0, link.timestamp - lastTimestamp))
        lastTimestamp = link.timestamp
        elapsed += dt

        if let engine = engine {
            engine.step(dt: dt, viewportSize: bounds.size)
        }
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext(), let engine = engine else { return }
        let viewW = bounds.width
        let viewH = bounds.height

        drawSkyAndParallax(ctx: ctx, viewW: viewW, viewH: viewH, engine: engine)

        let shakeX = engine.screenShake > 0.1 ? CGFloat.random(in: -CGFloat(engine.screenShake)...CGFloat(engine.screenShake)) : 0
        let shakeY = engine.screenShake > 0.1 ? CGFloat.random(in: -CGFloat(engine.screenShake)...CGFloat(engine.screenShake)) : 0
        let zoom = CGFloat(engine.camZoom)

        ctx.saveGState()
        ctx.translateBy(x: viewW * 0.5 + shakeX, y: viewH * 0.5 + shakeY)
        ctx.scaleBy(x: zoom, y: zoom)
        ctx.translateBy(x: -CGFloat(engine.camX), y: -CGFloat(engine.camY))
        ctx.interpolationQuality = .none

        if let terrainCG = engine.terrain.makeCGImage() {
            ctx.saveGState()
            let th = CGFloat(engine.terrain.height)
            let tw = CGFloat(engine.terrain.width)
            ctx.translateBy(x: 0, y: th)
            ctx.scaleBy(x: 1, y: -1)
            ctx.draw(terrainCG, in: CGRect(x: 0, y: 0, width: tw, height: th))
            ctx.restoreGState()
        }

        let waterY = CGFloat(engine.terrain.height - 14)
        ctx.setFillColor(UIColor.fromHex(0x56D6F8, alpha: 0.22).cgColor)
        ctx.fill(CGRect(x: -200, y: waterY, width: CGFloat(engine.terrain.width + 400), height: 80))

        if !engine.matchEnded && engine.isPlayerTurn && !engine.isResolvingShot, let p = engine.player {
            drawAimGuide(ctx: ctx, fighter: p, charging: engine.isCharging, charge: engine.currentCharge, wind: engine.wind)
        }

        if let p = engine.player, p.isAlive {
            FighterRenderer.drawFighter(ctx: ctx, fighter: p, loader: engine.loader, time: elapsed, isActive: engine.isPlayerTurn && !engine.matchEnded)
            drawOverheadHP(ctx: ctx, fighter: p)
        }
        if let b = engine.bot, b.isAlive {
            FighterRenderer.drawFighter(ctx: ctx, fighter: b, loader: engine.loader, time: elapsed, isActive: !engine.isPlayerTurn && !engine.matchEnded)
            drawOverheadHP(ctx: ctx, fighter: b)
        }

        for lb in engine.laserBeams {
            let alpha = CGFloat(max(0.0, lb.life / lb.maxLife))
            ctx.setStrokeColor(UIColor.fromHex(0x56D6F8, alpha: alpha * 0.45).cgColor)
            ctx.setLineWidth(12 * alpha)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: lb.x1, y: lb.y1))
            ctx.addLine(to: CGPoint(x: lb.x2, y: lb.y2))
            ctx.strokePath()

            ctx.setStrokeColor(UIColor.white.withAlphaComponent(alpha).cgColor)
            ctx.setLineWidth(3.5 * alpha)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: lb.x1, y: lb.y1))
            ctx.addLine(to: CGPoint(x: lb.x2, y: lb.y2))
            ctx.strokePath()
        }

        for proj in engine.projectiles {
            let accent = proj.isTeleport ? 0xF8C040 : proj.weapon.accentHex(primaryGun: proj.primaryGun)
            if proj.trail.count >= 2 {
                for i in 1..<proj.trail.count {
                    let frac = CGFloat(i) / CGFloat(proj.trail.count)
                    ctx.setFillColor(UIColor.fromHex(accent, alpha: frac * 0.55).cgColor)
                    let r = 1.6 + frac * 2.6
                    let pt = proj.trail[i]
                    ctx.fillEllipse(in: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                }
            }
            let ang = atan2(proj.vy, proj.vx)
            ctx.saveGState()
            ctx.translateBy(x: CGFloat(proj.x), y: CGFloat(proj.y))
            ctx.rotate(by: CGFloat(ang))
            let spName = proj.weapon.itemSpriteName(primaryGun: proj.primaryGun)
            if let sprite = engine.loader.itemImage(name: spName), !proj.isTeleport {
                let sw = min(22, max(12, CGFloat(sprite.width) / 4.0))
                let sh = min(22, max(10, CGFloat(sprite.height) / 4.0))
                ctx.translateBy(x: -sw * 0.5, y: sh * 0.5)
                ctx.scaleBy(x: 1, y: -1)
                ctx.draw(sprite, in: CGRect(x: 0, y: 0, width: sw, height: sh))
            } else {
                let col: UInt32 = proj.isEggChild ? 0xFFF2A6 : accent
                ctx.setFillColor(UIColor.fromHex(col).cgColor)
                ctx.fillEllipse(in: CGRect(x: -6, y: -4.5, width: 12, height: 9))
                ctx.setFillColor(UIColor.white.cgColor)
                ctx.fillEllipse(in: CGRect(x: 1, y: -2, width: 4, height: 4))
            }
            ctx.restoreGState()
        }

        for pt in engine.particles {
            let a = CGFloat(max(0.0, pt.life / pt.maxLife))
            ctx.setFillColor(UIColor.fromHex(pt.hex, alpha: a).cgColor)
            let s = CGFloat(pt.size) * (0.4 + 0.6 * a)
            ctx.fill(CGRect(x: CGFloat(pt.x) - s * 0.5, y: CGFloat(pt.y) - s * 0.5, width: s, height: s))
        }

        for ft in engine.floatingTexts {
            let a = CGFloat(max(0.0, ft.life / ft.maxLife))
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 13, weight: .bold),
                .foregroundColor: UIColor.fromHex(ft.hex, alpha: a)
            ]
            let ns = ft.text as NSString
            let sz = ns.size(withAttributes: attrs)
            let shadowAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 13, weight: .bold),
                .foregroundColor: UIColor(white: 0, alpha: a * 0.85)
            ]
            ns.draw(at: CGPoint(x: CGFloat(ft.x) - sz.width * 0.5 + 1, y: CGFloat(ft.y) + 1), withAttributes: shadowAttrs)
            ns.draw(at: CGPoint(x: CGFloat(ft.x) - sz.width * 0.5, y: CGFloat(ft.y)), withAttributes: attrs)
        }

        ctx.restoreGState()
    }

    private func drawSkyAndParallax(ctx: CGContext, viewW: CGFloat, viewH: CGFloat, engine: GameEngine) {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        if let grad = CGGradient(
            colorsSpace: colorSpace,
            colors: [UIColor.fromHex(0x162438).cgColor, UIColor.fromHex(0x2B435F).cgColor] as CFArray,
            locations: [0.0, 1.0]
        ) {
            ctx.drawLinearGradient(grad, start: .zero, end: CGPoint(x: 0, y: viewH), options: [])
        }

        if !engine.currentBgImages.isEmpty {
            for (idx, cg) in engine.currentBgImages.enumerated() {
                let ratio = CGFloat(idx + 1) * 0.14
                let parallaxX = -CGFloat(engine.camX) * ratio
                let drawH = viewH
                let aspect = CGFloat(cg.width) / max(1.0, CGFloat(cg.height))
                let drawW = max(viewW, drawH * aspect)
                let startX = parallaxX.truncatingRemainder(dividingBy: drawW)
                ctx.saveGState()
                ctx.setAlpha(idx == 0 ? 0.72 : 0.85)
                for offset in [startX - drawW, startX, startX + drawW] {
                    ctx.saveGState()
                    ctx.translateBy(x: offset, y: viewH)
                    ctx.scaleBy(x: 1, y: -1)
                    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: drawW, height: drawH))
                    ctx.restoreGState()
                }
                ctx.restoreGState()
            }
        }
    }

    private func drawAimGuide(ctx: CGContext, fighter: Fighter, charging: Bool, charge: Double, wind: Double) {
        let rad = fighter.aimAngleDeg * .pi / 180.0
        let dx = cos(rad) * Double(fighter.facing)
        let dy = -sin(rad)
        let muzzle = FighterRenderer.muzzleWorldPoint(for: fighter)
        let sx = Double(muzzle.x)
        let sy = Double(muzzle.y)
        let accent = fighter.weapon.accentHex(primaryGun: fighter.primaryGun)

        let dotCount = 7
        for i in 1...dotCount {
            let dist = Double(i) * 14.0
            let px = sx + dx * dist
            let py = sy + dy * dist
            let alpha = CGFloat(1.0 - Double(i) / Double(dotCount + 2))
            ctx.setFillColor(UIColor.fromHex(accent, alpha: alpha * 0.85).cgColor)
            ctx.fillEllipse(in: CGRect(x: px - 2.2, y: py - 2.2, width: 4.4, height: 4.4))
        }

        if charging && fighter.weapon != .lazer {
            let spd = max(140.0, charge * fighter.weapon.maxSpeed(primaryGun: fighter.primaryGun))
            let wf = fighter.weapon.windFactor(primaryGun: fighter.primaryGun)
            var vx = dx * spd
            var vy = dy * spd
            var px = sx
            var py = sy
            let stepDt = 0.06
            for i in 0..<8 {
                vx += wind * 18.0 * wf * stepDt
                vy += 460.0 * stepDt
                px += vx * stepDt
                py += vy * stepDt
                ctx.setFillColor(UIColor.fromHex(0xF8C040, alpha: CGFloat(0.75 - Double(i) * 0.08)).cgColor)
                ctx.fillEllipse(in: CGRect(x: px - 2.0, y: py - 2.0, width: 4.0, height: 4.0))
            }
        }
    }

    private func drawOverheadHP(ctx: CGContext, fighter: Fighter) {
        let barW: CGFloat = 34
        let barH: CGFloat = 4
        let bx = CGFloat(fighter.x) - barW * 0.5
        let by = CGFloat(fighter.y) - 42.0
        let ratio = max(0, min(1, CGFloat(fighter.hp) / max(1, CGFloat(fighter.maxHP))))

        ctx.setFillColor(UIColor(red: 0.05, green: 0.06, blue: 0.08, alpha: 0.85).cgColor)
        ctx.fill(CGRect(x: bx - 1, y: by - 1, width: barW + 2, height: barH + 2))
        let fillHex: UInt32 = fighter.isPlayer ? (ratio > 0.35 ? 0x40E894 : 0xF8C040) : 0xF8525E
        ctx.setFillColor(UIColor.fromHex(fillHex).cgColor)
        ctx.fill(CGRect(x: bx, y: by, width: barW * ratio, height: barH))
    }
}

struct GameCanvasView: UIViewRepresentable {
    @ObservedObject var engine: GameEngine

    func makeUIView(context: Context) -> BattleCanvasUIView {
        let v = BattleCanvasUIView()
        v.engine = engine
        return v
    }

    func updateUIView(_ uiView: BattleCanvasUIView, context: Context) {
        uiView.engine = engine
    }

    static func dismantleUIView(_ uiView: BattleCanvasUIView, coordinator: ()) {
        uiView.stopLoop()
    }
}

// MARK: - Live Original Character Preview (EXACT $ias::$ezQ + $ias::$LiZ state machine)
final class CharacterPreviewUIView: UIView {
    var fighter: Fighter?
    var loader: ArmyAssetLoader?
    var scaleFactor: CGFloat = 1.65
    private var link: CADisplayLink?
    private var elapsed: Double = 0
    private var lastTS: CFTimeInterval = 0

    // Exact $ias::$ezQ animation sequencer
    private var idleWaitTimer: Double = 0
    private var activeGestureFrames: [Int] = []
    private var gestureTimer: Double = 0
    private var gestureIndex: Int = 0
    private var gestureCounter: Int = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { start() } else { stop() }
    }

    private func start() {
        guard link == nil else { return }
        lastTS = 0
        let proxy = PreviewLinkProxy(target: self)
        let dl = CADisplayLink(target: proxy, selector: #selector(PreviewLinkProxy.tick(_:)))
        dl.preferredFramesPerSecond = 60
        dl.add(to: .main, forMode: .common)
        link = dl
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    func triggerAimSweep() {
        // $pgL [11..17] + fire recoil [24]
        activeGestureFrames = [11, 12, 13, 14, 26, 13, 12, 11]
        gestureIndex = 0
        gestureTimer = 0
        idleWaitTimer = 0
    }

    fileprivate func onTick(_ dl: CADisplayLink) {
        if lastTS == 0 { lastTS = dl.timestamp; return }
        let dt = min(0.05, dl.timestamp - lastTS)
        lastTS = dl.timestamp
        elapsed += dt

        if !activeGestureFrames.isEmpty {
            gestureTimer += dt
            if gestureTimer >= 0.115 {
                gestureTimer = 0
                gestureIndex += 1
                if gestureIndex >= activeGestureFrames.count {
                    activeGestureFrames = []
                    idleWaitTimer = 0
                }
            }
        } else {
            idleWaitTimer += dt
            if idleWaitTimer >= 2.8 {
                idleWaitTimer = 0
                gestureCounter += 1
                switch gestureCounter % 3 {
                case 0: activeGestureFrames = [10, 9, 8, 7]                 // $hjJ
                case 1: activeGestureFrames = [11, 12, 13, 14, 13, 12, 11]  // $pgL aim sweep
                default: activeGestureFrames = [7, 8, 9, 10]                // $WsQ
                }
                gestureIndex = 0
                gestureTimer = 0
            }
        }

        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext(),
              var f = fighter,
              let loader = loader else { return }

        let groundY = bounds.height * 0.86
        ctx.saveGState()
        ctx.translateBy(x: bounds.width * 0.46, y: groundY)
        ctx.scaleBy(x: scaleFactor, y: scaleFactor)
        f.x = 0
        f.y = 0

        let cf: Int
        if !activeGestureFrames.isEmpty && gestureIndex < activeGestureFrames.count {
            cf = activeGestureFrames[gestureIndex]
        } else {
            // Exact $ias::$LiZ breathing cadence: ~333ms per frame (Frame 0 <-> Frame 1)
            cf = (Int(elapsed / 0.333) % 2 == 0) ? 0 : 1
        }

        FighterRenderer.drawFighter(ctx: ctx, fighter: f, loader: loader, time: elapsed, isActive: false, forcedFrame: cf)
        ctx.restoreGState()
    }
}

struct CharacterPreviewView: UIViewRepresentable {
    var fighter: Fighter
    var loader: ArmyAssetLoader
    var scaleFactor: CGFloat = 1.65
    var demoActionTrigger: Int = 0

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var lastTrigger: Int = 0
    }

    func makeUIView(context: Context) -> CharacterPreviewUIView {
        let v = CharacterPreviewUIView()
        v.fighter = fighter
        v.loader = loader
        v.scaleFactor = scaleFactor
        return v
    }

    func updateUIView(_ uiView: CharacterPreviewUIView, context: Context) {
        uiView.fighter = fighter
        uiView.loader = loader
        uiView.scaleFactor = scaleFactor
        if demoActionTrigger != context.coordinator.lastTrigger {
            context.coordinator.lastTrigger = demoActionTrigger
            uiView.triggerAimSweep()
        }
        uiView.setNeedsDisplay()
    }

    static func dismantleUIView(_ uiView: CharacterPreviewUIView, coordinator: ()) {
        uiView.stop()
    }
}
