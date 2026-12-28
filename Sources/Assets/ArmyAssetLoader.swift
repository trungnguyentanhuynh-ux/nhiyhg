import Foundation
import UIKit
import CoreGraphics

final class ArmyAssetLoader {
    static let shared = ArmyAssetLoader()

    private struct PakSlice {
        let pakIndex: Int
        let offset: Int
        let length: Int
    }

    private(set) var manifest: ArmyManifest = .empty
    private(set) var parts: [ArmyPartData] = []
    private(set) var imageRects: [ArmyBigRect?] = []
    private(set) var rawMaps: [ArmyRawMapData] = []
    private(set) var availableMaps: [MapChoice] = MapChoice.fallbackMaps

    private var baseURL: URL?
    private var pakBuffers: [Data] = []
    private var pakIndex: [String: PakSlice] = [:]
    private var availableBgPaths: [String] = []

    private var bigAtlases: [Int: CGImage] = [:]
    private var spriteCache: [Int: CGImage] = [:]
    private var missingSpriteIds: Set<Int> = []
    private var fileImageCache: [String: CGImage] = [:]
    private var uiImageCache: [String: UIImage] = [:]
    private var loaded = false

    var isOriginalPacked: Bool {
        manifest.packed && (!parts.isEmpty || !rawMaps.isEmpty || !bigAtlases.isEmpty)
    }

    func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true

        guard let resURL = Bundle.main.resourceURL?.appendingPathComponent("ArmyRes") else {
            return
        }
        baseURL = resURL

        let manifestURL = resURL.appendingPathComponent("manifest.json")
        if let mData = try? Data(contentsOf: manifestURL),
           let m = try? JSONDecoder().decode(ArmyManifest.self, from: mData) {
            manifest = m
        }

        guard manifest.packed else { return }

        mountPakArchives(resURL: resURL)

        if let pData = readEntryData("data/parts.json"),
           let p = try? JSONDecoder().decode([ArmyPartData].self, from: pData) {
            parts = p
        }

        if let iData = readEntryData("data/images.json"),
           let imgs = try? JSONDecoder().decode([ArmyBigRect?].self, from: iData) {
            imageRects = imgs
        }

        if let mpData = readEntryData("data/maps.json"),
           let mps = try? JSONDecoder().decode([ArmyRawMapData].self, from: mpData) {
            rawMaps = mps
            buildMapChoices()
        }

        for bigIdx in 0..<8 {
            if let cg = assetImage(relPath: "Big/Big\(bigIdx).png") {
                bigAtlases[bigIdx] = cg
            }
        }
    }

    private func buildMapChoices() {
        guard !rawMaps.isEmpty else {
            availableMaps = MapChoice.fallbackMaps
            return
        }
        var list: [MapChoice] = rawMaps.enumerated().map { idx, mp in
            let uniqueBricks = Set(mp.bricks.map { $0.id })
            let matchedCount = uniqueBricks.filter { pakIndex["brick/\($0).png"] != nil }.count
            let allReal = !uniqueBricks.isEmpty && matchedCount == uniqueBricks.count
            let resolvedBg = resolveThemeId(for: mp.mapType)
            return MapChoice(
                id: "orig_\(mp.id)_\(idx)",
                name: mp.name.isEmpty ? "Map \(mp.id)" : mp.name,
                w: max(500, min(1800, mp.w)),
                h: max(350, min(1100, mp.h)),
                bgId: resolvedBg,
                isOriginal: true,
                originalIndex: idx,
                brickCount: mp.bricks.count,
                hasRealBricks: allReal,
                styleIndex: abs(mp.mapType) % 4
            )
        }
        list.sort { a, b in
            if a.hasRealBricks != b.hasRealBricks { return a.hasRealBricks }
            return (a.originalIndex ?? 0) < (b.originalIndex ?? 0)
        }
        availableMaps = list
    }

    private func resolveThemeId(for mapType: Int) -> Int {
        // Check if exact mapType layers exist in pak
        if pakIndex["bg/b\(mapType)0.png"] != nil {
            return mapType
        }
        // Map Army 3 v2 mapTypes (20..35) cleanly to matching multi-layer legacy themes (1,2,6,7,8,11,14,15,16)
        switch mapType {
        case 20: return 2    // Tropical islands / pyramids
        case 21: return 7    // Sky clouds / floating islands
        case 22: return 6    // Ice bridge / snowy mountains
        case 23: return 15   // Energy base
        case 24: return 16   // Steel base / airport
        case 25: return 8    // Mountain cliffs
        case 26: return 2    // Coconut bridge
        case 27: return 14   // Steel bridge / grid
        case 28: return 11   // Cave / dark ruins
        case 29: return 1    // Temple / desert
        default: return 6
        }
    }

    private func mountPakArchives(resURL: URL) {
        let names: [String]
        if let list = manifest.pakFiles, !list.isEmpty {
            names = list
        } else if let items = try? FileManager.default.contentsOfDirectory(atPath: resURL.path) {
            names = items.filter { $0.hasSuffix(".pak") }.sorted()
        } else {
            names = []
        }

        var bgs: [String] = []
        for pname in names {
            let url = resURL.appendingPathComponent(pname)
            guard let buf = try? Data(contentsOf: url, options: .mappedIfSafe) else { continue }
            guard buf.count >= 8 else { continue }
            let s = buf.startIndex
            guard buf[s] == 0x41, buf[s + 1] == 0x50, buf[s + 2] == 0x41, buf[s + 3] == 0x4B else {
                continue
            }
            let pakIdx = pakBuffers.count
            pakBuffers.append(buf)
            let count = Int(readUInt32LE(buf, at: s + 4))
            var pos = s + 8
            let endPos = s + buf.count

            for _ in 0..<count {
                guard pos + 2 <= endPos else { break }
                let pathLen = Int(readUInt16LE(buf, at: pos))
                pos += 2
                guard pos + pathLen + 4 <= endPos else { break }
                let pathData = buf.subdata(in: pos..<(pos + pathLen))
                pos += pathLen
                let dataLen = Int(readUInt32LE(buf, at: pos))
                pos += 4
                guard pos + dataLen <= endPos else { break }
                if let rel = String(data: pathData, encoding: .utf8) {
                    pakIndex[rel] = PakSlice(pakIndex: pakIdx, offset: pos, length: dataLen)
                    if rel.hasPrefix("bg/") && rel.hasSuffix(".png") {
                        bgs.append(rel)
                    }
                }
                pos += dataLen
            }
        }
        availableBgPaths = bgs.sorted()
    }

    private func readUInt16LE(_ data: Data, at offset: Int) -> UInt16 {
        return UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private func readUInt32LE(_ data: Data, at offset: Int) -> UInt32 {
        return UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }

    private func readEntryData(_ relPath: String) -> Data? {
        if let slice = pakIndex[relPath], slice.pakIndex < pakBuffers.count {
            let buf = pakBuffers[slice.pakIndex]
            return buf.subdata(in: slice.offset..<(slice.offset + slice.length))
        }
        guard let base = baseURL else { return nil }
        let url = base.appendingPathComponent(relPath)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try? Data(contentsOf: url)
    }

    func spriteImage(id: Int) -> CGImage? {
        guard id > 0 else { return nil }
        if let cached = spriteCache[id] {
            return cached
        }
        if missingSpriteIds.contains(id) {
            return nil
        }

        if let cg = decodeCGImage(from: readEntryData("4Small/4Small\(id).png")) {
            spriteCache[id] = cg
            return cg
        }

        if id < imageRects.count, let rect = imageRects[id], let atlas = bigAtlases[rect.big] {
            let scaleX = CGFloat(atlas.width) / 256.0
            let scaleY = CGFloat(atlas.height) / 256.0
            let cropRect = CGRect(
                x: CGFloat(rect.x) * scaleX,
                y: CGFloat(rect.y) * scaleY,
                width: CGFloat(rect.w) * scaleX,
                height: CGFloat(rect.h) * scaleY
            ).integral

            let bounds = CGRect(x: 0, y: 0, width: atlas.width, height: atlas.height)
            let safe = cropRect.intersection(bounds)
            if !safe.isEmpty, let cropped = atlas.cropping(to: safe) {
                spriteCache[id] = cropped
                return cropped
            }
        }

        missingSpriteIds.insert(id)
        return nil
    }

    func brickImage(id: Int) -> CGImage? {
        return assetImage(relPath: "brick/\(id).png")
    }

    func bgImages(bgId: Int) -> [CGImage] {
        var out: [CGImage] = []
        let theme = resolveThemeId(for: bgId)
        if theme >= 0 {
            for layer in 0..<4 {
                if let cg = assetImage(relPath: "bg/b\(theme)\(layer).png") {
                    out.append(cg)
                }
            }
        }
        if out.isEmpty {
            for fallbackTheme in [6, 11, 2, 1] {
                for layer in 0..<4 {
                    if let cg = assetImage(relPath: "bg/b\(fallbackTheme)\(layer).png") {
                        out.append(cg)
                    }
                }
                if !out.isEmpty { break }
            }
        }
        return out
    }

    // Real Cyberpunk Night City assets from out_army/hot_decrypted/x4/bg/ (b313 -> b312 -> b311 -> b310 + air31)
    func cyberLayer(index: Int) -> CGImage? {
        return assetImage(relPath: "cyber/b31\(index).png") ?? assetImage(relPath: "bg/b31\(index).png")
    }

    func cyberAirship() -> CGImage? {
        return assetImage(relPath: "cyber/air31.png") ?? assetImage(relPath: "bg/air31.png")
    }

    func cyberCar(far: Bool, index: Int) -> CGImage? {
        let safeIdx = max(0, min(4, index))
        let nm = far ? "car31f\(safeIdx)" : "car31n\(safeIdx)"
        return assetImage(relPath: "cyber/\(nm).png") ?? assetImage(relPath: "bg/\(nm).png")
    }

    func cyberHolo(index: Int) -> CGImage? {
        let names = ["holo31tank", "holo31planet", "holo31robot", "holo31trophy"]
        let nm = names[abs(index) % names.count]
        return assetImage(relPath: "cyber/\(nm).png")
    }

    func cyberFog(index: Int) -> CGImage? {
        return assetImage(relPath: "cyber/fog\(index % 2).png")
    }

    func hasRealCyberpunkBG() -> Bool {
        return cyberLayer(index: 3) != nil || cyberLayer(index: 0) != nil
    }

    func itemImage(name: String) -> CGImage? {
        return assetImage(relPath: "item/\(name).png")
    }

    func effectImage(name: String) -> CGImage? {
        return assetImage(relPath: "eff/\(name).png")
    }

    func uiImage(relPath: String) -> UIImage? {
        if let cached = uiImageCache[relPath] {
            return cached
        }
        guard let data = readEntryData(relPath), let ui = UIImage(data: data) else {
            return nil
        }
        uiImageCache[relPath] = ui
        return ui
    }

    func assetImage(relPath: String) -> CGImage? {
        if let cached = fileImageCache[relPath] {
            return cached
        }
        guard let cg = decodeCGImage(from: readEntryData(relPath)) else { return nil }
        fileImageCache[relPath] = cg
        return cg
    }

    private func decodeCGImage(from data: Data?) -> CGImage? {
        guard let data = data, let ui = UIImage(data: data), let cg = ui.cgImage else {
            return nil
        }
        return cg
    }
}
