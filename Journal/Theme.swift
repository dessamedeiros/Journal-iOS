import SwiftUI
import UIKit

// MARK: - Cores (paleta azul-pó + lavanda)

extension Color {
    init(hex: String) {
        let s = hex.replacingOccurrences(of: "#", with: "")
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        self.init(.sRGB,
                  red: Double((v >> 16) & 0xFF) / 255,
                  green: Double((v >> 8) & 0xFF) / 255,
                  blue: Double(v & 0xFF) / 255,
                  opacity: 1)
    }
    static let powder = Color(hex: "BFD7EA")
    static let sky = Color(hex: "82B8D9")
    static let lav = Color(hex: "B9A7D8")
    static let lavLight = Color(hex: "D9CFEE")
    static let navy = Color(hex: "263B5E")
    static let cloud = Color(hex: "F5F6FC")
    static let soft = Color(hex: "E3EEF7")
    static let lsoft = Color(hex: "EEE8F8")
    static let line = Color(hex: "D6DEF0")
    static let muted = Color(hex: "5E6A8E")
    static let acc = Color(hex: "6E58A0")
}

enum Theme {
    static let mix = LinearGradient(colors: [.powder, .lav], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let softMix = LinearGradient(colors: [Color(hex: "CFE1F0"), Color(hex: "DDD3F0")], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let brand = LinearGradient(colors: [Color(hex: "5E8FC0"), Color(hex: "8C72C4")], startPoint: .leading, endPoint: .trailing)
    static let night = LinearGradient(colors: [.navy, Color(hex: "4B4585")], startPoint: .topLeading, endPoint: .bottomTrailing)
}

// MARK: - Fontes

extension Font {
    /// Letra de mão redondinha (Mali)
    static func hand(_ size: CGFloat, _ weight: String = "Regular") -> Font { .custom("Mali-\(weight)", size: size) }
    /// Títulos e interface arredondados
    static func round(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight, design: .rounded) }
    static func brand(_ size: CGFloat = 26) -> Font { .custom("Pacifico-Regular", size: size) }
}

// MARK: - Dados fixos

struct Feeling: Identifiable, Hashable {
    let key: String
    let name: String
    let hex: String
    var custom = false
    var id: String { key }
    var color: Color { Color(hex: hex) }
    var isDark: Bool { ["263B5E", "4B4585", "5E8FC0"].contains(hex) }
}

struct JCategory: Identifiable, Hashable {
    let key: String
    let name: String
    var custom = false
    var id: String { key }
}

let defaultFeelings: [Feeling] = [
    Feeling(key: "alegria", name: "Alegria", hex: "82B8D9"),
    Feeling(key: "paz", name: "Paz", hex: "BFD7EA"),
    Feeling(key: "saudade", name: "Saudade", hex: "B9A7D8"),
    Feeling(key: "amor", name: "Amor", hex: "E2B6D6"),
    Feeling(key: "gratidao", name: "Gratidão", hex: "C9DCEF"),
    Feeling(key: "ansiedade", name: "Ansiedade", hex: "A79CC9"),
    Feeling(key: "cansaco", name: "Cansaço", hex: "8E9DB8"),
    Feeling(key: "tristeza", name: "Tristeza", hex: "263B5E"),
]

let swatches = ["82B8D9", "BFD7EA", "5E8FC0", "B9A7D8", "D9CFEE", "E2B6D6", "F4C7B8", "F2E2A6", "A9D3C6", "8E9DB8", "4B4585", "263B5E"]

let defaultCategories: [JCategory] = [
    ("viagem", "Viagem"), ("trabalho", "Trabalho"), ("faculdade", "Faculdade"), ("concurso", "Concurso"),
    ("textos", "Textos"), ("vida", "Vida"), ("amor", "Amor"), ("relacionamentos", "Relacionamentos"), ("amizade", "Amizade"),
].map { JCategory(key: $0.0, name: $0.1) }

struct Rate: Identifiable {
    let v: Int
    let name: String
    let dot: String
    let paper: String
    var id: Int { v }
    var short: String { name.components(separatedBy: " ").first ?? name }
    static func find(_ v: Int) -> Rate? { rates.first { $0.v == v } }
}

let rates: [Rate] = [
    Rate(v: 1, name: "Pesado", dot: "7F8BAA", paper: "CBD0E2"),
    Rate(v: 2, name: "Mais ou menos", dot: "B9A7D8", paper: "DCD2F0"),
    Rate(v: 3, name: "Ok", dot: "BFD7EA", paper: "E6EDF7"),
    Rate(v: 4, name: "Bem", dot: "82B8D9", paper: "CDE2F2"),
    Rate(v: 5, name: "Ótimo", dot: "5E8FC0", paper: "B9D6EE"),
]

struct PromptGroup: Identifiable {
    let name: String
    let prompts: [String]
    var id: String { name }
}

let promptGroups: [PromptGroup] = [
    PromptGroup(name: "Gratidão", prompts: ["Três coisas pelas quais você é grata(o) hoje.", "Um pequeno prazer que passou quase despercebido.", "Alguém que fez seu dia melhor — e como.", "O que te deixou em paz hoje?"]),
    PromptGroup(name: "Sentidos", prompts: ["Como estava o céu hoje?", "Qual música combinou com o seu dia?", "Qual cheiro, sabor ou som marcou o dia?", "Uma foto do dia e a história por trás dela."]),
    PromptGroup(name: "Reflexão", prompts: ["O que fez você sorrir hoje?", "Uma conversa que ficou na sua cabeça.", "O que você aprendeu essa semana?", "Algo que você quer deixar ir."]),
    PromptGroup(name: "Futuro", prompts: ["O que você quer lembrar daqui a um ano?", "Uma carta curta para você do futuro.", "Um sonho pequeno para este mês.", "Como seria um dia perfeito daqui a um ano?"]),
]
let allPrompts = promptGroups.flatMap { $0.prompts }

struct NamedItem: Identifiable {
    let key: String
    let name: String
    var id: String { key }
}

let coverPresets: [NamedItem] = [
    NamedItem(key: "ceu", name: "Céu de nuvens"), NamedItem(key: "entardecer", name: "Entardecer lilás"),
    NamedItem(key: "lavanda", name: "Hortênsias"), NamedItem(key: "mosquitinho", name: "Mosquitinho"),
    NamedItem(key: "xadrez", name: "Xadrez azul"), NamedItem(key: "noite", name: "Noite estrelada"),
    NamedItem(key: "gatinhos", name: "Gatinhos"),
]
func validPreset(_ k: String) -> String { coverPresets.contains { $0.key == k } ? k : "ceu" }

let stickerList: [NamedItem] = [
    NamedItem(key: "gato", name: "Gatinho"), NamedItem(key: "gatolilas", name: "Gatinho lilás"),
    NamedItem(key: "gatoazul", name: "Gatinho azul"), NamedItem(key: "gatocoracao", name: "Gatinho com coração"),
    NamedItem(key: "gatodorme", name: "Gatinho dormindo"), NamedItem(key: "gatoespia", name: "Gatinho espiando"),
    NamedItem(key: "coracao", name: "Coração"), NamedItem(key: "estrela", name: "Estrela"),
    NamedItem(key: "nuvem", name: "Nuvem"), NamedItem(key: "flor", name: "Florzinha"),
    NamedItem(key: "laco", name: "Laço"), NamedItem(key: "cafe", name: "Cafézinho"),
    NamedItem(key: "lua", name: "Lua"), NamedItem(key: "brilho", name: "Brilho"),
    NamedItem(key: "arcoiris", name: "Arco-íris"), NamedItem(key: "carta", name: "Cartinha"),
]

// MARK: - Datas em português

enum D {
    static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "pt_BR")
        c.firstWeekday = 1
        return c
    }()
    private static func f(_ format: String) -> DateFormatter {
        let d = DateFormatter()
        d.locale = Locale(identifier: "pt_BR")
        d.calendar = cal
        d.dateFormat = format
        return d
    }
    private static let longF = f("EEEE, d 'de' MMMM")
    private static let shortF = f("d MMM yyyy")
    private static let monthF = f("MMMM yyyy")
    private static let fullF = f("d 'de' MMMM 'de' yyyy")
    private static let keyF = f("yyyy-MM-dd")
    private static let timeF = f("HH:mm")
    private static let wdF = f("EEE")
    private static let monF = f("MMM")

    static func long(_ d: Date) -> String { longF.string(from: d).capFirst }
    static func short(_ d: Date) -> String { shortF.string(from: d) }
    static func month(_ d: Date) -> String { monthF.string(from: d).capFirst }
    static func full(_ d: Date) -> String { fullF.string(from: d) }
    static func key(_ d: Date) -> String { keyF.string(from: d) }
    static func fromKey(_ k: String) -> Date { keyF.date(from: k) ?? Date() }
    static func time(_ d: Date) -> String { timeF.string(from: d) }
    static func weekday(_ d: Date) -> String { wdF.string(from: d).replacingOccurrences(of: ".", with: "") }
    static func mon(_ d: Date) -> String { monF.string(from: d).replacingOccurrences(of: ".", with: "") }
    static func startOfMonth(_ d: Date) -> Date { cal.date(from: cal.dateComponents([.year, .month], from: d)) ?? d }
    static func add(_ c: Calendar.Component, _ n: Int, to d: Date) -> Date { cal.date(byAdding: c, value: n, to: d) ?? d }
    static func same(_ a: Date, _ b: Date) -> Bool { cal.isDate(a, inSameDayAs: b) }
    static func noon(_ d: Date) -> Date { cal.date(bySettingHour: 12, minute: 0, second: 0, of: d) ?? d }
    static func duration(_ t: TimeInterval) -> String {
        let s = Int(t.rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

extension String {
    var capFirst: String { prefix(1).uppercased() + dropFirst() }
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var slug: String {
        let base = folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR")).lowercased()
        let parts = base.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        return String(parts.joined(separator: "-").prefix(30))
    }
}

func plural(_ n: Int, _ one: String, _ many: String) -> String { "\(n) \(n == 1 ? one : many)" }

func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
