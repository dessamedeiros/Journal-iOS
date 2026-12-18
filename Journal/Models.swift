import Foundation
import SwiftData
import SwiftUI
import UIKit

// MARK: - Blocos do texto (texto, foto, adesivo, áudio, música)

struct Block: Codable, Identifiable, Hashable {
    enum Kind: String, Codable { case text, photo, sticker, audio, music }
    var id = UUID()
    var kind: Kind
    var text = ""
    var file: String? = nil
    var caption = ""
    var stickers: [String] = []
    var url = ""
    var label = ""
    var musicKind = ""

    static func t(_ s: String = "") -> Block { Block(kind: .text, text: s) }
}

// MARK: - Página do diário

@Model
final class JournalEntry {
    var uid: UUID = UUID()
    var date: Date = Date()
    var title: String = ""
    var feelingKeys: [String] = []
    var categoryKeys: [String] = []
    var coverPreset: String = "ceu"
    var coverFile: String? = nil
    var blocksData: Data = Data()
    var isCapsule: Bool = false
    var unlockDate: Date? = nil
    var sealed: Bool = false
    var created: Date = Date()
    var updated: Date = Date()

    init(date: Date = .now, title: String = "") {
        self.uid = UUID()
        self.date = date
        self.title = title
        self.coverPreset = coverPresets.randomElement()?.key ?? "ceu"
        self.blocksData = (try? JSONEncoder().encode([Block.t()])) ?? Data()
        self.created = .now
        self.updated = .now
    }

    var blocks: [Block] {
        get { (try? JSONDecoder().decode([Block].self, from: blocksData)) ?? [Block.t()] }
        set {
            blocksData = (try? JSONEncoder().encode(newValue)) ?? Data()
            updated = .now
        }
    }

    var plainText: String {
        blocks.filter { $0.kind == .text }.map(\.text).joined(separator: " ")
            .components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
    }

    var isEmpty: Bool {
        title.trimmed.isEmpty && feelingKeys.isEmpty &&
            !blocks.contains { $0.kind != .text || !$0.text.trimmed.isEmpty }
    }

    var isLocked: Bool { isCapsule && sealed && (unlockDate ?? .distantPast) > .now }
    var isVisible: Bool { !isEmpty && !isLocked }
}

// MARK: - Registro rápido (post-it)

@Model
final class QuickNote {
    var uid: UUID = UUID()
    var at: Date = Date()
    var text: String = ""
    var photoFile: String? = nil
    var rate: Int = 0
    var feelingKeys: [String] = []

    init(text: String, photoFile: String?, rate: Int, feelingKeys: [String]) {
        self.uid = UUID()
        self.at = .now
        self.text = text
        self.photoFile = photoFile
        self.rate = rate
        self.feelingKeys = feelingKeys
    }
}

// MARK: - Sentimentos e categorias criados por você

@Model
final class CustomFeeling {
    var key: String = ""
    var name: String = ""
    var hex: String = "B9A7D8"
    var created: Date = Date()
    init(key: String, name: String, hex: String) {
        self.key = key
        self.name = name
        self.hex = hex
        self.created = .now
    }
}

@Model
final class CustomCategory {
    var key: String = ""
    var name: String = ""
    var created: Date = Date()
    init(key: String, name: String) {
        self.key = key
        self.name = name
        self.created = .now
    }
}

// MARK: - Biblioteca (padrões + personalizados), passada pelo ambiente

struct Library {
    var feelings: [Feeling]
    var categories: [JCategory]
    func feeling(_ k: String) -> Feeling? { feelings.first { $0.key == k } }
    func category(_ k: String) -> JCategory? { categories.first { $0.key == k } }
}

private struct LibraryKey: EnvironmentKey {
    static let defaultValue = Library(feelings: defaultFeelings, categories: defaultCategories)
}

extension EnvironmentValues {
    var library: Library {
        get { self[LibraryKey.self] }
        set { self[LibraryKey.self] = newValue }
    }
}

// MARK: - Estado do app (aba atual e navegação)

enum JTab: String, CaseIterable, Identifiable {
    case inicio, rapido, arquivo, categorias, memorias, humor, inspiracao, capsula, busca
    var id: String { rawValue }
    var title: String {
        switch self {
        case .inicio: return "Início"
        case .rapido: return "Rápido"
        case .arquivo: return "Arquivo"
        case .categorias: return "Categorias"
        case .memorias: return "Memórias"
        case .humor: return "Humor"
        case .inspiracao: return "Inspiração"
        case .capsula: return "Cápsula do tempo"
        case .busca: return "Busca"
        }
    }
}

struct CategoryRoute: Hashable { let key: String }

@Observable
final class AppState {
    var tab: JTab = .inicio
    var path = NavigationPath()
    var quickRate = 0
}

// MARK: - Fotos e áudios guardados no aparelho

enum MediaStore {
    static var dir: URL {
        let u = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Media", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    static func url(_ name: String) -> URL { dir.appendingPathComponent(name) }

    static func save(_ data: Data, ext: String) -> String? {
        let name = UUID().uuidString + "." + ext
        do { try data.write(to: url(name)); return name } catch { return nil }
    }

    static func delete(_ name: String?) {
        guard let name, !name.isEmpty else { return }
        try? FileManager.default.removeItem(at: url(name))
        cache.removeObject(forKey: name as NSString)
        thumbs.removeObject(forKey: name as NSString)
    }

    private static let cache = NSCache<NSString, UIImage>()
    private static let thumbs = NSCache<NSString, UIImage>()

    static func image(_ name: String?) -> UIImage? {
        guard let name, !name.isEmpty else { return nil }
        if let c = cache.object(forKey: name as NSString) { return c }
        guard let img = UIImage(contentsOfFile: url(name).path) else { return nil }
        cache.setObject(img, forKey: name as NSString)
        return img
    }

    /// Versão pequena, para listas e grades
    static func thumb(_ name: String?) -> UIImage? {
        guard let name, !name.isEmpty else { return nil }
        if let c = thumbs.object(forKey: name as NSString) { return c }
        guard let img = UIImage(contentsOfFile: url(name).path) else { return nil }
        let k = min(1, 700 / max(img.size.width, img.size.height))
        let t = img.preparingThumbnail(of: CGSize(width: img.size.width * k, height: img.size.height * k)) ?? img
        thumbs.setObject(t, forKey: name as NSString)
        return t
    }

    /// Diminui a foto e converte para JPEG
    static func jpeg(_ data: Data, maxSide: CGFloat) -> Data? {
        guard let img = UIImage(data: data) else { return nil }
        let s = img.size
        let k = min(1, maxSide / max(s.width, s.height))
        let size = CGSize(width: (s.width * k).rounded(), height: (s.height * k).rounded())
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let out = UIGraphicsImageRenderer(size: size, format: fmt).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        return out.jpegData(compressionQuality: 0.86)
    }
}

// MARK: - Criar e apagar páginas

extension ModelContext {
    @discardableResult
    func newEntry(date: Date = .now, title: String = "", categories: [String] = [], capsule: Bool = false) -> JournalEntry {
        let e = JournalEntry(date: date, title: title)
        e.categoryKeys = categories
        if capsule {
            e.isCapsule = true
            e.unlockDate = D.add(.year, 1, to: .now)
            e.coverPreset = "noite"
        }
        insert(e)
        return e
    }

    func deleteEntry(_ e: JournalEntry) {
        for b in e.blocks { MediaStore.delete(b.file) }
        MediaStore.delete(e.coverFile)
        delete(e)
    }
}

// MARK: - Spotify

enum Spotify {
    struct Info { let kind: String; let type: String; let id: String }
    static func parse(_ s: String) -> Info? {
        let kinds = ["track": "música", "playlist": "playlist", "album": "álbum", "episode": "episódio", "show": "podcast", "artist": "artista"]
        if let re = try? NSRegularExpression(pattern: "open\\.spotify\\.com/(?:intl-[a-z]+/)?(track|playlist|album|episode|show|artist)/([A-Za-z0-9]+)"),
           let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
           let r1 = Range(m.range(at: 1), in: s), let r2 = Range(m.range(at: 2), in: s) {
            let type = String(s[r1])
            return Info(kind: kinds[type] ?? "link", type: type, id: String(s[r2]))
        }
        if s.hasPrefix("https://spotify.link/") { return Info(kind: "link", type: "", id: "") }
        return nil
    }
    static func embedURL(_ s: String) -> URL? {
        guard let i = parse(s), !i.type.isEmpty else { return nil }
        return URL(string: "https://open.spotify.com/embed/\(i.type)/\(i.id)")
    }
}
