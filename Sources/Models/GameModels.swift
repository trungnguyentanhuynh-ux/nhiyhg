import Foundation
import CoreGraphics

enum AppScreen: Equatable {
    case charCreate
    case mapSelect
    case battle
}

enum GameMode: String, Codable, CaseIterable {
    case vsBot
    case training

    var title: String {
        switch self {
        case .vsBot: return "ĐẤU BOT"
        case .training: return "SÂN TẬP"
        }
    }
}

enum BotDifficulty: String, Codable, CaseIterable, Identifiable {
    case easy
    case normal
    case hard

    var id: String { rawValue }

    var label: String {
        switch self {
        case .easy: return "DỄ"
        case .normal: return "VỪA"
        case .hard: return "KHÓ"
        }
    }

    var scatterPct: Double {
        switch self {
        case .easy: return 0.13
        case .normal: return 0.06
        case .hard: return 0.025
        }
    }
}

// Exact starter hairs from GameLogic.dll ($kfj::.cctor & $kfj::$TRn[0])
struct StarterHair: Identifiable, Equatable {
    let id: Int
    let name: String
    let headPartId: Int

    static let all: [StarterHair] = [
        StarterHair(id: 0, name: "Tóc xanh", headPartId: 0),
        StarterHair(id: 1, name: "Tóc đen", headPartId: 6),
        StarterHair(id: 2, name: "Tóc cam", headPartId: 11),
        StarterHair(id: 3, name: "Tóc lá cây", headPartId: 16),
        StarterHair(id: 4, name: "Tóc xanh dạ", headPartId: 21)
    ]
}

// Exact starter outfits from GameLogic.dll ($kfj::.cctor, $TRn[1,3,4,5], $DDJ)
struct StarterOutfit: Identifiable, Equatable {
    let id: Int
    let name: String
    let bodyPartId: Int
    let legPartId: Int
    let hatPartId: Int
    let backPartId: Int
    let bonusHP: Int
    let bonusATK: Int
    let bonusDEF: Int
    let bonusLuck: Int
    let bonusTeam: Int

    static let all: [StarterOutfit] = [
        StarterOutfit(id: 0, name: "SWAT",  bodyPartId: 8,  legPartId: 7,  hatPartId: 9,  backPartId: 10, bonusHP: 400, bonusATK: 0,  bonusDEF: 0,  bonusLuck: 0,  bonusTeam: 0),
        StarterOutfit(id: 1, name: "SAS",   bodyPartId: 2,  legPartId: 1,  hatPartId: 3,  backPartId: 4,  bonusHP: 0,   bonusATK: 20, bonusDEF: 0,  bonusLuck: 0,  bonusTeam: 0),
        StarterOutfit(id: 2, name: "SEAL",  bodyPartId: 17, legPartId: 18, hatPartId: 19, backPartId: 20, bonusHP: 0,   bonusATK: 0,  bonusDEF: 20, bonusLuck: 0,  bonusTeam: 0),
        StarterOutfit(id: 3, name: "DELTA", bodyPartId: 22, legPartId: 23, hatPartId: 24, backPartId: 25, bonusHP: 0,   bonusATK: 0,  bonusDEF: 0,  bonusLuck: 40, bonusTeam: 0),
        StarterOutfit(id: 4, name: "CYBER", bodyPartId: 12, legPartId: 13, hatPartId: 14, backPartId: 15, bonusHP: 0,   bonusATK: 0,  bonusDEF: 0,  bonusLuck: 0,  bonusTeam: 40)
    ]

    // Exact 6-slot display array matching $kfj::$DDJ + $LQZ + $ZkN in GameLogic.dll!
    func statSlots(gun: StarterGun) -> [Int] {
        return [
            bonusHP,                       // 0: Heart (SWAT = 400)
            bonusATK,                      // 1: Flame (SAS = 20)
            bonusDEF + gun.dmgPerBullet,   // 2: Target (SEAL +20 + AT 280 = 300)
            bonusLuck,                     // 3: Star (DELTA = 40)
            bonusTeam,                     // 4: Shield (CYBER = 40)
            gun.powerStat                  // 5: Power (AT 280, K98 250, MG42 350)
        ]
    }
}

// Exact starter guns from GameLogic.dll ($kfj::.cctor, $TRn[2], $LQZ, $ZkN, $YDB)
struct StarterGun: Identifiable, Equatable {
    let id: Int
    let name: String
    let gunPartId: Int
    let bulletCount: Int
    let dmgPerBullet: Int
    let powerStat: Int
    let craterRadius: Int
    let windFactor: Double
    let maxSpeed: Double
    let accentHex: UInt32
    let itemSpriteName: String

    static let all: [StarterGun] = [
        StarterGun(id: 0, name: "AT",   gunPartId: 57, bulletCount: 1, dmgPerBullet: 280, powerStat: 280, craterRadius: 30, windFactor: 1.0,  maxSpeed: 680, accentHex: 0xF8C040, itemSpriteName: "rocket2"),
        StarterGun(id: 1, name: "K98",  gunPartId: 27, bulletCount: 2, dmgPerBullet: 125, powerStat: 250, craterRadius: 20, windFactor: 0.65, maxSpeed: 760, accentHex: 0x56D6F8, itemSpriteName: "bomb"),
        StarterGun(id: 2, name: "MG42", gunPartId: 54, bulletCount: 3, dmgPerBullet: 70,  powerStat: 350, craterRadius: 16, windFactor: 0.85, maxSpeed: 730, accentHex: 0xF8525E, itemSpriteName: "specialbullet")
    ]
}

enum WeaponKind: String, Codable, CaseIterable, Identifiable {
    case primary
    case rocket
    case tazan
    case lazer
    case chicky

    var id: String { rawValue }

    func shortCode(primaryGun: StarterGun) -> String {
        switch self {
        case .primary: return primaryGun.name
        case .rocket: return "RKT"
        case .tazan: return "TZN"
        case .lazer: return "LZR"
        case .chicky: return "CHK"
        }
    }

    func baseDamage(primaryGun: StarterGun) -> Int {
        switch self {
        case .primary: return primaryGun.dmgPerBullet
        case .rocket: return 195
        case .tazan: return 320
        case .lazer: return 275
        case .chicky: return 155
        }
    }

    func craterRadius(primaryGun: StarterGun) -> Int {
        switch self {
        case .primary: return primaryGun.craterRadius
        case .rocket: return 22
        case .tazan: return 34
        case .lazer: return 18
        case .chicky: return 20
        }
    }

    func windFactor(primaryGun: StarterGun) -> Double {
        switch self {
        case .primary: return primaryGun.windFactor
        case .rocket: return 0.65
        case .tazan: return 1.3
        case .lazer: return 0.0
        case .chicky: return 0.85
        }
    }

    func maxSpeed(primaryGun: StarterGun) -> Double {
        switch self {
        case .primary: return primaryGun.maxSpeed
        case .rocket: return 740
        case .tazan: return 620
        case .lazer: return 1100
        case .chicky: return 650
        }
    }

    func projectileCount(primaryGun: StarterGun) -> Int {
        switch self {
        case .primary: return primaryGun.bulletCount
        case .rocket: return 2
        default: return 1
        }
    }

    func accentHex(primaryGun: StarterGun) -> UInt32 {
        switch self {
        case .primary: return primaryGun.accentHex
        case .rocket: return 0xF8525E
        case .tazan: return 0x40E894
        case .lazer: return 0x56D6F8
        case .chicky: return 0xFFD966
        }
    }

    func itemSpriteName(primaryGun: StarterGun) -> String {
        switch self {
        case .primary: return primaryGun.itemSpriteName
        case .rocket: return "rocket2"
        case .tazan: return "daodat"
        case .lazer: return "laser"
        case .chicky: return "trungvang"
        }
    }
}

enum BattleItem: String, Codable, CaseIterable, Identifiable {
    case heal
    case doubleShot
    case shield
    case teleport

    var id: String { rawValue }

    var label: String {
        switch self {
        case .heal: return "HP+"
        case .doubleShot: return "x2"
        case .shield: return "KHIÊN"
        case .teleport: return "BAY"
        }
    }

    var initialCount: Int { 2 }

    var accentHex: UInt32 {
        switch self {
        case .heal: return 0x40E894
        case .doubleShot: return 0xF8525E
        case .shield: return 0x56D6F8
        case .teleport: return 0xF8C040
        }
    }
}

struct PlayerLoadout: Codable, Equatable {
    var callsign: String = ""
    var hairIndex: Int = 2      // Default: Tóc cam (matches original video)
    var outfitIndex: Int = 0    // Default: SWAT
    var gunIndex: Int = 0       // Default: AT
    var selectedMapIndex: Int = 0
    var botDifficulty: BotDifficulty = .normal
    var wins: Int = 0
    var matches: Int = 0

    var displayName: String {
        let trimmed = callsign.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "CHIẾN BINH" : trimmed
    }

    var hair: StarterHair {
        StarterHair.all[max(0, min(StarterHair.all.count - 1, hairIndex))]
    }

    var outfit: StarterOutfit {
        StarterOutfit.all[max(0, min(StarterOutfit.all.count - 1, outfitIndex))]
    }

    var gun: StarterGun {
        StarterGun.all[max(0, min(StarterGun.all.count - 1, gunIndex))]
    }
}

struct MapChoice: Identifiable, Equatable {
    let id: String
    let name: String
    let w: Int
    let h: Int
    let bgId: Int
    let isOriginal: Bool
    let originalIndex: Int?
    let brickCount: Int
    let hasRealBricks: Bool
    let styleIndex: Int

    static let fallbackMaps: [MapChoice] = [
        MapChoice(id: "fb_0", name: "Cây cầu băng", w: 960, h: 600, bgId: 6, isOriginal: false, originalIndex: nil, brickCount: 0, hasRealBricks: false, styleIndex: 0),
        MapChoice(id: "fb_1", name: "Đồi Cát", w: 1050, h: 640, bgId: 1, isOriginal: false, originalIndex: nil, brickCount: 0, hasRealBricks: false, styleIndex: 1),
        MapChoice(id: "fb_2", name: "Căn Cứ Đêm", w: 1020, h: 640, bgId: 11, isOriginal: false, originalIndex: nil, brickCount: 0, hasRealBricks: false, styleIndex: 2)
    ]
}

struct Fighter {
    var isPlayer: Bool
    var name: String
    var x: Double
    var y: Double
    var vx: Double = 0
    var vy: Double = 0
    var facing: Int = 1
    var aimAngleDeg: Double = 22
    var grounded: Bool = false
    var isMoving: Bool = false
    var isAimingPose: Bool = true
    var hp: Int
    var maxHP: Int
    var atkBonus: Int
    var defense: Int
    var luckBonus: Int
    var shieldTurns: Int = 0
    var primaryGun: StarterGun
    var weapon: WeaponKind = .primary
    var stamina: Double = 100
    var walkPhase: Double = 0
    var hitFlash: Double = 0
    var recoil: Double = 0
    var lastPower: Double = 0.52
    var headPartId: Int
    var bodyPartId: Int
    var legPartId: Int
    var backPartId: Int
    var gunPartId: Int
    var items: [BattleItem: Int]

    var isAlive: Bool { hp > 0 }
}

struct Projectile {
    var ownerIsPlayer: Bool
    var weapon: WeaponKind
    var primaryGun: StarterGun
    var isTeleport: Bool
    var isEggChild: Bool
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var age: Double = 0
    var bounced: Bool = false
    var didSplit: Bool = false
    var trail: [CGPoint] = []
}

struct Particle {
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var life: Double
    var maxLife: Double
    var size: Double
    var hex: UInt32
    var gravity: Double
}

struct FloatingText {
    var x: Double
    var y: Double
    var vy: Double
    var text: String
    var hex: UInt32
    var life: Double
    var maxLife: Double
}

struct LaserBeamFX {
    var x1: Double
    var y1: Double
    var x2: Double
    var y2: Double
    var life: Double
    var maxLife: Double
}
