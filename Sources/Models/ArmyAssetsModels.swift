import Foundation

struct ArmyManifest: Codable {
    var packed: Bool
    var version: Int
    var pakFiles: [String]?
    var entryCount: Int?
    var imageCount: Int
    var partCount: Int
    var mapCount: Int
    var bigAtlasCount: Int
    var smallCount: Int?
    var brickCount: Int?
    var bgCount: Int?

    static let empty = ArmyManifest(
        packed: false,
        version: 2,
        pakFiles: [],
        entryCount: 0,
        imageCount: 0,
        partCount: 0,
        mapCount: 0,
        bigAtlasCount: 0,
        smallCount: 0,
        brickCount: 0,
        bgCount: 0
    )
}

struct ArmyPartFrame: Codable {
    var id: Int
    var dx: Int
    var dy: Int
}

struct ArmyPartData: Codable {
    var type: Int
    var frames: [ArmyPartFrame]
}

struct ArmyBigRect: Codable {
    var big: Int
    var x: Int
    var y: Int
    var w: Int
    var h: Int
}

struct ArmyMapBrick: Codable {
    var id: Int
    var x: Int
    var y: Int
}

struct ArmyRawMapData: Codable, Identifiable {
    var id: Int
    var name: String
    var bg: Int
    var mapType: Int
    var w: Int
    var h: Int
    var bricks: [ArmyMapBrick]
}
