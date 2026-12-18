import SwiftUI
import SwiftData
import PhotosUI

// MARK: - Início

struct HomeView: View {
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var ctx
    @Query(sort: \JournalEntry.date, order: .reverse) private var entries: [JournalEntry]
    @Query private var notes: [QuickNote]
    @AppStorage("bannerPreset") private var bannerPreset = "ceu"
    @AppStorage("bannerFile") private var bannerFile = ""
    @State private var showCover = false

    private var visible: [JournalEntry] { entries.filter { $0.isVisible } }
    private var todayEntry: JournalEntry? { visible.first { D.cal.isDateInToday($0.date) } }

    private var streak: Int {
        let days = Set(visible.map { D.key($0.date) })
        var d = Date()
        if !days.contains(D.key(d)) { d = D.add(.day, -1, to: d) }
        var n = 0
        while days.contains(D.key(d)) { n += 1; d = D.add(.day, -1, to: d) }
        return n
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ZStack(alignment: .topTrailing) {
                    CoverView(preset: bannerPreset, file: bannerFile.isEmpty ? nil : bannerFile).frame(height: 210)
                    Button("Trocar capa") { showCover = true }.buttonStyle(PillButtonStyle()).padding(12)
                }
                head.padding(.horizontal, 16).padding(.top, -64)
                quick.padding(.horizontal, 16)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        SectionTitle(text: "Últimas páginas")
                        Spacer()
                        if visible.count > 6 {
                            Button("Ver o arquivo ›") { app.tab = .arquivo }.font(.round(15, .bold)).foregroundStyle(Color.acc)
                        }
                    }
                    if visible.isEmpty {
                        EmptyState(title: "Seu primeiro dia começa aqui",
                                   text: "Escreva, coloque fotos no meio do texto, adesivos, áudios e a música do momento.",
                                   button: "Escrever hoje") { openToday() }
                    } else {
                        EntryGrid(entries: Array(visible.prefix(6)))
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 30)
        }
        .background(Color.cloud)
        .sheet(isPresented: $showCover) {
            CoverPicker(title: "Capa do Journal",
                        selectedPreset: bannerFile.isEmpty ? bannerPreset : nil,
                        onPreset: { k in
                            MediaStore.delete(bannerFile)
                            bannerFile = ""
                            bannerPreset = k
                        },
                        onPhoto: { n in
                            MediaStore.delete(bannerFile)
                            bannerFile = n
                        })
        }
    }

    private var head: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Journal").font(.round(34)).foregroundStyle(Color.navy)
            Text(D.long(.now)).font(.hand(18)).foregroundStyle(Color.acc)
            HStack(spacing: 8) {
                Stat(value: streak, label: "dias seguidos", bg: AnyShapeStyle(Color.powder))
                Stat(value: visible.filter { D.cal.isDate($0.date, equalTo: .now, toGranularity: .month) }.count,
                     label: "neste mês", bg: AnyShapeStyle(Color.lavLight))
                Stat(value: visible.count, label: "páginas no total", bg: AnyShapeStyle(Theme.softMix))
            }
            Button(todayEntry == nil ? "Escrever hoje" : "Continuar a página de hoje") { openToday() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.navy.opacity(0.1), radius: 16, y: 8)
        .overlay(alignment: .topTrailing) {
            Image("cat_peek").resizable().scaledToFit().frame(width: 92).offset(x: -18, y: -58)
        }
    }

    private var quick: some View {
        let n = notes.filter { D.cal.isDateInToday($0.at) }.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Como você está agora?").font(.round(19))
                Spacer()
                Button(n > 0 ? plural(n, "registro hoje", "registros hoje") + " ›" : "Registro rápido ›") { app.tab = .rapido }
                    .font(.round(14, .bold))
            }
            .foregroundStyle(Color.navy)
            RateRow(selected: 0) { v in
                app.quickRate = v
                app.tab = .rapido
            }
        }
        .card(Theme.softMix, radius: 24)
    }

    private func openToday() {
        if let e = todayEntry { app.path.append(e) } else { app.path.append(ctx.newEntry()) }
    }
}

struct Stat: View {
    let value: Int
    let label: String
    let bg: AnyShapeStyle
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(value)").font(.round(24))
            Text(label).font(.round(12, .semibold)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Color.navy)
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 74, alignment: .topLeading)
        .background(bg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Registro rápido (post-its)

struct QuickView: View {
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var ctx
    @Environment(\.library) private var lib
    @Query(sort: \QuickNote.at, order: .reverse) private var notes: [QuickNote]
    @State private var text = ""
    @State private var rate = 0
    @State private var feelings: [String] = []
    @State private var item: PhotosPickerItem?
    @State private var photo: String?
    @State private var loadingPhoto = false
    @State private var toDelete: QuickNote?

    private let rotations: [Double] = [-2, 1.6, -1, 2.2, -1.6, 0.8]

    var body: some View {
        PageScroll {
            PageHeader(title: "Registro rápido", subtitle: "Uma frase, uma foto e como você está. Vira um post-it no mural.", kitty: "stk_gatocoracao")
            composer
            SectionTitle(text: "Seus últimos 7 dias")
            week
            wall
        }
        .onAppear {
            if app.quickRate > 0 { rate = app.quickRate; app.quickRate = 0 }
        }
        .onChange(of: item) { _, it in
            guard let it else { return }
            loadingPhoto = true
            Task {
                if let d = try? await it.loadTransferable(type: Data.self),
                   let j = MediaStore.jpeg(d, maxSide: 1400),
                   let n = MediaStore.save(j, ext: "jpg") {
                    MediaStore.delete(photo)
                    photo = n
                }
                loadingPhoto = false
                item = nil
            }
        }
        .confirmationDialog("Apagar este registro?",
                            isPresented: Binding(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }),
                            titleVisibility: .visible) {
            Button("Apagar", role: .destructive) {
                if let n = toDelete { MediaStore.delete(n.photoFile); ctx.delete(n) }
                toDelete = nil
            }
        }
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("Uma frase sobre agora…", text: $text, axis: .vertical)
                .lineLimit(3...8)
                .font(.hand(19))
                .foregroundStyle(Color.navy)
                .padding(12)
                .background(Color.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            HStack(spacing: 12) {
                PhotosPicker(selection: $item, matching: .images) {
                    Label(loadingPhoto ? "Carregando…" : (photo == nil ? "Pôr uma foto" : "Trocar foto"), systemImage: "photo")
                }
                .buttonStyle(SoftButtonStyle())
                if let img = MediaStore.thumb(photo) {
                    Image(uiImage: img).resizable().scaledToFill().frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(alignment: .topTrailing) {
                            Button { MediaStore.delete(photo); photo = nil } label: {
                                Image(systemName: "xmark.circle.fill").font(.system(size: 22))
                                    .foregroundStyle(.white, Color.navy)
                            }
                            .offset(x: 8, y: -8)
                        }
                }
            }
            Text("Como você está se sentindo?").font(.round(15, .bold))
            RateRow(selected: rate) { v in rate = rate == v ? 0 : v }
            Text("Sentimentos (opcional)").font(.round(15, .bold))
            FlowLayout(spacing: 8) {
                ForEach(lib.feelings) { f in
                    Chip(label: f.name, color: f.color, on: feelings.contains(f.key)) {
                        if let i = feelings.firstIndex(of: f.key) { feelings.remove(at: i) } else { feelings.append(f.key) }
                    }
                }
            }
            Button("Colar no mural") { post() }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(text.trimmed.isEmpty && photo == nil)
                .opacity(text.trimmed.isEmpty && photo == nil ? 0.5 : 1)
        }
        .foregroundStyle(Color.navy)
        .card(Theme.softMix, radius: 26, padding: 16)
    }

    private var week: some View {
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { i in
                let day = D.add(.day, i - 6, to: .now)
                let ns = notes.filter { D.same($0.at, day) && $0.rate > 0 }
                let avg = ns.isEmpty ? 0 : Int((Double(ns.map(\.rate).reduce(0, +)) / Double(ns.count)).rounded())
                let r = Rate.find(avg)
                VStack(spacing: 6) {
                    Text(i == 6 ? "hoje" : D.weekday(day)).font(.round(12, .semibold)).foregroundStyle(Color.muted)
                    if let r {
                        Circle().fill(Color(hex: r.dot)).frame(width: 30, height: 30)
                    } else {
                        Circle().strokeBorder(Color.line, style: StrokeStyle(lineWidth: 2, dash: [4, 3])).frame(width: 30, height: 30)
                    }
                    Text(r?.short ?? "—").font(.round(12, .bold)).foregroundStyle(Color.navy).lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .card(padding: 12)
    }

    @ViewBuilder private var wall: some View {
        if notes.isEmpty {
            EmptyState(title: "Seu mural está vazio", text: "Escreva uma frase ou escolha uma foto acima e cole o primeiro post-it.")
        } else {
            let groups = Dictionary(grouping: notes) { D.key($0.at) }
            ForEach(groups.keys.sorted(by: >), id: \.self) { k in
                Text(dayTitle(k)).font(.hand(22, "Medium")).foregroundStyle(Color.acc).padding(.top, 4)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 22) {
                    ForEach(Array((groups[k] ?? []).enumerated()), id: \.element.uid) { i, n in
                        PostIt(note: n, rotation: rotations[(i + (Int(k.suffix(2)) ?? 0)) % rotations.count]) { toDelete = n }
                    }
                }
                .padding(.top, 8)
            }
        }
    }

    private func dayTitle(_ k: String) -> String {
        let d = D.fromKey(k)
        if D.cal.isDateInToday(d) { return "Hoje" }
        if D.cal.isDateInYesterday(d) { return "Ontem" }
        return D.long(d)
    }

    private func post() {
        let n = QuickNote(text: text.trimmed, photoFile: photo, rate: rate, feelingKeys: feelings)
        ctx.insert(n)
        text = ""; rate = 0; feelings = []; photo = nil
        hideKeyboard()
    }
}

struct PostIt: View {
    let note: QuickNote
    let rotation: Double
    let onDelete: () -> Void
    @Environment(\.library) private var lib

    var body: some View {
        let r = Rate.find(note.rate)
        VStack(alignment: .leading, spacing: 8) {
            if let img = MediaStore.thumb(note.photoFile) {
                Color.clear.aspectRatio(1, contentMode: .fit)
                    .overlay(Image(uiImage: img).resizable().scaledToFill())
                    .clipped()
                    .border(Color.white, width: 5)
            }
            if !note.text.isEmpty {
                Text(note.text).font(.hand(16, "Medium")).fixedSize(horizontal: false, vertical: true)
            }
            let fs = note.feelingKeys.compactMap { lib.feeling($0) }
            if !fs.isEmpty {
                FlowLayout(spacing: 4) {
                    ForEach(fs) { f in
                        Text(f.name).font(.round(11, .bold))
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(Color.white.opacity(0.6), in: Capsule())
                    }
                }
            }
            Spacer(minLength: 0)
            HStack {
                Text(D.time(note.at))
                Spacer()
                if let r { Text(r.name).bold().lineLimit(1).minimumScaleFactor(0.7) }
            }
            .font(.round(12, .semibold))
        }
        .foregroundStyle(Color.navy)
        .padding(.top, 24)
        .padding([.horizontal, .bottom], 10)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .background(Color(hex: r?.paper ?? "EEF2F9"),
                    in: UnevenRoundedRectangle(cornerRadii: .init(topLeading: 3, bottomLeading: 3, bottomTrailing: 18, topTrailing: 3)))
        .overlay(alignment: .top) {
            Rectangle().fill(Color.white.opacity(0.7)).frame(width: 70, height: 22).rotationEffect(.degrees(-3)).offset(y: -10)
        }
        .overlay(alignment: .topTrailing) {
            Button(action: onDelete) {
                Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.navy)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Apagar registro")
        }
        .shadow(color: Color.navy.opacity(0.15), radius: 8, y: 8)
        .rotationEffect(.degrees(rotation))
    }
}
