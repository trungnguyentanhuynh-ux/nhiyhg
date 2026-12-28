import SwiftUI

enum PlanetType: Int, CaseIterable, Codable, Identifiable {
    case earth = 0
    case namek = 1
    case saiyan = 2

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .earth: return "TRÁI ĐẤT"
        case .namek: return "NAMEK"
        case .saiyan: return "XAYDA"
        }
    }

    var shortName: String {
        switch self {
        case .earth: return "Trái Đất"
        case .namek: return "Namek"
        case .saiyan: return "Xayda"
        }
    }

    var starterHouseName: String {
        switch self {
        case .earth: return "Nhà ông Gohan"
        case .namek: return "Nhà Moori"
        case .saiyan: return "Nhà Paragus"
        }
    }

    var starterVillageName: String {
        switch self {
        case .earth: return "Làng Aru"
        case .namek: return "Làng Mori"
        case .saiyan: return "Làng Kakarot"
        }
    }

    var npcName: String {
        switch self {
        case .earth: return "Ông Gohan"
        case .namek: return "Ông Moori"
        case .saiyan: return "Ông Paragus"
        }
    }

    var badgeColor: Color {
        switch self {
        case .earth: return Color(red: 0.16, green: 0.56, blue: 0.94)
        case .namek: return Color(red: 0.22, green: 0.74, blue: 0.28)
        case .saiyan: return Color(red: 0.84, green: 0.22, blue: 0.24)
        }
    }

    var auraColor: Color {
        switch self {
        case .earth: return Color(red: 0.26, green: 0.72, blue: 1.0)
        case .namek: return Color(red: 0.30, green: 0.90, blue: 0.42)
        case .saiyan: return Color(red: 0.78, green: 0.32, blue: 0.96)
        }
    }

    var defaultPlaceholderName: String {
        switch self {
        case .earth: return "gohan123"
        case .namek: return "octieu123"
        case .saiyan: return "cadic123"
        }
    }

    var starterOutfitDescription: String {
        switch self {
        case .earth: return "Áo vải 3 lỗ, Quần vải đen"
        case .namek: return "Áo sợi len, Quần sợi len"
        case .saiyan: return "Áo vải thô, Quần vải thô"
        }
    }

    var statRatings: StatRating {
        switch self {
        case .earth:
            return StatRating(attack: 6, hp: 6, ki: 5, speed: 7, crit: 5)
        case .namek:
            return StatRating(attack: 4, hp: 7, ki: 7, speed: 4, crit: 5)
        case .saiyan:
            return StatRating(attack: 8, hp: 5, ki: 3, speed: 6, crit: 7)
        }
    }

    var baseHP: Int {
        switch self {
        case .earth: return 200
        case .namek: return 220
        case .saiyan: return 180
        }
    }

    var baseKI: Int {
        switch self {
        case .earth: return 100
        case .namek: return 200
        case .saiyan: return 100
        }
    }

    var baseDamage: Int {
        switch self {
        case .earth: return 15
        case .namek: return 12
        case .saiyan: return 20
        }
    }
}

struct StatRating: Codable, Equatable {
    let attack: Int
    let hp: Int
    let ki: Int
    let speed: Int
    let crit: Int
}

enum HairStyleID: String, CaseIterable, Codable, Identifiable {
    case gohan
    case krillin
    case yamcha
    case octieu
    case piccolo
    case kami
    case cadic
    case radic
    case kakalot

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .gohan: return "Gohan"
        case .krillin: return "Krillin"
        case .yamcha: return "Yamcha"
        case .octieu: return "Ốc Tiêu"
        case .piccolo: return "Piccolo"
        case .kami: return "Kami"
        case .cadic: return "Cadic"
        case .radic: return "Radic"
        case .kakalot: return "Kakalot"
        }
    }

    var planet: PlanetType {
        switch self {
        case .gohan, .krillin, .yamcha: return .earth
        case .octieu, .piccolo, .kami: return .namek
        case .cadic, .radic, .kakalot: return .saiyan
        }
    }

    var nroHeadPartID: Int {
        switch self {
        case .gohan: return 0
        case .krillin: return 1
        case .yamcha: return 2
        case .octieu: return 3
        case .piccolo: return 4
        case .kami: return 5
        case .cadic: return 6
        case .radic: return 7
        case .kakalot: return 8
        }
    }

    static func styles(for planet: PlanetType) -> [HairStyleID] {
        allCases.filter { $0.planet == planet }
    }
}

struct SkillTemplate: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let subtitle: String
    let symbol: String
    let kiCost: Int
    let colorHex: String
}

struct NROItem: Identifiable, Codable, Equatable {
    let id: Int
    let name: String
    let category: String
    let partID: Int
    let statText: String
    let requiredPower: Int
    var quantity: Int
    var isEquipped: Bool
}

struct PlayerCharacter: Codable, Equatable {
    var name: String
    var planet: PlanetType
    var hair: HairStyleID
    var hp: Int
    var maxHP: Int
    var ki: Int
    var maxKI: Int
    var power: Int
    var potential: Int
    var gold: Int
    var gems: Int
    var questStep: Int
    var inventory: [NROItem]
    var chestItems: [NROItem]
}

enum ChibiActionState: Equatable {
    case idle
    case walk
    case fly
    case punch
    case blast
}

@MainActor
final class GameStore: ObservableObject {
    @Published var character: PlayerCharacter?
    @Published var systemLogs: [String] = []

    private let saveKey = "nro_chibi_saved_character_v1"

    init() {
        loadSavedCharacter()
    }

    func createCharacter(name: String, planet: PlanetType, hair: HairStyleID) {
        let starterItems = StarterDatabase.starterInventory(for: planet)
        let chestItems = StarterDatabase.starterChest(for: planet)
        let newChar = PlayerCharacter(
            name: name,
            planet: planet,
            hair: hair,
            hp: planet.baseHP,
            maxHP: planet.baseHP,
            ki: planet.baseKI,
            maxKI: planet.baseKI,
            power: 2000,
            potential: 2000,
            gold: 500,
            gems: 20,
            questStep: 0,
            inventory: starterItems,
            chestItems: chestItems
        )
        character = newChar
        systemLogs = [
            "[Hệ thống]: Chào mừng \(name) vào thế giới Ngọc Rồng!",
            "[Nhiệm vụ]: Hãy đến nói chuyện với \(planet.npcName) để nhận hướng dẫn."
        ]
        saveCharacter()
    }

    func appendLog(_ text: String) {
        systemLogs.append(text)
        if systemLogs.count > 20 {
            systemLogs.removeFirst(systemLogs.count - 20)
        }
    }

    func useSenzuBean() {
        guard var char = character else { return }
        if let idx = char.inventory.firstIndex(where: { $0.id == 13 && $0.quantity > 0 }) {
            char.inventory[idx].quantity -= 1
            char.hp = char.maxHP
            char.ki = char.maxKI
            character = char
            appendLog("[Đậu thần]: Đã ăn Đậu thần cấp 1, hồi đầy HP & KI!")
            saveCharacter()
        } else {
            appendLog("[Hệ thống]: Bạn đã hết Đậu thần, hãy thu hoạch ở cây đậu hoặc gặp \(char.planet.npcName).")
        }
    }

    func advanceStarterQuest() {
        guard var char = character else { return }
        if char.questStep == 0 {
            char.questStep = 1
            char.power += 500
            char.potential += 500
            if let idx = char.inventory.firstIndex(where: { $0.id == 13 }) {
                char.inventory[idx].quantity += 5
            }
            character = char
            appendLog("[Nhiệm vụ]: Hoàn thành chào hỏi \(char.planet.npcName)! +500 SM, +500 TN, +5 Đậu thần.")
            saveCharacter()
        } else if char.questStep == 1 {
            char.questStep = 2
            char.power += 1000
            char.potential += 1000
            character = char
            appendLog("[Nhiệm vụ]: Đã kiểm tra hành trang và rương đồ! Sẵn sàng ra \(char.planet.starterVillageName).")
            saveCharacter()
        }
    }

    func claimChestItem(at index: Int) {
        guard var char = character, char.chestItems.indices.contains(index) else { return }
        let item = char.chestItems.remove(at: index)
        if let existing = char.inventory.firstIndex(where: { $0.id == item.id && item.category == "Vật phẩm" }) {
            char.inventory[existing].quantity += item.quantity
        } else {
            char.inventory.append(item)
        }
        character = char
        appendLog("[Rương đồ]: Đã lấy \(item.name) vào hành trang.")
        saveCharacter()
    }

    func consumeKI(_ amount: Int) -> Bool {
        guard var char = character else { return false }
        guard char.ki >= amount else {
            appendLog("[Hệ thống]: Không đủ KI để thi triển chiêu thức!")
            return false
        }
        char.ki = max(0, char.ki - amount)
        character = char
        return true
    }

    func regenTick() {
        guard var char = character else { return }
        var changed = false
        if char.ki < char.maxKI {
            char.ki = min(char.maxKI, char.ki + 2)
            changed = true
        }
        if char.hp < char.maxHP {
            char.hp = min(char.maxHP, char.hp + 2)
            changed = true
        }
        if changed {
            character = char
        }
    }

    func deleteSavedCharacter() {
        character = nil
        UserDefaults.standard.removeObject(forKey: saveKey)
    }

    func saveCharacter() {
        guard let character else { return }
        if let encoded = try? JSONEncoder().encode(character) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }

    private func loadSavedCharacter() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let decoded = try? JSONDecoder().decode(PlayerCharacter.self, from: data) else {
            return
        }
        character = decoded
        systemLogs = ["[Hệ thống]: Chào mừng \(decoded.name) trở lại \(decoded.planet.starterHouseName)!"]
    }
}
