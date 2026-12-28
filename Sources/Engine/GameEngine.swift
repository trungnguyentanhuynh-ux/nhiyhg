import Foundation
import SwiftUI
import UIKit
import CoreGraphics

@MainActor
final class GameEngine: ObservableObject {
    @Published var screen: AppScreen = .charCreate
    @Published var loadout: PlayerLoadout = PlayerLoadout()
    @Published var mode: GameMode = .vsBot

    @Published var playerHP: Int = 1400
    @Published var playerMaxHP: Int = 1400
    @Published var botHP: Int = 1120
    @Published var botMaxHP: Int = 1120
    @Published var playerShield: Int = 0
    @Published var botShield: Int = 0
    @Published var wind: Double = 0.0
    @Published var aimAngleDeg: Double = 22
    @Published var activeWeapon: WeaponKind = .primary
    @Published var stamina: Double = 100
    @Published var playerLastPower: Double = 0.52
    @Published var currentCharge: Double = 0.0
    @Published var isCharging: Bool = false
    @Published var isPlayerTurn: Bool = true
    @Published var isResolvingShot: Bool = false
    @Published var turnTimer: Int = 25
    @Published var activeItems: [BattleItem: Int] = [:]
    @Published var pendingDoubleShot: Bool = false
    @Published var pendingTeleport: Bool = false
    @Published var canSplitChicky: Bool = false
    @Published var matchBanner: String? = nil
    @Published var matchEnded: Bool = false
    @Published var playerWon: Bool = false
    @Published var cameraFollowAuto: Bool = true
    @Published var currentMapName: String = "Cây cầu băng"

    let loader = ArmyAssetLoader.shared
    var terrain = TerrainBuffer(width: 800, height: 600, styleIndex: 0)
    var currentBgImages: [CGImage] = []
    var player: Fighter!
    var bot: Fighter?
    var projectiles: [Projectile] = []
    var particles: [Particle] = []
    var floatingTexts: [FloatingText] = []
    var laserBeams: [LaserBeamFX] = []

    var camX: Double = 400
    var camY: Double = 360
    var camZoom: Double = 1.05
    var screenShake: Double = 0.0
    var manualPanOffset: CGPoint = .zero

    var moveLeftHeld: Bool = false
    var moveRightHeld: Bool = false
    var aimUpHeld: Bool = false
    var aimDownHeld: Bool = false

    private var chargeDir: Double = 1.0
    private var turnElapsed: Double = 0
    private var postShotDelay: Double = 0
    private var botThinkTimer: Double = 0
    private var botTargetAngle: Double = 38
    private var botPlannedPower: Double = 0.55
    private var botFired: Bool = false
    private var pendingVolley: [(delay: Double, ownerIsPlayer: Bool, weapon: WeaponKind, power: Double, teleport: Bool)] = []
    private let gravity: Double = 460.0
    private let playerGravity: Double = 620.0
    private let loadoutKey = "army_reborn_loadout_v2"

    init() {
        loader.loadIfNeeded()
        if let saved = KeychainStore.loadCodable(PlayerLoadout.self, for: loadoutKey) {
            loadout = saved
        }
        startMatch(mode: .vsBot, mapIndex: loadout.selectedMapIndex, switchScreen: false)
    }

    func saveLoadout() {
        KeychainStore.saveCodable(loadout, for: loadoutKey)
    }

    var mapChoices: [MapChoice] {
        loader.availableMaps
    }

    func cycleHair() {
        loadout.hairIndex = (loadout.hairIndex + 1) % StarterHair.all.count
        saveLoadout()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func cycleOutfit() {
        loadout.outfitIndex = (loadout.outfitIndex + 1) % StarterOutfit.all.count
        saveLoadout()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func cycleGun() {
        loadout.gunIndex = (loadout.gunIndex + 1) % StarterGun.all.count
        saveLoadout()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func openBattle(mode: GameMode) {
        self.mode = mode
        let targetIdx = max(0, min(loadout.selectedMapIndex, max(0, mapChoices.count - 1)))
        startMatch(mode: mode, mapIndex: targetIdx, switchScreen: true)
    }

    func startMatch(mode: GameMode, mapIndex: Int, switchScreen: Bool) {
        self.mode = mode
        let choices = mapChoices
        let safeIdx = max(0, min(mapIndex, max(0, choices.count - 1)))
        let choice = choices[safeIdx]
        currentMapName = choice.name

        terrain = TerrainBuffer(width: choice.w, height: choice.h, styleIndex: choice.styleIndex)
        if choice.isOriginal, let origIdx = choice.originalIndex, origIdx < loader.rawMaps.count {
            let mp = loader.rawMaps[origIdx]
            terrain.loadOriginalMap(mp, loader: loader)
            currentBgImages = loader.bgImages(bgId: choice.bgId)
        } else {
            terrain.generateProcedural(styleIndex: choice.styleIndex)
            currentBgImages = loader.bgImages(bgId: choice.bgId)
        }

        let hair = loadout.hair
        let outfit = loadout.outfit
        let gun = loadout.gun
        let pMax = 1000 + outfit.bonusHP

        let spawnPX = terrain.findSolidSpawnX(preferredX: Int(Double(terrain.width) * 0.22))
        let spawnPY = terrain.findSpawnY(aroundX: spawnPX, fallbackY: 360) - 1

        var startItems: [BattleItem: Int] = [:]
        for item in BattleItem.allCases {
            startItems[item] = mode == .training ? 9 : item.initialCount
        }

        player = Fighter(
            isPlayer: true,
            name: loadout.displayName,
            x: Double(spawnPX),
            y: spawnPY,
            facing: 1,
            aimAngleDeg: 22,
            grounded: true,
            isMoving: false,
            isAimingPose: true,
            hp: pMax,
            maxHP: pMax,
            atkBonus: outfit.bonusATK,
            defense: 12 + outfit.bonusDEF,
            luckBonus: outfit.bonusLuck,
            primaryGun: gun,
            weapon: .primary,
            stamina: 100,
            lastPower: 0.52,
            headPartId: hair.headPartId,
            bodyPartId: outfit.bodyPartId,
            legPartId: outfit.legPartId,
            backPartId: outfit.backPartId,
            gunPartId: gun.gunPartId,
            items: startItems
        )

        if mode == .vsBot {
            let botOutfit = StarterOutfit.all[(loadout.outfitIndex + 1) % StarterOutfit.all.count]
            let botHair = StarterHair.all[(loadout.hairIndex + 2) % StarterHair.all.count]
            let botGun = StarterGun.all[(loadout.gunIndex + 1) % StarterGun.all.count]

            let botMax: Int
            let botATK: Int
            switch loadout.botDifficulty {
            case .easy: botMax = 920; botATK = 8
            case .normal: botMax = 1150; botATK = 20
            case .hard: botMax = 1380; botATK = 36
            }
            let spawnBX = terrain.findSolidSpawnX(preferredX: Int(Double(terrain.width) * 0.78))
            let spawnBY = terrain.findSpawnY(aroundX: spawnBX, fallbackY: 360) - 1

            bot = Fighter(
                isPlayer: false,
                name: "BOT \(botOutfit.name)",
                x: Double(spawnBX),
                y: spawnBY,
                facing: -1,
                aimAngleDeg: 35,
                grounded: true,
                isMoving: false,
                isAimingPose: true,
                hp: botMax,
                maxHP: botMax,
                atkBonus: botATK,
                defense: 12,
                luckBonus: 10,
                primaryGun: botGun,
                weapon: .primary,
                stamina: 100,
                lastPower: 0.50,
                headPartId: botHair.headPartId,
                bodyPartId: botOutfit.bodyPartId,
                legPartId: botOutfit.legPartId,
                backPartId: botOutfit.backPartId,
                gunPartId: botGun.gunPartId,
                items: [:]
            )
        } else {
            bot = nil
        }

        projectiles.removeAll()
        particles.removeAll()
        floatingTexts.removeAll()
        laserBeams.removeAll()
        pendingVolley.removeAll()

        wind = mode == .training ? 0.0 : randomWind()
        isPlayerTurn = true
        isResolvingShot = false
        isCharging = false
        currentCharge = 0
        pendingDoubleShot = false
        pendingTeleport = false
        canSplitChicky = false
        matchEnded = false
        playerWon = false
        matchBanner = mode == .training ? "SÂN TẬP TỰ DO" : "LƯỢT CỦA BẠN"
        turnElapsed = 0
        turnTimer = 25
        manualPanOffset = .zero
        camX = player.x + 90
        camY = player.y - 30
        syncHUD()

        if switchScreen {
            screen = .battle
        }
    }

    private func randomWind() -> Double {
        let raw = Double.random(in: -7.0...7.0)
        return (raw * 10).rounded() / 10.0
    }

    func selectWeapon(_ kind: WeaponKind) {
        guard player != nil else { return }
        activeWeapon = kind
        player.weapon = kind
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func triggerJump() {
        guard screen == .battle, !matchEnded, isPlayerTurn, !isResolvingShot, player != nil else { return }
        guard player.grounded else { return }
        player.vy = -275.0
        player.grounded = false
        spawnDust(x: player.x, y: player.y, count: 6)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func useItem(_ item: BattleItem) {
        guard screen == .battle, !matchEnded, isPlayerTurn, !isResolvingShot, player != nil else { return }
        let left = player.items[item] ?? 0
        guard left > 0 else { return }

        switch item {
        case .heal:
            let healAmt = 300
            player.hp = min(player.maxHP, player.hp + healAmt)
            player.items[item] = left - 1
            addFloatingText(x: player.x, y: player.y - 46, text: "+\(healAmt) HP", hex: 0x40E894)
            spawnBurst(x: player.x, y: player.y - 22, count: 14, hex: 0x40E894, speed: 95)
        case .doubleShot:
            guard !pendingDoubleShot else { return }
            pendingDoubleShot = true
            player.items[item] = left - 1
            addFloatingText(x: player.x, y: player.y - 46, text: "x2 ĐẠN!", hex: 0xF8525E)
        case .shield:
            player.shieldTurns = 2
            player.items[item] = left - 1
            addFloatingText(x: player.x, y: player.y - 46, text: "KHIÊN 50%", hex: 0x56D6F8)
        case .teleport:
            pendingTeleport.toggle()
            addFloatingText(x: player.x, y: player.y - 46, text: pendingTeleport ? "ĐẠN BAY!" : "HỦY BAY", hex: 0xF8C040)
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        syncHUD()
    }

    func beginFireOrSplit() {
        guard screen == .battle, !matchEnded, player != nil else { return }
        if canSplitChicky {
            splitActiveChicky()
            return
        }
        guard isPlayerTurn, !isResolvingShot else { return }
        isCharging = true
        currentCharge = 0.08
        chargeDir = 1.0
    }

    func releaseFire() {
        guard isCharging else { return }
        isCharging = false
        let power = max(0.12, min(1.0, currentCharge))
        player.lastPower = power
        playerLastPower = power
        currentCharge = 0.0

        fireFromFighter(isPlayer: true, weapon: player.weapon, power: power, isTeleport: pendingTeleport)
        if pendingTeleport {
            if let cnt = player.items[.teleport], cnt > 0 && mode != .training {
                player.items[.teleport] = cnt - 1
            }
            pendingTeleport = false
        }
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        syncHUD()
    }

    private func fireFromFighter(isPlayer: Bool, weapon: WeaponKind, power: Double, isTeleport: Bool) {
        guard let shooter = isPlayer ? player : bot else { return }
        isResolvingShot = true
        postShotDelay = 0.0
        turnElapsed = 0

        let shots = (!isTeleport && isPlayer && pendingDoubleShot) ? 2 : 1
        if isPlayer && pendingDoubleShot {
            pendingDoubleShot = false
        }

        let perShotCount = isTeleport ? 1 : weapon.projectileCount(primaryGun: shooter.primaryGun)
        var delay = 0.0
        for _ in 0..<shots {
            for _ in 0..<perShotCount {
                pendingVolley.append((delay: delay, ownerIsPlayer: isPlayer, weapon: weapon, power: power, teleport: isTeleport))
                delay += 0.13
            }
            delay += 0.12
        }
    }

    private func spawnProjectileNow(ownerIsPlayer: Bool, weapon: WeaponKind, power: Double, isTeleport: Bool) {
        guard let shooter = ownerIsPlayer ? player : bot else { return }
        let rad = shooter.aimAngleDeg * .pi / 180.0
        let dx = cos(rad) * Double(shooter.facing)
        let dy = -sin(rad)
        let muzzle = FighterRenderer.muzzleWorldPoint(for: shooter)
        let mx = Double(muzzle.x)
        let my = Double(muzzle.y)

        if ownerIsPlayer {
            player.recoil = 1.0
        } else {
            bot?.recoil = 1.0
        }
        spawnBurst(x: mx, y: my, count: 10, hex: 0xF8C040, speed: 120)

        if weapon == .lazer && !isTeleport {
            resolveLaserBeam(ownerIsPlayer: ownerIsPlayer, primaryGun: shooter.primaryGun, startX: mx, startY: my, dx: dx, dy: dy)
            return
        }

        let speed = max(140.0, power * weapon.maxSpeed(primaryGun: shooter.primaryGun))
        projectiles.append(Projectile(
            ownerIsPlayer: ownerIsPlayer,
            weapon: weapon,
            primaryGun: shooter.primaryGun,
            isTeleport: isTeleport,
            isEggChild: false,
            x: mx,
            y: my,
            vx: dx * speed,
            vy: dy * speed
        ))
    }

    private func resolveLaserBeam(ownerIsPlayer: Bool, primaryGun: StarterGun, startX: Double, startY: Double, dx: Double, dy: Double) {
        let maxDist = 920.0
        var endX = startX
        var endY = startY
        var d = 0.0
        while d < maxDist {
            endX = startX + dx * d
            endY = startY + dy * d
            let ix = Int(endX)
            let iy = Int(endY)
            if ix < 0 || ix >= terrain.width || iy < 0 || iy >= terrain.height {
                break
            }
            if terrain.isSolid(x: ix, y: iy) {
                break
            }
            if hitFighterCheck(x: endX, y: endY, ownerIsPlayer: ownerIsPlayer, ignoreOwnerEarly: d < 28) != nil {
                break
            }
            d += 4.0
        }
        laserBeams.append(LaserBeamFX(x1: startX, y1: startY, x2: endX, y2: endY, life: 0.42, maxLife: 0.42))
        explode(
            x: endX,
            y: endY,
            radius: WeaponKind.lazer.craterRadius(primaryGun: primaryGun),
            baseDamage: WeaponKind.lazer.baseDamage(primaryGun: primaryGun),
            ownerIsPlayer: ownerIsPlayer,
            accentHex: WeaponKind.lazer.accentHex(primaryGun: primaryGun)
        )
    }

    private func splitActiveChicky() {
        var extras: [Projectile] = []
        for idx in projectiles.indices {
            if projectiles[idx].weapon == .chicky && !projectiles[idx].isEggChild && !projectiles[idx].didSplit && !projectiles[idx].isTeleport {
                projectiles[idx].didSplit = true
                let p = projectiles[idx]
                for spread in [-75.0, 0.0, 75.0] {
                    extras.append(Projectile(
                        ownerIsPlayer: p.ownerIsPlayer,
                        weapon: .chicky,
                        primaryGun: p.primaryGun,
                        isTeleport: false,
                        isEggChild: true,
                        x: p.x,
                        y: p.y,
                        vx: p.vx * 0.25 + spread,
                        vy: 110.0
                    ))
                }
                spawnBurst(x: p.x, y: p.y, count: 12, hex: 0xFFD966, speed: 110)
            }
        }
        projectiles.removeAll(where: { $0.weapon == .chicky && !$0.isEggChild && $0.didSplit })
        projectiles.append(contentsOf: extras)
        canSplitChicky = false
    }

    func resetManualPan() {
        manualPanOffset = .zero
        cameraFollowAuto = true
    }

    func step(dt rawDt: Double, viewportSize: CGSize) {
        let dt = min(0.05, max(0.0, rawDt))
        guard screen == .battle, player != nil else { return }

        screenShake = max(0.0, screenShake - dt * 28.0)

        var playerMoved = false
        if !matchEnded && isPlayerTurn && !isResolvingShot {
            let moveSpeed = 78.0
            if moveLeftHeld {
                player.facing = -1
                if player.stamina > 0 {
                    playerMoved = attemptWalk(fighter: &player, dx: -moveSpeed * dt)
                }
            } else if moveRightHeld {
                player.facing = 1
                if player.stamina > 0 {
                    playerMoved = attemptWalk(fighter: &player, dx: moveSpeed * dt)
                }
            }
            if playerMoved {
                player.walkPhase += dt * 11.0
                if mode != .training {
                    player.stamina = max(0, player.stamina - dt * 26.0)
                }
            }

            if aimUpHeld {
                player.aimAngleDeg = min(85, player.aimAngleDeg + dt * 52.0)
            } else if aimDownHeld {
                player.aimAngleDeg = max(-35, player.aimAngleDeg - dt * 52.0)
            }

            if isCharging {
                currentCharge += chargeDir * dt * 0.78
                if currentCharge >= 1.0 {
                    currentCharge = 1.0
                    chargeDir = -1.0
                } else if currentCharge <= 0.10 {
                    currentCharge = 0.10
                    chargeDir = 1.0
                }
            }

            if mode == .vsBot && !isCharging {
                turnElapsed += dt
                let left = max(0, 25 - Int(turnElapsed))
                if left != turnTimer { turnTimer = left }
                if turnElapsed >= 25.0 {
                    endTurnAndSwitch()
                }
            }
        }
        player.isMoving = playerMoved
        player.isAimingPose = !playerMoved

        if !matchEnded && mode == .vsBot && !isPlayerTurn && !isResolvingShot, bot != nil, bot!.isAlive {
            updateBotTurn(dt: dt)
        }

        if !pendingVolley.isEmpty {
            for i in pendingVolley.indices {
                pendingVolley[i].delay -= dt
            }
            let ready = pendingVolley.filter { $0.delay <= 0 }
            pendingVolley.removeAll { $0.delay <= 0 }
            for r in ready {
                spawnProjectileNow(ownerIsPlayer: r.ownerIsPlayer, weapon: r.weapon, power: r.power, isTeleport: r.teleport)
            }
        }

        updateFighterPhysics(&player, dt: dt)
        if var b = bot {
            updateFighterPhysics(&b, dt: dt)
            bot = b
        }

        updateProjectiles(dt: dt)
        updateFX(dt: dt)

        if !matchEnded && isResolvingShot && pendingVolley.isEmpty && projectiles.isEmpty && laserBeams.isEmpty {
            postShotDelay += dt
            if postShotDelay >= 0.65 {
                isResolvingShot = false
                checkWinLose()
                if !matchEnded {
                    if mode == .training {
                        isPlayerTurn = true
                        player.stamina = 100
                        matchBanner = nil
                    } else {
                        endTurnAndSwitch()
                    }
                }
            }
        }

        updateCamera(dt: dt, viewportSize: viewportSize)
        syncHUD()
    }

    private func attemptWalk(fighter: inout Fighter, dx: Double) -> Bool {
        let nextX = max(16.0, min(Double(terrain.width - 16), fighter.x + dx))
        let ix = Int(nextX)
        let footY = Int(fighter.y)

        if !fighter.grounded {
            if !terrain.isSolid(x: ix, y: footY - 12) {
                fighter.x = nextX
                return true
            }
            return false
        }

        for stepUp in 0...9 {
            let checkY = footY - stepUp
            if !terrain.isSolid(x: ix, y: checkY) && !terrain.isSolid(x: ix, y: checkY - 16) {
                fighter.x = nextX
                var finalY = checkY
                for _ in 1...8 {
                    if terrain.isSolid(x: ix, y: finalY + 1) {
                        break
                    }
                    finalY += 1
                }
                fighter.y = Double(finalY)
                fighter.grounded = terrain.isSolid(x: ix, y: finalY + 1)
                return true
            }
        }
        return false
    }

    private func updateFighterPhysics(_ f: inout Fighter, dt: Double) {
        if f.hitFlash > 0 { f.hitFlash = max(0, f.hitFlash - dt * 3.5) }
        if f.recoil > 0 { f.recoil = max(0, f.recoil - dt * 4.5) }
        guard f.isAlive else { return }

        let ix = Int(f.x)
        let iy = Int(f.y)

        if f.grounded && !terrain.isSolid(x: ix, y: iy + 1) && !terrain.isSolid(x: ix, y: iy + 2) {
            f.grounded = false
        }

        if !f.grounded {
            f.vy += playerGravity * dt
            let steps = max(1, Int(abs(f.vy * dt) / 2.0) + 1)
            let subDt = dt / Double(steps)
            for _ in 0..<steps {
                let ny = f.y + f.vy * subDt
                if f.vy >= 0 {
                    if terrain.isSolid(x: ix, y: Int(ny) + 1) {
                        f.y = floor(ny)
                        f.vy = 0
                        f.grounded = true
                        spawnDust(x: f.x, y: f.y, count: 4)
                        break
                    }
                } else {
                    if terrain.isSolid(x: ix, y: Int(ny) - 28) {
                        f.vy = 0
                        break
                    }
                }
                f.y = ny
            }
        }

        if f.y > Double(terrain.height + 55) {
            if mode == .training && f.isPlayer {
                let rx = terrain.findSolidSpawnX(preferredX: Int(Double(terrain.width) * 0.25))
                f.x = Double(rx)
                f.y = terrain.findSpawnY(aroundX: rx, fallbackY: 320) - 2
                f.vy = 0
                f.grounded = true
                addFloatingText(x: f.x, y: f.y - 44, text: "HỒI SINH", hex: 0x56D6F8)
            } else {
                f.hp = 0
                addFloatingText(x: f.x, y: Double(terrain.height - 40), text: "RƠI VỰC!", hex: 0xF8525E)
                checkWinLose()
            }
        }
    }

    private func updateProjectiles(dt: Double) {
        var alive: [Projectile] = []
        var anyChickyAirborne = false

        for var p in projectiles {
            p.age += dt
            p.vx += wind * 18.0 * p.weapon.windFactor(primaryGun: p.primaryGun) * dt
            p.vy += gravity * dt

            let subSteps = max(1, Int(hypot(p.vx, p.vy) * dt / 3.0) + 1)
            let subDt = dt / Double(subSteps)
            var detonated = false

            for _ in 0..<subSteps {
                p.x += p.vx * subDt
                p.y += p.vy * subDt

                let ix = Int(p.x)
                let iy = Int(p.y)

                if ix < -160 || ix > terrain.width + 160 || iy > terrain.height + 120 {
                    detonated = true
                    break
                }

                if p.weapon == .chicky && !p.isEggChild && !p.didSplit && !p.isTeleport && p.age > 0.35 && p.vy > 30 {
                    p.didSplit = true
                    detonated = true
                    for spread in [-75.0, 0.0, 75.0] {
                        alive.append(Projectile(
                            ownerIsPlayer: p.ownerIsPlayer,
                            weapon: .chicky,
                            primaryGun: p.primaryGun,
                            isTeleport: false,
                            isEggChild: true,
                            x: p.x,
                            y: p.y,
                            vx: p.vx * 0.25 + spread,
                            vy: 90.0
                        ))
                    }
                    spawnBurst(x: p.x, y: p.y, count: 12, hex: 0xFFD966, speed: 110)
                    break
                }

                if !p.isTeleport, hitFighterCheck(x: p.x, y: p.y, ownerIsPlayer: p.ownerIsPlayer, ignoreOwnerEarly: p.age < 0.22) != nil {
                    explode(
                        x: p.x,
                        y: p.y,
                        radius: p.weapon.craterRadius(primaryGun: p.primaryGun),
                        baseDamage: p.weapon.baseDamage(primaryGun: p.primaryGun),
                        ownerIsPlayer: p.ownerIsPlayer,
                        accentHex: p.weapon.accentHex(primaryGun: p.primaryGun)
                    )
                    detonated = true
                    break
                }

                if iy >= 0 && iy < terrain.height && ix >= 0 && ix < terrain.width && terrain.isSolid(x: ix, y: iy) {
                    if p.isTeleport {
                        if p.ownerIsPlayer {
                            player.x = max(18.0, min(Double(terrain.width - 18), p.x))
                            player.y = max(30.0, p.y - 4.0)
                            player.vy = 0
                            player.grounded = true
                            spawnBurst(x: player.x, y: player.y - 18, count: 16, hex: 0xF8C040, speed: 130)
                            addFloatingText(x: player.x, y: player.y - 46, text: "ĐÁP ĐẤT!", hex: 0xF8C040)
                        }
                        detonated = true
                        break
                    } else if p.weapon == .tazan && !p.bounced {
                        p.bounced = true
                        p.y -= 4
                        p.vy = -abs(p.vy) * 0.48
                        p.vx *= 0.45
                        spawnDust(x: p.x, y: p.y, count: 6)
                    } else {
                        explode(
                            x: p.x,
                            y: p.y,
                            radius: p.weapon.craterRadius(primaryGun: p.primaryGun),
                            baseDamage: p.weapon.baseDamage(primaryGun: p.primaryGun),
                            ownerIsPlayer: p.ownerIsPlayer,
                            accentHex: p.weapon.accentHex(primaryGun: p.primaryGun)
                        )
                        detonated = true
                        break
                    }
                }
            }

            if !detonated {
                p.trail.append(CGPoint(x: p.x, y: p.y))
                if p.trail.count > 16 {
                    p.trail.removeFirst()
                }
                if p.weapon == .chicky && !p.isEggChild && !p.didSplit && !p.isTeleport && p.ownerIsPlayer {
                    anyChickyAirborne = true
                }
                alive.append(p)
            }
        }

        projectiles = alive
        canSplitChicky = anyChickyAirborne
    }

    private func hitFighterCheck(x: Double, y: Double, ownerIsPlayer: Bool, ignoreOwnerEarly: Bool) -> Bool? {
        if !(ownerIsPlayer && ignoreOwnerEarly), player.isAlive {
            let dx = x - player.x
            let dy = y - (player.y - 18.0)
            if dx * dx + dy * dy <= 16.0 * 16.0 {
                return true
            }
        }
        if let b = bot, !(!ownerIsPlayer && ignoreOwnerEarly), b.isAlive {
            let dx = x - b.x
            let dy = y - (b.y - 18.0)
            if dx * dx + dy * dy <= 16.0 * 16.0 {
                return false
            }
        }
        return nil
    }

    private func explode(x: Double, y: Double, radius: Int, baseDamage: Int, ownerIsPlayer: Bool, accentHex: UInt32) {
        terrain.carveCrater(cx: Int(x), cy: Int(y), radius: radius)
        screenShake = max(screenShake, Double(radius) * 0.25)
        spawnBurst(x: x, y: y, count: 24, hex: accentHex, speed: 185)
        spawnBurst(x: x, y: y, count: 14, hex: 0xF8525E, speed: 120)
        spawnDust(x: x, y: y, count: 10)

        let attackerATK = ownerIsPlayer ? player.atkBonus : (bot?.atkBonus ?? 15)
        let luck = ownerIsPlayer ? player.luckBonus : (bot?.luckBonus ?? 0)
        let isCrit = luck > 0 && Int.random(in: 1...100) <= min(45, luck)
        let critMult = isCrit ? 1.35 : 1.0
        let blastR = Double(radius) + 22.0

        applyBlastDamage(target: &player, cx: x, cy: y, blastR: blastR, baseDmg: Int(Double(baseDamage + attackerATK) * critMult), isCrit: isCrit)
        if var b = bot {
            applyBlastDamage(target: &b, cx: x, cy: y, blastR: blastR, baseDmg: Int(Double(baseDamage + attackerATK) * critMult), isCrit: isCrit)
            bot = b
        }
    }

    private func applyBlastDamage(target: inout Fighter, cx: Double, cy: Double, blastR: Double, baseDmg: Int, isCrit: Bool) {
        guard target.isAlive else { return }
        let dist = hypot(target.x - cx, (target.y - 18.0) - cy)
        if dist > blastR { return }
        let falloff = max(0.28, 1.0 - (dist / blastR) * 0.72)
        var dmg = Int(Double(baseDmg) * falloff) - target.defense
        if target.shieldTurns > 0 {
            dmg = Int(Double(dmg) * 0.5)
        }
        dmg = max(12, dmg)
        if mode == .training && target.isPlayer {
            dmg = 0
        }
        if dmg > 0 {
            target.hp = max(0, target.hp - dmg)
            target.hitFlash = 1.0
            let label = isCrit ? "CRIT -\(dmg)!" : "-\(dmg)"
            addFloatingText(x: target.x, y: target.y - 44, text: label, hex: target.isPlayer ? 0xF8525E : 0xF8C040)
        }
    }

    private func updateBotTurn(dt: Double) {
        guard var b = bot, b.isAlive else { return }
        if !botFired && botThinkTimer <= 0 {
            let dx = player.x - b.x
            b.facing = dx >= 0 ? 1 : -1
            let solved = solveBotShot(from: b, to: player)
            botTargetAngle = solved.angle
            botPlannedPower = solved.power
            botThinkTimer = 0.01
            bot = b
        }

        botThinkTimer += dt
        let diff = botTargetAngle - b.aimAngleDeg
        b.aimAngleDeg += diff * min(1.0, dt * 6.0)
        bot = b

        if !botFired && botThinkTimer >= 0.95 {
            botFired = true
            fireFromFighter(isPlayer: false, weapon: b.weapon, power: botPlannedPower, isTeleport: false)
        }
    }

    private func solveBotShot(from shooter: Fighter, to target: Fighter) -> (angle: Double, power: Double) {
        var bestAngle = 42.0
        var bestPower = 0.55
        var bestDist = Double.greatestFiniteMagnitude
        let w = shooter.weapon
        let dir = target.x >= shooter.x ? 1.0 : -1.0
        let maxSpd = w.maxSpeed(primaryGun: shooter.primaryGun)
        let wf = w.windFactor(primaryGun: shooter.primaryGun)

        for angle in stride(from: 18.0, through: 74.0, by: 6.0) {
            let rad = angle * .pi / 180.0
            for pwr in stride(from: 0.28, through: 0.98, by: 0.06) {
                var sx = shooter.x + cos(rad) * dir * 24.0
                var sy = shooter.y - 18.0 - sin(rad) * 24.0
                var vx = cos(rad) * dir * pwr * maxSpd
                var vy = -sin(rad) * pwr * maxSpd
                let stepDt = 0.045
                for _ in 0..<85 {
                    vx += wind * 18.0 * wf * stepDt
                    vy += gravity * stepDt
                    sx += vx * stepDt
                    sy += vy * stepDt
                    let d = hypot(sx - target.x, sy - (target.y - 18.0))
                    if d < bestDist {
                        bestDist = d
                        bestAngle = angle
                        bestPower = pwr
                    }
                    if sx < -50 || sx > Double(terrain.width + 50) || sy > Double(terrain.height + 50) {
                        break
                    }
                    if sy >= 0 && terrain.isSolid(x: Int(sx), y: Int(sy)) {
                        break
                    }
                }
            }
        }
        let scatter = loadout.botDifficulty.scatterPct
        let jitteredPower = max(0.20, min(1.0, bestPower + Double.random(in: -scatter...scatter)))
        let jitteredAngle = max(12.0, min(80.0, bestAngle + Double.random(in: -3.5...3.5)))
        return (jitteredAngle, jitteredPower)
    }

    private func endTurnAndSwitch() {
        if mode == .training {
            isPlayerTurn = true
            player.stamina = 100
            return
        }
        isPlayerTurn.toggle()
        turnElapsed = 0
        turnTimer = 25
        wind = randomWind()
        if isPlayerTurn {
            player.stamina = 100
            if player.shieldTurns > 0 { player.shieldTurns -= 1 }
            matchBanner = "LƯỢT CỦA BẠN"
        } else {
            if var b = bot {
                b.stamina = 100
                if b.shieldTurns > 0 { b.shieldTurns -= 1 }
                bot = b
            }
            botThinkTimer = 0
            botFired = false
            matchBanner = "LƯỢT BOT"
        }
    }

    private func checkWinLose() {
        if mode == .training || matchEnded { return }
        if !player.isAlive {
            matchEnded = true
            playerWon = false
            matchBanner = "THẤT BẠI"
            loadout.matches += 1
            saveLoadout()
        } else if let b = bot, !b.isAlive {
            matchEnded = true
            playerWon = true
            matchBanner = "CHIẾN THẮNG!"
            loadout.wins += 1
            loadout.matches += 1
            saveLoadout()
        }
    }

    private func spawnBurst(x: Double, y: Double, count: Int, hex: UInt32, speed: Double) {
        for _ in 0..<count {
            let ang = Double.random(in: 0..<(Double.pi * 2))
            let spd = Double.random(in: (speed * 0.25)...speed)
            particles.append(Particle(
                x: x,
                y: y,
                vx: cos(ang) * spd,
                vy: sin(ang) * spd - 35.0,
                life: Double.random(in: 0.25...0.55),
                maxLife: 0.55,
                size: Double.random(in: 3.0...7.0),
                hex: hex,
                gravity: 240.0
            ))
        }
    }

    private func spawnDust(x: Double, y: Double, count: Int) {
        for _ in 0..<count {
            particles.append(Particle(
                x: x + Double.random(in: -10...10),
                y: y - 2,
                vx: Double.random(in: -35...35),
                vy: Double.random(in: -48...(-12)),
                life: Double.random(in: 0.28...0.52),
                maxLife: 0.52,
                size: Double.random(in: 3.0...6.0),
                hex: 0x9BA3B4,
                gravity: 60.0
            ))
        }
    }

    private func addFloatingText(x: Double, y: Double, text: String, hex: UInt32) {
        floatingTexts.append(FloatingText(x: x, y: y, vy: -36.0, text: text, hex: hex, life: 1.05, maxLife: 1.05))
    }

    private func updateFX(dt: Double) {
        particles = particles.compactMap { pt in
            var p = pt
            p.life -= dt
            if p.life <= 0 { return nil }
            p.vy += p.gravity * dt
            p.x += p.vx * dt
            p.y += p.vy * dt
            return p
        }
        floatingTexts = floatingTexts.compactMap { ft in
            var f = ft
            f.life -= dt
            if f.life <= 0 { return nil }
            f.y += f.vy * dt
            return f
        }
        laserBeams = laserBeams.compactMap { lb in
            var l = lb
            l.life -= dt
            if l.life <= 0 { return nil }
            return l
        }
    }

    private func updateCamera(dt: Double, viewportSize: CGSize) {
        var targetX = camX
        var targetY = camY
        if let p = projectiles.first {
            targetX = p.x
            targetY = p.y
            manualPanOffset = .zero
        } else if cameraFollowAuto {
            let active = (isPlayerTurn || bot == nil) ? player! : bot!
            targetX = active.x + Double(active.facing) * 55.0 + Double(manualPanOffset.x)
            targetY = active.y - 30.0 + Double(manualPanOffset.y)
        } else {
            targetX = camX + Double(manualPanOffset.x)
            targetY = camY + Double(manualPanOffset.y)
            manualPanOffset = .zero
        }

        let lerp = min(1.0, dt * 6.5)
        camX += (targetX - camX) * lerp
        camY += (targetY - camY) * lerp

        let vw = max(320.0, Double(viewportSize.width)) / max(0.6, camZoom)
        let vh = max(200.0, Double(viewportSize.height)) / max(0.6, camZoom)
        let halfW = min(Double(terrain.width) * 0.5, vw * 0.5)
        let halfH = min(Double(terrain.height) * 0.5, vh * 0.5)
        camX = max(halfW, min(Double(terrain.width) - halfW, camX))
        camY = max(halfH, min(Double(terrain.height) - halfH, camY))
    }

    private func syncHUD() {
        guard let p = player else { return }
        if playerHP != p.hp { playerHP = p.hp }
        if playerMaxHP != p.maxHP { playerMaxHP = p.maxHP }
        if playerShield != p.shieldTurns { playerShield = p.shieldTurns }
        if abs(aimAngleDeg - p.aimAngleDeg) > 0.5 { aimAngleDeg = p.aimAngleDeg }
        if activeWeapon != p.weapon { activeWeapon = p.weapon }
        if abs(stamina - p.stamina) > 1.0 { stamina = p.stamina }
        if activeItems != p.items { activeItems = p.items }
        if let b = bot {
            if botHP != b.hp { botHP = b.hp }
            if botMaxHP != b.maxHP { botMaxHP = b.maxHP }
            if botShield != b.shieldTurns { botShield = b.shieldTurns }
        }
    }
}
