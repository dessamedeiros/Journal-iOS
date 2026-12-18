import CryptoKit
import Foundation
import SwiftData

/// Traz páginas, post-its e sentimentos da versão do navegador (artefato).
/// Lê Documents/Importar/journal.json e as fotos ao lado dele; a pasta só é apagada depois de tudo salvo.
/// Rodar de novo com os mesmos dados não duplica nada.
enum ArtifactImporter {
    private struct Package: Decodable {
        var entries: [Entry]
        var notes: [Note]
        var feelings: [Feel]
        var categories: [Cat]
    }
    private struct Cover: Decodable { var id: String?; var preset: String? }
    private struct Entry: Decodable {
        var id: String
        var date: String
        var title: String?
        var mood: String?
        var moods: [String]?
        var cats: [String]?
        var cover: Cover?
        var capsule: Bool?
        var unlock: String?
        var created: Double?
        var updated: Double?
        var blocks: [Item]
    }
    private struct Item: Decodable {
        var t: String
        var v: String?
        var id: String?
        var cap: String?
        var s: [String]?
        var url: String?
        var label: String?
        var kind: String?
    }
    private struct Note: Decodable {
        var id: String
        var at: Double
        var text: String?
        var photo: String?
        var rate: Int?
        var moods: [String]?
    }
    private struct Feel: Decodable { var k: String; var l: String; var c: String }
    private struct Cat: Decodable { var k: String; var l: String }

    private enum Failure: Error { case missingMedia(String) }

    private static var folder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Importar", isDirectory: true)
    }

    @MainActor
    static func runIfNeeded(_ ctx: ModelContext) {
        let json = folder.appendingPathComponent("journal.json")
        guard FileManager.default.fileExists(atPath: json.path) else { return }
        do {
            let p = try JSONDecoder().decode(Package.self, from: Data(contentsOf: json))
            try load(p, into: ctx)
            try ctx.save()
            try FileManager.default.removeItem(at: folder)
        } catch {
            ctx.rollback()
            print("Importação falhou: \(error)")
        }
    }

    @MainActor
    private static func load(_ p: Package, into ctx: ModelContext) throws {
        let feelings = Set(try ctx.fetch(FetchDescriptor<CustomFeeling>()).map(\.key))
        for f in p.feelings where !feelings.contains(f.k) {
            ctx.insert(CustomFeeling(key: f.k, name: f.l, hex: f.c.replacingOccurrences(of: "#", with: "")))
        }
        let cats = Set(try ctx.fetch(FetchDescriptor<CustomCategory>()).map(\.key))
        for c in p.categories where !cats.contains(c.k) {
            ctx.insert(CustomCategory(key: c.k, name: c.l))
        }

        let entries = Set(try ctx.fetch(FetchDescriptor<JournalEntry>()).map(\.uid))
        for x in p.entries where !entries.contains(uid(x.id)) {
            let blocks = try x.blocks.compactMap(block)
            let e = JournalEntry(date: D.noon(D.fromKey(x.date)), title: x.title ?? "")
            e.uid = uid(x.id)
            e.feelingKeys = x.moods ?? [x.mood ?? ""].filter { !$0.isEmpty }
            e.categoryKeys = x.cats ?? []
            e.coverPreset = validPreset(x.cover?.preset ?? "ceu")
            e.coverFile = try x.cover?.id.map(media)
            e.blocks = blocks.isEmpty ? [.t()] : blocks
            if x.capsule == true, let u = x.unlock, !u.isEmpty {
                e.isCapsule = true
                e.unlockDate = D.fromKey(u)
                e.sealed = true
            }
            if let c = x.created { e.created = Date(timeIntervalSince1970: c / 1000) }
            if let u = x.updated { e.updated = Date(timeIntervalSince1970: u / 1000) }
            if !e.isEmpty { ctx.insert(e) }
        }

        let notes = Set(try ctx.fetch(FetchDescriptor<QuickNote>()).map(\.uid))
        for x in p.notes where !notes.contains(uid(x.id)) {
            let n = QuickNote(text: x.text ?? "", photoFile: try x.photo.map(media), rate: x.rate ?? 0, feelingKeys: x.moods ?? [])
            n.uid = uid(x.id)
            n.at = Date(timeIntervalSince1970: x.at / 1000)
            ctx.insert(n)
        }
    }

    private static func block(_ b: Item) throws -> Block? {
        switch b.t {
        case "text": return .t(b.v ?? "")
        case "stk": return Block(kind: .sticker, stickers: b.s ?? [])
        case "music": return Block(kind: .music, url: b.url ?? "", label: b.label ?? "", musicKind: b.kind ?? "")
        case "img", "audio":
            guard let id = b.id else { return nil }
            return Block(kind: b.t == "img" ? .photo : .audio, file: try media(id), caption: b.cap ?? "")
        default: return nil
        }
    }

    /// Copia a mídia para a pasta do app e devolve o nome do arquivo
    private static func media(_ id: String) throws -> String {
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        guard let src = files.first(where: { $0.deletingPathExtension().lastPathComponent == id }) else { throw Failure.missingMedia(id) }
        let dst = MediaStore.url(src.lastPathComponent)
        if !FileManager.default.fileExists(atPath: dst.path) { try FileManager.default.copyItem(at: src, to: dst) }
        return src.lastPathComponent
    }

    /// O mesmo id do artefato sempre vira o mesmo UUID
    private static func uid(_ id: String) -> UUID {
        let h = Array(SHA256.hash(data: Data(id.utf8)))
        return UUID(uuid: (h[0], h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8], h[9], h[10], h[11], h[12], h[13], h[14], h[15]))
    }
}
