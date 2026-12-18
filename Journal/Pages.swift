import SwiftUI
import SwiftData

// MARK: - Arquivo por mês

struct ArchiveView: View {
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var ctx
    @Environment(\.library) private var lib
    @Query(sort: \JournalEntry.date, order: .reverse) private var entries: [JournalEntry]
    @State private var month = D.startOfMonth(.now)

    private var visible: [JournalEntry] { entries.filter { $0.isVisible } }
    private var months: [Date] {
        var set = Set(visible.map { D.startOfMonth($0.date) })
        set.insert(D.startOfMonth(.now))
        set.insert(month)
        return set.sorted(by: >)
    }
    private var monthEntries: [JournalEntry] { visible.filter { D.cal.isDate($0.date, equalTo: month, toGranularity: .month) } }

    var body: some View {
        PageScroll {
            PageHeader(title: "Arquivo", subtitle: "Todas as suas páginas, mês a mês. Toque num dia para abrir ou começar a página dele.", kitty: "cat_sit_blue")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(months, id: \.self) { m in
                        let n = visible.filter { D.cal.isDate($0.date, equalTo: m, toGranularity: .month) }.count
                        Button { month = m } label: {
                            HStack(spacing: 8) {
                                Text(D.month(m))
                                Text("\(n)").opacity(0.7)
                            }
                            .font(.round(15, m == month ? .bold : .semibold))
                            .foregroundStyle(Color.navy)
                            .padding(.horizontal, 14)
                            .frame(height: 40)
                            .background(m == month ? AnyShapeStyle(Theme.mix) : AnyShapeStyle(Color.soft), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            calendar
            SectionTitle(text: D.month(month))
            if monthEntries.isEmpty {
                EmptyState(title: "Nenhuma página neste mês ainda", text: "Que tal começar uma?", button: "Escrever neste mês") {
                    let d = D.cal.isDate(month, equalTo: .now, toGranularity: .month) ? Date() : D.noon(month)
                    app.path.append(ctx.newEntry(date: d))
                }
            } else {
                EntryGrid(entries: monthEntries)
            }
        }
    }

    private var calendar: some View {
        let first = D.cal.component(.weekday, from: month) - 1
        let days = D.cal.range(of: .day, in: .month, for: month)?.count ?? 30
        var byDay: [String: JournalEntry] = [:]
        for e in monthEntries.reversed() where byDay[D.key(e.date)] == nil { byDay[D.key(e.date)] = e }
        let letters = ["D", "S", "T", "Q", "Q", "S", "S"]
        return VStack(spacing: 10) {
            HStack {
                Button { month = D.add(.month, -1, to: month) } label: { Image(systemName: "chevron.left") }
                    .buttonStyle(IconButtonStyle()).accessibilityLabel("Mês anterior")
                Spacer()
                Text(D.month(month)).font(.round(18)).foregroundStyle(Color.navy)
                Spacer()
                Button { month = D.add(.month, 1, to: month) } label: { Image(systemName: "chevron.right") }
                    .buttonStyle(IconButtonStyle()).accessibilityLabel("Próximo mês")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(0..<7, id: \.self) { i in
                    Text(letters[i]).font(.round(12, .semibold)).foregroundStyle(Color.muted)
                }
                ForEach(0..<first, id: \.self) { i in
                    Color.clear.frame(height: 38).id("blank\(i)")
                }
                ForEach(1...days, id: \.self) { d in
                    let date = D.noon(D.add(.day, d - 1, to: month))
                    let e = byDay[D.key(date)]
                    let f = e.flatMap { $0.feelingKeys.first }.flatMap { lib.feeling($0) }
                    let fill: Color = e == nil ? .clear : (f?.color ?? .lavLight)
                    Button {
                        if let e { app.path.append(e) } else { app.path.append(ctx.newEntry(date: date)) }
                    } label: {
                        Text("\(d)")
                            .font(.round(14, e == nil ? .semibold : .bold))
                            .foregroundStyle(f?.isDark == true ? Color.white : Color.navy)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(Circle().fill(fill))
                            .overlay(Circle().stroke(D.cal.isDateInToday(date) ? Color.acc : .clear, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }
}

// MARK: - Categorias

struct CategoriesView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.library) private var lib
    @Query(sort: \JournalEntry.date, order: .reverse) private var entries: [JournalEntry]
    @Query(sort: \CustomCategory.created) private var customs: [CustomCategory]
    @State private var newName = ""

    var body: some View {
        let visible = entries.filter { $0.isVisible }
        PageScroll {
            PageHeader(title: "Categorias", subtitle: "Suas páginas separadas por assunto. Escolha as categorias de cada página no editor.", kitty: "cat_sit_lilac")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(lib.categories) { c in
                    let es = visible.filter { $0.categoryKeys.contains(c.key) }
                    NavigationLink(value: CategoryRoute(key: c.key)) {
                        VStack(alignment: .leading, spacing: 0) {
                            ZStack(alignment: .bottomLeading) {
                                CoverView(preset: es.first?.coverPreset ?? coverPresets[c.name.count % coverPresets.count].key,
                                          file: es.first?.coverFile, thumb: true)
                                    .frame(height: 92)
                                Text(c.name).font(.round(15)).foregroundStyle(Color.navy)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                                    .padding(.horizontal, 10).padding(.vertical, 4)
                                    .background(Color.white.opacity(0.92), in: Capsule())
                                    .padding(10)
                            }
                            Text(plural(es.count, "página", "páginas")).font(.round(13, .semibold)).foregroundStyle(Color.muted).padding(12)
                        }
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            SectionTitle(text: "Criar categoria")
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    TextField("Ex.: Receitas, Terapia, Sonhos…", text: $newName)
                        .padding(.horizontal, 12).frame(height: 44)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                        .onSubmit(create)
                    Button("Criar", action: create).buttonStyle(PrimaryButtonStyle(full: false))
                }
                if !customs.isEmpty {
                    Text("Suas categorias (toque para apagar):").font(.round(14, .medium)).foregroundStyle(Color.muted)
                    FlowLayout(spacing: 6) {
                        ForEach(customs) { c in
                            Chip(label: c.name + "  ×") { ctx.delete(c) }
                        }
                    }
                }
            }
            .card(Color.lsoft)
        }
    }

    private func create() {
        _ = CategorySheet.create(name: newName, lib: lib, ctx: ctx)
        newName = ""
    }
}

struct CategoryDetailView: View {
    let key: String
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var ctx
    @Environment(\.library) private var lib
    @Query(sort: \JournalEntry.date, order: .reverse) private var entries: [JournalEntry]

    var body: some View {
        let name = lib.category(key)?.name ?? "Categoria"
        let es = entries.filter { $0.isVisible && $0.categoryKeys.contains(key) }
        PageScroll {
            PageHeader(title: name, subtitle: plural(es.count, "página", "páginas") + " nesta categoria.", kitty: "cat_peek")
            if es.isEmpty {
                EmptyState(title: "Nada aqui ainda", text: "Abra uma página e marque a categoria “\(name)”.", button: "Escrever em \(name)") {
                    app.path.append(ctx.newEntry(categories: [key]))
                }
            } else {
                EntryGrid(entries: es)
            }
        }
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Memórias

struct MemoriesView: View {
    @Environment(\.library) private var lib
    @Query(sort: \JournalEntry.date, order: .reverse) private var entries: [JournalEntry]
    @State private var rmonth = D.startOfMonth(.now)

    var body: some View {
        let visible = entries.filter { $0.isVisible }
        let groups = memoryGroups(visible)
        let rm = visible.filter { D.cal.isDate($0.date, equalTo: rmonth, toGranularity: .month) }
        let photos: [PhotoRef] = rm.flatMap { e in e.blocks.filter { $0.kind == .photo && $0.file != nil }.map { PhotoRef(entry: e, block: $0) } }
        let songs = rm.flatMap { $0.blocks.filter { $0.kind == .music } }
        let words = rm.reduce(0) { $0 + $1.plainText.split(separator: " ").count }
        var counts: [String: Int] = [:]
        for e in rm { for k in e.feelingKeys { counts[k, default: 0] += 1 } }
        let top = counts.max { $0.value < $1.value }.flatMap { lib.feeling($0.key) }
        let ks = Array(Set(visible.map { D.startOfMonth($0.date) } + [D.startOfMonth(.now)])).sorted(by: >)

        return PageScroll {
            PageHeader(title: "Memórias", subtitle: "O que você viveu neste mesmo dia em outros tempos, e o resumo de cada mês.", kitty: "cat_sleep")
            SectionTitle(text: "Neste dia")
            if groups.isEmpty {
                EmptyState(title: "Ainda sem lembranças para hoje", text: "Quando você tiver páginas de uma semana, um mês ou um ano atrás, elas aparecem aqui.")
            } else {
                ForEach(groups) { g in
                    Text(g.title).font(.hand(20, "Medium")).foregroundStyle(Color.acc)
                    EntryGrid(entries: g.entries)
                }
            }
            SectionTitle(text: "Retrospectiva do mês")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ks, id: \.self) { m in
                        Button(D.month(m)) { rmonth = m }
                            .font(.round(15, m == rmonth ? .bold : .semibold))
                            .foregroundStyle(Color.navy)
                            .padding(.horizontal, 14).frame(height: 40)
                            .background(m == rmonth ? AnyShapeStyle(Theme.mix) : AnyShapeStyle(Color.soft), in: Capsule())
                            .buttonStyle(.plain)
                    }
                }
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                RetroTile(value: "\(rm.count)", label: rm.count == 1 ? "página" : "páginas", bg: AnyShapeStyle(Color.powder))
                RetroTile(value: "\(words)", label: "palavras", bg: AnyShapeStyle(Color.lavLight))
                RetroTile(value: "\(photos.count)", label: "fotos", bg: AnyShapeStyle(Theme.softMix))
                RetroTile(value: top?.name ?? "—", label: "sentimento do mês", bg: AnyShapeStyle(top?.color ?? Color.soft), dark: top?.isDark == true)
            }
            if !photos.isEmpty {
                Text("Fotos do mês").font(.round(18)).foregroundStyle(Color.navy)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    ForEach(Array(photos.prefix(24))) { p in
                        NavigationLink(value: p.entry) {
                            Color.clear.aspectRatio(1, contentMode: .fit)
                                .overlay { if let img = MediaStore.thumb(p.block.file) { Image(uiImage: img).resizable().scaledToFill() } }
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if !songs.isEmpty {
                Text("Trilha sonora do mês").font(.round(18)).foregroundStyle(Color.navy)
                ForEach(songs) { s in
                    if let u = URL(string: s.url) {
                        Link(destination: u) {
                            HStack(spacing: 12) {
                                Vinyl(size: 40)
                                VStack(alignment: .leading) {
                                    Text(s.label).font(.round(16)).foregroundStyle(Color.navy)
                                    Text(s.musicKind).font(.round(13, .medium)).foregroundStyle(Color.muted)
                                }
                                Spacer()
                            }
                            .card(padding: 12)
                        }
                    }
                }
            }
        }
    }

    private func memoryGroups(_ visible: [JournalEntry]) -> [MemGroup] {
        var out: [MemGroup] = []
        let week = visible.filter { D.same($0.date, D.add(.day, -7, to: .now)) }
        if !week.isEmpty { out.append(MemGroup(title: "Há uma semana", entries: week)) }
        let month = visible.filter { D.same($0.date, D.add(.month, -1, to: .now)) }
        if !month.isEmpty { out.append(MemGroup(title: "Há um mês", entries: month)) }
        for y in 1...10 {
            let d = D.add(.year, -y, to: .now)
            let es = visible.filter { D.same($0.date, d) }
            if !es.isEmpty { out.append(MemGroup(title: "Em \(D.cal.component(.year, from: d))", entries: es)) }
        }
        return out
    }
}

struct MemGroup: Identifiable {
    let title: String
    let entries: [JournalEntry]
    var id: String { title }
}

struct PhotoRef: Identifiable {
    let entry: JournalEntry
    let block: Block
    var id: UUID { block.id }
}

struct MonthRow: Identifiable {
    let m: Int
    let counts: [String: Int]
    let n: Int
    var id: Int { m }
}

struct RetroTile: View {
    let value: String
    let label: String
    let bg: AnyShapeStyle
    var dark = false
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.round(28)).lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.round(13, .bold))
        }
        .foregroundStyle(dark ? Color.white : Color.navy)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(bg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

// MARK: - Humor do ano

struct MoodView: View {
    @Environment(\.library) private var lib
    @Query(sort: \JournalEntry.date) private var entries: [JournalEntry]
    @State private var year = D.cal.component(.year, from: .now)

    var body: some View {
        let es = entries.filter { $0.isVisible && D.cal.component(.year, from: $0.date) == year }
        var byDay: [String: String] = [:]
        var totals: [String: Int] = [:]
        for e in es {
            if let f = e.feelingKeys.first(where: { lib.feeling($0) != nil }), byDay[D.key(e.date)] == nil { byDay[D.key(e.date)] = f }
            for k in e.feelingKeys { totals[k, default: 0] += 1 }
        }
        let monthsWithData: [MonthRow] = (1...12).compactMap { m in
            var c: [String: Int] = [:]
            var n = 0
            for (k, v) in byDay where k.hasPrefix(String(format: "%04d-%02d", year, m)) { c[v, default: 0] += 1; n += 1 }
            return n > 0 ? MonthRow(m: m, counts: c, n: n) : nil
        }

        return PageScroll {
            PageHeader(title: "Humor", subtitle: "Cada quadradinho é um dia do ano, pintado com o primeiro sentimento que você marcou na página.", kitty: "cat_sit_lilac")
            HStack {
                Button { year -= 1 } label: { Image(systemName: "chevron.left") }.buttonStyle(IconButtonStyle())
                Text(String(year)).font(.round(24)).foregroundStyle(Color.navy).frame(minWidth: 90)
                Button { year += 1 } label: { Image(systemName: "chevron.right") }.buttonStyle(IconButtonStyle())
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 10)], spacing: 10) {
                ForEach(lib.feelings) { f in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(totals[f.key] ?? 0)").font(.round(28))
                        Text(f.name).font(.round(13, .bold)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(f.isDark ? Color.white : Color.navy)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(f.color, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            VStack(spacing: 3) {
                ForEach(1...12, id: \.self) { m in
                    let first = D.cal.date(from: DateComponents(year: year, month: m, day: 1)) ?? .now
                    let dn = D.cal.range(of: .day, in: .month, for: first)?.count ?? 31
                    HStack(spacing: 2) {
                        Text(D.mon(first)).font(.round(11, .semibold)).foregroundStyle(Color.muted).frame(width: 28, alignment: .leading)
                        ForEach(1...31, id: \.self) { d in
                            let k = String(format: "%04d-%02d-%02d", year, m, d)
                            RoundedRectangle(cornerRadius: 2)
                                .fill(d > dn ? Color.clear : (byDay[k].flatMap { lib.feeling($0)?.color } ?? Color.soft))
                                .aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
            .card(padding: 10)
            SectionTitle(text: "Mês a mês")
            if monthsWithData.isEmpty {
                EmptyState(title: "Nenhum sentimento marcado em \(String(year))", text: "Escolha sentimentos no topo de cada página e eles aparecem aqui.")
            } else {
                VStack(spacing: 8) {
                    ForEach(monthsWithData) { row in
                        let first = D.cal.date(from: DateComponents(year: year, month: row.m, day: 1)) ?? .now
                        HStack(spacing: 10) {
                            Text(D.month(first).components(separatedBy: " ").first ?? "").font(.round(14, .semibold)).frame(width: 82, alignment: .leading)
                            GeometryReader { g in
                                HStack(spacing: 0) {
                                    ForEach(lib.feelings.filter { row.counts[$0.key] != nil }) { f in
                                        Rectangle().fill(f.color).frame(width: g.size.width * CGFloat(row.counts[f.key] ?? 0) / CGFloat(row.n))
                                    }
                                }
                            }
                            .frame(height: 22)
                            .background(Color.soft)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            Text("\(row.n)").font(.round(14, .bold)).frame(width: 26)
                        }
                        .foregroundStyle(Color.navy)
                    }
                }
            }
        }
    }
}

// MARK: - Inspiração

struct InspirationView: View {
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var ctx
    @State private var idx = D.cal.component(.day, from: .now) % allPrompts.count

    var body: some View {
        PageScroll {
            PageHeader(title: "Inspiração", subtitle: "Para os dias em que a página em branco assusta. Toque numa ideia para começar.", kitty: "cat_sit_blue")
            VStack(alignment: .leading, spacing: 14) {
                Text("Sugestão de hoje").font(.round(14, .bold))
                Text(allPrompts[idx]).font(.hand(24, "Medium")).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button { idx = (idx + 1) % allPrompts.count } label: { Image(systemName: "arrow.clockwise") }
                        .buttonStyle(IconButtonStyle()).accessibilityLabel("Outra sugestão")
                    Button("Escrever sobre isso") { write(allPrompts[idx]) }.buttonStyle(PrimaryButtonStyle())
                }
            }
            .foregroundStyle(Color.navy)
            .card(Theme.softMix, radius: 26, padding: 20)
            ForEach(promptGroups) { g in
                SectionTitle(text: g.name)
                ForEach(g.prompts, id: \.self) { p in
                    Button { write(p) } label: {
                        HStack(alignment: .firstTextBaseline) {
                            Text(p).font(.hand(17)).foregroundStyle(Color.navy).multilineTextAlignment(.leading)
                            Spacer()
                            Text("Escrever ›").font(.round(13, .bold)).foregroundStyle(Color.acc)
                        }
                        .card(radius: 20)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func write(_ p: String) { app.path.append(ctx.newEntry(title: p)) }
}

// MARK: - Cápsula do tempo

struct CapsuleView: View {
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var ctx
    @Query(sort: \JournalEntry.date, order: .reverse) private var entries: [JournalEntry]
    @State private var lockedMsg: String?

    var body: some View {
        let caps = entries.filter { $0.isCapsule && !$0.isEmpty }
        let closed = caps.filter { $0.isLocked }
        let open = caps.filter { !$0.isLocked }
        PageScroll {
            PageHeader(title: "Cápsula do tempo", subtitle: "Escreva para você do futuro. Quando você sai da página, ela fica trancada até a data escolhida.", kitty: "cat_sleep")
            Button("Escrever uma cápsula") { app.path.append(ctx.newEntry(capsule: true)) }
                .buttonStyle(PrimaryButtonStyle())
            SectionTitle(text: "Trancadas")
            if closed.isEmpty {
                EmptyState(title: "Nenhuma cápsula trancada", text: "Escreva uma carta e escolha quando ela pode ser aberta.")
            } else {
                ForEach(closed) { e in
                    Button { lockedMsg = "Esta cápsula abre em \(D.full(e.unlockDate ?? .now))." } label: {
                        capsuleCard(e, locked: true)
                    }
                    .buttonStyle(.plain)
                }
            }
            if !open.isEmpty {
                SectionTitle(text: "Já abertas")
                ForEach(open) { e in
                    NavigationLink(value: e) { capsuleCard(e, locked: false) }.buttonStyle(.plain)
                }
            }
        }
        .alert("Ainda não!", isPresented: Binding(get: { lockedMsg != nil }, set: { if !$0 { lockedMsg = nil } })) {
            Button("Tá bom", role: .cancel) {}
        } message: { Text(lockedMsg ?? "") }
    }

    private func capsuleCard(_ e: JournalEntry, locked: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                if locked { Image(systemName: "lock.fill") }
                Text(e.title.isEmpty ? "Carta para o futuro" : e.title).font(.round(19))
            }
            Text((locked ? "Abre em " : "Aberta em ") + D.full(e.unlockDate ?? .now)).font(.hand(18))
            Text("Escrita em " + D.full(e.date)).font(.round(13, .medium)).opacity(0.85)
        }
        .foregroundStyle(locked ? Color.white : Color.navy)
        .card(locked ? AnyShapeStyle(Theme.night) : AnyShapeStyle(Theme.mix), radius: 22, padding: 20)
    }
}

// MARK: - Busca

struct SearchView: View {
    @Environment(\.library) private var lib
    @Query(sort: \JournalEntry.date, order: .reverse) private var entries: [JournalEntry]
    @State private var q = ""
    @FocusState private var focused: Bool

    var body: some View {
        let t = q.trimmed.lowercased()
        let results = t.isEmpty ? [] : entries.filter { $0.isVisible && matches($0, t) }
        PageScroll {
            PageHeader(title: "Busca", subtitle: "Procure em títulos, textos, legendas, músicas, sentimentos e categorias.", kitty: "cat_peek")
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.muted)
                TextField("Palavra, música, lugar…", text: $q).focused($focused).submitLabel(.search)
            }
            .padding(.horizontal, 14).frame(height: 50)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
            if !t.isEmpty {
                if results.isEmpty {
                    EmptyState(title: "Nada encontrado", text: "Tente outra palavra.")
                } else {
                    Text(plural(results.count, "resultado", "resultados")).font(.hand(18)).foregroundStyle(Color.acc)
                    EntryGrid(entries: results)
                }
            }
        }
        .onAppear { focused = true }
    }

    private func matches(_ e: JournalEntry, _ t: String) -> Bool {
        var parts = [e.title, e.plainText]
        for b in e.blocks { parts.append(b.caption); parts.append(b.label) }
        parts += e.categoryKeys.compactMap { lib.category($0)?.name }
        parts += e.feelingKeys.compactMap { lib.feeling($0)?.name }
        return parts.joined(separator: " ").lowercased().contains(t)
    }
}
