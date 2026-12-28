import Foundation
import CoreGraphics
import UIKit

extension UIColor {
    static func fromHex(_ hex: UInt32, alpha: CGFloat = 1.0) -> UIColor {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        return UIColor(red: r, green: g, blue: b, alpha: alpha)
    }
}

enum FighterRenderer {
    // EXACT CharInfo[30][7][3] table reverse-engineered from $ias::.cctor in GameLogic.dll!
    // Slot order inside each frame: [0: Head, 1: Leg, 2: Body, 3: Gun, 4: Hat, 5: Back, 6: Extra]
    // Each entry: (frameIndexInPart, offsetX, offsetY) relative to character feet (0, 0).
    static let charInfo: [[(Int, Int, Int)]] = [
        // 0: Idle 0
        [(0, -9, -33), (0, -5, -8), (0, -6, -15), (5, -17, -24), (0, -9, -33), (0, -14, -20), (0, -17, -33)],
        // 1: Idle 1 (breathe)
        [(0, -9, -32), (0, -5, -8), (0, -6, -14), (5, -17, -23), (0, -9, -32), (0, -14, -19), (0, -17, -32)],
        // 2..6: Walk cycle
        [(0, -4, -33), (1, -4, -11), (1, -3, -16), (3, -14, -44), (0, -4, -34), (0, -11, -21), (0, -14, -44)],
        [(0, -6, -32), (2, -7, -9),  (2, -7, -16), (3, -16, -44), (0, -6, -33), (0, -13, -22), (0, -16, -44)],
        [(0, -5, -32), (3, -6, -9),  (3, -4, -16), (3, -13, -44), (0, -5, -33), (0, -11, -22), (0, -13, -44)],
        [(0, -6, -33), (4, -8, -10), (4, -7, -16), (3, -15, -46), (0, -6, -34), (0, -14, -23), (0, -15, -46)],
        [(0, -8, -33), (5, -7, -10), (5, -6, -17), (3, -17, -46), (0, -8, -34), (0, -15, -22), (0, -17, -46)],
        // 7..10: Jump / Airborne
        [(0, -10, -33), (0, -6, -8), (0, -7, -15), (3, -19, -42), (0, -10, -33), (0, -15, -20), (0, -19, -42)],
        [(1, -12, -33), (0, -6, -8), (0, -7, -17), (3, -19, -44), (1, -13, -33), (0, -13, -20), (0, -19, -44)],
        [(1, -12, -33), (0, -6, -8), (5, -6, -17), (3, -16, -48), (1, -13, -33), (0, -13, -20), (0, -16, -48)],
        [(1, -12, -33), (0, -6, -8), (7, -6, -19), (1, -17, -30), (1, -13, -33), (0, -13, -20), (0, -17, -33)],
        // 11..17: Aim poses (0°, +22°, +45°, +68°, +90°, -22°, -45°)
        [(0, -6, -32),  (6, -7, -10), (6, -3, -15), (0, -15, -19), (0, -6, -33),  (0, -14, -20), (0, -15, -33)],
        [(1, -8, -33),  (6, -7, -10), (7, -3, -18), (1, -10, -27), (1, -10, -33), (0, -13, -19), (0, -12, -33)],
        [(2, -12, -30), (7, -7, -8),  (8, -3, -18), (2, -9, -33),  (1, -12, -30), (0, -13, -18), (0, -12, -33)],
        [(3, -12, -31), (7, -7, -8),  (9, -2, -23), (3, -2, -43),  (1, -14, -31), (0, -12, -18), (0, -14, -43)],
        [(3, -12, -32), (7, -7, -8),  (9, -4, -24), (4, 2, -45),   (1, -14, -32), (0, -11, -18), (0, -14, -43)],
        [(0, -7, -33),  (6, -7, -10), (5, -4, -17), (5, -16, -28), (0, -7, -34),  (0, -14, -22), (0, -15, -34)],
        [(0, -7, -33),  (6, -7, -10), (5, -3, -14), (6, -11, -36), (0, -7, -34),  (0, -15, -22), (0, -12, -36)],
        // 18..22: Hurt / Hit
        [(0, -6, -31), (6, -7, -10), (6, -3, -14), (0, -15, -18), (0, -6, -32), (0, -14, -19), (0, -15, -31)],
        [(0, -6, -32), (8, -3, -8),  (6, -3, -15), (0, -15, -19), (0, -6, -33), (0, -14, -20), (0, -15, -32)],
        [(0, -6, -31), (9, -3, -7),  (6, -3, -14), (0, -15, -18), (0, -6, -32), (0, -14, -19), (0, -15, -31)],
        [(0, -6, -30), (7, -7, -8),  (6, -3, -13), (0, -15, -17), (0, -6, -31), (0, -14, -18), (0, -15, -30)],
        [(0, -6, -32), (8, -3, -8),  (6, -3, -15), (0, -15, -19), (0, -6, -33), (0, -14, -20), (0, -15, -32)],
        // 23..29: Fire recoil poses (matching 11..17)
        [(0, -6, -32),  (6, -7, -10), (6, -3, -15), (0, -17, -19), (0, -6, -33),  (0, -14, -20), (0, -15, -33)],
        [(1, -8, -33),  (6, -7, -10), (7, -3, -18), (1, -12, -26), (1, -10, -33), (0, -13, -19), (0, -12, -33)],
        [(2, -12, -30), (7, -7, -8),  (8, -3, -18), (2, -11, -31), (1, -12, -30), (0, -13, -18), (0, -12, -33)],
        [(3, -12, -31), (7, -7, -8),  (9, -2, -23), (3, -3, -41),  (1, -14, -31), (0, -12, -18), (0, -14, -43)],
        [(3, -12, -32), (7, -7, -8),  (9, -4, -24), (4, 2, -43),   (1, -14, -32), (0, -11, -18), (0, -14, -43)],
        [(0, -7, -33),  (6, -7, -10), (5, -4, -17), (5, -18, -29), (0, -7, -34),  (0, -14, -22), (0, -15, -34)],
        [(0, -7, -33),  (6, -7, -10), (5, -3, -14), (6, -13, -38), (0, -7, -34),  (0, -15, -22), (0, -12, -36)]
    ]

    static func frameIndex(for fighter: Fighter, time: Double, forcedFrame: Int? = nil) -> Int {
        if let forced = forcedFrame {
            return max(0, min(charInfo.count - 1, forced))
        }
        if !fighter.grounded {
            return fighter.vy < 0 ? 8 : 9
        }
        if fighter.isMoving {
            let step = Int(abs(fighter.walkPhase)) % 5
            return 2 + step
        }
        if fighter.isAimingPose {
            let base: Int
            let a = fighter.aimAngleDeg
            if a <= -30 {
                base = 17
            } else if a < -10 {
                base = 16
            } else if a < 12 {
                base = 11
            } else if a < 34 {
                base = 12
            } else if a < 56 {
                base = 13
            } else if a < 78 {
                base = 14
            } else {
                base = 15
            }
            return fighter.recoil > 0.25 ? (base + 12) : base
        }
        // Classic gentle idle breathing (Frame 0 <-> Frame 1)
        return (Int(time * 2.4) % 2 == 0) ? 0 : 1
    }

    static func muzzleWorldPoint(for fighter: Fighter) -> CGPoint {
        let rad = fighter.aimAngleDeg * .pi / 180.0
        let dx = cos(rad) * Double(fighter.facing)
        let dy = -sin(rad)
        return CGPoint(x: fighter.x + dx * 26.0, y: fighter.y - 18.0 + dy * 26.0)
    }

    static func drawFighter(
        ctx: CGContext,
        fighter: Fighter,
        loader: ArmyAssetLoader,
        time: Double,
        isActive: Bool = false,
        forcedFrame: Int? = nil
    ) {
        ctx.saveGState()
        ctx.interpolationQuality = .none

        // Real original shadow sprite (gui2/bong.png) directly beneath boots!
        if let bong = loader.assetImage(relPath: "ui/bong.png") {
            let bw = CGFloat(bong.width) / 4.0
            let bh = CGFloat(bong.height) / 4.0
            let bx = CGFloat(fighter.x) - bw * 0.5
            let by = CGFloat(fighter.y) - bh * 0.5
            ctx.saveGState()
            ctx.translateBy(x: bx, y: by + bh)
            ctx.scaleBy(x: 1, y: -1)
            ctx.draw(bong, in: CGRect(x: 0, y: 0, width: bw, height: bh))
            ctx.restoreGState()
        } else {
            ctx.setFillColor(UIColor(white: 0.0, alpha: 0.36).cgColor)
            ctx.fillEllipse(in: CGRect(x: CGFloat(fighter.x) - 12, y: CGFloat(fighter.y) - 2.5, width: 24, height: 6))
        }

        // Active turn indicator arrow above head
        if isActive {
            let bob = sin(time * 5.0) * 3.0
            let ay = CGFloat(fighter.y - 50.0 + bob)
            let ax = CGFloat(fighter.x)
            ctx.setFillColor(UIColor.fromHex(fighter.isPlayer ? 0x56D6F8 : 0xF8525E).cgColor)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: ax, y: ay + 7))
            ctx.addLine(to: CGPoint(x: ax - 5.5, y: ay))
            ctx.addLine(to: CGPoint(x: ax + 5.5, y: ay))
            ctx.closePath()
            ctx.fillPath()
        }

        let cf = frameIndex(for: fighter, time: time, forcedFrame: forcedFrame)
        let drewOriginal = drawExactOriginalCharacter(ctx: ctx, fighter: fighter, loader: loader, cf: cf)
        if !drewOriginal {
            drawFallbackSilhouette(ctx: ctx, fighter: fighter)
        }

        if fighter.shieldTurns > 0 {
            let pulse = 0.25 + 0.12 * sin(time * 6.0)
            ctx.setStrokeColor(UIColor.fromHex(0x56D6F8, alpha: CGFloat(pulse + 0.45)).cgColor)
            ctx.setFillColor(UIColor.fromHex(0x56D6F8, alpha: CGFloat(pulse * 0.40)).cgColor)
            ctx.setLineWidth(1.8)
            let rect = CGRect(x: CGFloat(fighter.x) - 22, y: CGFloat(fighter.y) - 44, width: 44, height: 46)
            ctx.fillEllipse(in: rect)
            ctx.strokeEllipse(in: rect)
        }

        if fighter.hitFlash > 0.05 {
            ctx.setFillColor(UIColor.fromHex(0xF8525E, alpha: CGFloat(fighter.hitFlash * 0.45)).cgColor)
            ctx.fillEllipse(in: CGRect(x: CGFloat(fighter.x) - 16, y: CGFloat(fighter.y) - 38, width: 32, height: 38))
        }

        ctx.restoreGState()
    }

    private static func drawExactOriginalCharacter(
        ctx: CGContext,
        fighter: Fighter,
        loader: ArmyAssetLoader,
        cf: Int
    ) -> Bool {
        guard loader.isOriginalPacked, cf >= 0, cf < charInfo.count else { return false }
        let frameSlots = charInfo[cf]

        // Exact $ias::$nkT draw order from GameLogic.dll:
        // Slot 3 (Gun) -> Slot 5 (Backpack) -> Slot 0 (Head/Hair) -> Slot 1 (Leg) -> Slot 2 (Body)
        let drawOrder: [(slot: Int, partId: Int)] = [
            (3, fighter.gunPartId),
            (5, fighter.backPartId),
            (0, fighter.headPartId),
            (1, fighter.legPartId),
            (2, fighter.bodyPartId)
        ]

        ctx.saveGState()
        ctx.translateBy(x: CGFloat(fighter.x), y: CGFloat(fighter.y))
        if fighter.facing < 0 {
            ctx.scaleBy(x: -1, y: 1)
        }

        var drewAny = false
        for item in drawOrder {
            guard item.partId >= 0, item.partId < loader.parts.count else { continue }
            let part = loader.parts[item.partId]
            let (partFrameIdx, sdx, sdy) = frameSlots[item.slot]
            guard partFrameIdx >= 0, partFrameIdx < part.frames.count else { continue }
            let pf = part.frames[partFrameIdx]
            guard let cg = loader.spriteImage(id: pf.id) else { continue }

            let lw = CGFloat(cg.width) / 4.0
            let lh = CGFloat(cg.height) / 4.0
            let drawX = CGFloat(sdx + pf.dx)
            let drawY = CGFloat(sdy + pf.dy)

            ctx.saveGState()
            ctx.translateBy(x: drawX, y: drawY + lh)
            ctx.scaleBy(x: 1, y: -1)
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: lw, height: lh))
            ctx.restoreGState()
            drewAny = true
        }

        ctx.restoreGState()
        return drewAny
    }

    private static func drawFallbackSilhouette(ctx: CGContext, fighter: Fighter) {
        ctx.saveGState()
        ctx.translateBy(x: CGFloat(fighter.x), y: CGFloat(fighter.y))
        if fighter.facing < 0 { ctx.scaleBy(x: -1, y: 1) }
        ctx.setFillColor(UIColor.fromHex(0x56D6F8).cgColor)
        ctx.fill(CGRect(x: -8, y: -32, width: 16, height: 32))
        ctx.restoreGState()
    }
}
