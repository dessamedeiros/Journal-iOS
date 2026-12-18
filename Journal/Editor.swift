import SwiftUI
import SwiftData
import PhotosUI

struct Caret: Equatable {
    let id: UUID
    let loc: Int
}

enum EditorSheet: String, Identifiable {
    case cover, stickers, music, feeling, category
    var id: String { rawValue }
}

// MARK: - Página de escrever

struct EditorView: View {
    @Bindable var entry: JournalEntry
    @Environment(\.modelContext) private var ctx
    @Environment(\.library) private var lib
    @Environment(\.dismiss) private var dismiss

    @State private var blocks: [Block] = []
    @State private var loaded = false
    @State private var caret: Caret?
    @State private var sheet: EditorSheet?
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var confirmDelete = false
    @State private var deleted = false
    @State private var micDenied = false
    @StateObject private var recorder = AudioRecorder()

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ZStack(alignment: .bottomTrailing) {
                    CoverView(preset: entry.coverPreset, file: entry.coverFile).frame(height: 190)
                    Button("Trocar capa") { sheet = .cover }
                        .buttonStyle(PillButtonStyle())
                        .padding(12)
                        .padding(.bottom, 26)
                }
                paper
                    .padding(.horizontal, 12)
                    .padding(.top, -28)
            }
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.cloud)
        .safeAreaInset(edge: .bottom, spacing: 0) { tools }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(entry.isCapsule ? "Cápsula do tempo" : "Escrever").font(.round(16)).foregroundStyle(Color.navy)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Apagar página", systemImage: "trash", role: .destructive) { confirmDelete = true }
                } label: { Image(systemName: "ellipsis.circle") }
            }
        }
        .confirmationDialog("Apagar esta página?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Apagar", role: .destructive) { deletePage() }
        } message: { Text("Fotos e áudios desta página também serão apagados.") }
        .alert("Microfone bloqueado", isPresented: $micDenied) {
            Button("Ok", role: .cancel) {}
        } message: { Text("Libere o microfone para o Journal em Ajustes › Privacidade › Microfone.") }
        .onAppear {
            if !loaded { blocks = entry.blocks; loaded = true }
        }
        .onChange(of: blocks) { _, new in
            if loaded && !deleted { entry.blocks = new }
        }
        .onDisappear(perform: finish)
        .onChange(of: photoItems) { _, items in
            guard !items.isEmpty else { return }
            Task {
                for it in items {
                    if let d = try? await it.loadTransferable(type: Data.self),
                       let j = MediaStore.jpeg(d, maxSide: 2000),
                       let n = MediaStore.save(j, ext: "jpg") {
                        insert(Block(kind: .photo, file: n))
                    }
                }
                photoItems = []
            }
        }
        .sheet(item: $sheet) { s in
            switch s {
            case .cover:
                CoverPicker(title: "Capa da página",
                            selectedPreset: entry.coverFile == nil ? entry.coverPreset : nil,
                            onPreset: { k in
                                MediaStore.delete(entry.coverFile)
                                entry.coverFile = nil
                                entry.coverPreset = k
                            },
                            onPhoto: { n in
                                MediaStore.delete(entry.coverFile)
                                entry.coverFile = n
                            })
            case .stickers:
                StickerSheet { addSticker($0) }
            case .music:
                MusicSheet { insert($0) }
            case .feeling:
                FeelingSheet { k in if !entry.feelingKeys.contains(k) { entry.feelingKeys.append(k) } }
            case .category:
                CategorySheet { k in if !entry.categoryKeys.contains(k) { entry.categoryKeys.append(k) } }
            }
        }
    }

    // MARK: Folha

    private var paper: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(D.long(entry.date)).font(.hand(18)).foregroundStyle(Color.acc)
                Spacer()
                DatePicker("Data", selection: $entry.date, displayedComponents: .date)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "pt_BR"))
            }
            if entry.isCapsule {
                HStack {
                    Text("Abre em").font(.round(15, .bold))
                    DatePicker("Abre em", selection: unlockBinding, in: D.add(.day, 1, to: .now)..., displayedComponents: .date)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "pt_BR"))
                    Spacer()
                }
                .foregroundStyle(Color.navy)
                .card(Color.lsoft, radius: 16, padding: 10)
            }
            TextField(entry.isCapsule ? "Querida(o) eu do futuro…" : "Dê um título ao seu dia", text: $entry.title, axis: .vertical)
                .font(.round(28))
                .foregroundStyle(Color.navy)

            Text("Sentimentos").font(.round(14, .bold)).foregroundStyle(Color.muted)
            FlowLayout(spacing: 8) {
                ForEach(lib.feelings) { f in
                    Chip(label: f.name, color: f.color, on: entry.feelingKeys.contains(f.key)) { toggle(&entry.feelingKeys, f.key) }
                }
                Chip(label: "+ Sentimento", dashed: true) { sheet = .feeling }
            }
            Text("Categorias").font(.round(14, .bold)).foregroundStyle(Color.muted)
            FlowLayout(spacing: 8) {
                ForEach(lib.categories) { c in
                    Chip(label: c.name, on: entry.categoryKeys.contains(c.key)) { toggle(&entry.categoryKeys, c.key) }
                }
                Chip(label: "+ Categoria", dashed: true) { sheet = .category }
            }

            VStack(alignment: .leading, spacing: 12) {
                ForEach($blocks) { $b in
                    blockView($b)
                }
            }
            .padding(.top, 6)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(alignment: .topLeading) {
            Image("cat_peek").resizable().scaledToFit().frame(width: 76).offset(x: 16, y: -48).allowsHitTesting(false)
        }
    }

    private var unlockBinding: Binding<Date> {
        Binding(get: { entry.unlockDate ?? D.add(.year, 1, to: .now) }, set: { entry.unlockDate = $0 })
    }

    @ViewBuilder
    private func blockView(_ b: Binding<Block>) -> some View {
        let id = b.wrappedValue.id
        switch b.wrappedValue.kind {
        case .text:
            GrowingTextView(text: b.text, placeholder: placeholder(for: id)) { loc in
                caret = Caret(id: id, loc: loc)
            }
        case .photo:
            PhotoBlockView(block: b) { remove(id) }
        case .sticker:
            StickerBlockView(block: b) { remove(id) }
        case .audio:
            AudioBlockView(block: b) { remove(id) }
        case .music:
            MusicBlockView(block: b) { remove(id) }
        }
    }

    private func placeholder(for id: UUID) -> String {
        if blocks.first(where: { $0.kind == .text })?.id == id {
            return entry.title.isEmpty ? allPrompts[D.cal.component(.day, from: .now) % allPrompts.count] : "Escreva aqui…"
        }
        return "Continue escrevendo…"
    }

    // MARK: Barra de ferramentas

    private var tools: some View {
        HStack(spacing: 6) {
            PhotosPicker(selection: $photoItems, maxSelectionCount: 10, matching: .images) {
                ToolLabel(title: "Foto", icon: "photo")
            }
            Button { sheet = .stickers } label: { ToolLabel(title: "Adesivo", icon: "face.smiling") }
            Button { toggleRecord() } label: {
                ToolLabel(title: recorder.isRecording ? D.duration(recorder.elapsed) : "Gravar",
                          icon: recorder.isRecording ? "stop.circle.fill" : "mic",
                          live: recorder.isRecording)
            }
            Button { sheet = .music } label: { ToolLabel(title: "Música", icon: "music.note") }
            Button { hideKeyboard() } label: { ToolLabel(title: "Teclado", icon: "keyboard.chevron.compact.down") }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(
            Theme.mix
                .clipShape(UnevenRoundedRectangle(cornerRadii: .init(topLeading: 22, topTrailing: 22)))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: Ações

    private func toggle(_ arr: inout [String], _ k: String) {
        if let i = arr.firstIndex(of: k) { arr.remove(at: i) } else { arr.append(k) }
    }

    /// Insere um bloco onde está o cursor, dividindo o texto em dois
    private func insert(_ nb: Block) {
        if let c = caret, let i = blocks.firstIndex(where: { $0.id == c.id }), blocks[i].kind == .text {
            let ns = blocks[i].text as NSString
            let loc = min(c.loc, ns.length)
            var before = ns.substring(to: loc)
            var after = ns.substring(from: loc)
            while before.hasSuffix("\n") { before.removeLast() }
            while after.hasPrefix("\n") { after.removeFirst() }
            let afterBlock = Block.t(after)
            var replacement: [Block] = []
            if !before.isEmpty || i == 0 {
                var keep = blocks[i]
                keep.text = before
                replacement.append(keep)
            }
            replacement.append(nb)
            replacement.append(afterBlock)
            blocks.replaceSubrange(i...i, with: replacement)
            caret = Caret(id: afterBlock.id, loc: 0)
        } else {
            let t = Block.t()
            blocks.append(nb)
            blocks.append(t)
            caret = Caret(id: t.id, loc: 0)
        }
    }

    private func addSticker(_ k: String) {
        if let c = caret, c.loc == 0, let i = blocks.firstIndex(where: { $0.id == c.id }), i > 0,
           blocks[i - 1].kind == .sticker, blocks[i - 1].stickers.count < 8 {
            blocks[i - 1].stickers.append(k)
        } else {
            insert(Block(kind: .sticker, stickers: [k]))
        }
    }

    private func remove(_ id: UUID) {
        guard let i = blocks.firstIndex(where: { $0.id == id }) else { return }
        let b = blocks.remove(at: i)
        if b.kind == .photo || b.kind == .audio { MediaStore.delete(b.file) }
        if i > 0, i < blocks.count, blocks[i - 1].kind == .text, blocks[i].kind == .text {
            blocks[i - 1].text = [blocks[i - 1].text, blocks[i].text].filter { !$0.isEmpty }.joined(separator: "\n")
            blocks.remove(at: i)
        }
        if !blocks.contains(where: { $0.kind == .text }) { blocks.append(.t()) }
        caret = nil
    }

    private func toggleRecord() {
        if recorder.isRecording {
            if let f = recorder.stop() { insert(Block(kind: .audio, file: f)) }
        } else {
            Task {
                let ok = await recorder.start()
                if !ok { micDenied = true }
            }
        }
    }

    private func deletePage() {
        deleted = true
        let e = entry
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { ctx.deleteEntry(e) }
    }

    private func finish() {
        if recorder.isRecording, let f = recorder.stop() { insert(Block(kind: .audio, file: f)); entry.blocks = blocks }
        guard !deleted else { return }
        let e = entry
        if e.isEmpty {
            deleted = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { ctx.deleteEntry(e) }
        } else if e.isCapsule {
            e.sealed = true
        }
    }
}

struct ToolLabel: View {
    let title: String
    let icon: String
    var live = false
    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: icon).font(.system(size: 18, weight: .semibold))
            Text(title).font(.round(12, .bold)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .foregroundStyle(live ? Color.white : Color.navy)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background(live ? Color.navy : Color.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Blocos

struct PhotoBlockView: View {
    @Binding var block: Block
    let onRemove: () -> Void
    var body: some View {
        VStack(spacing: 6) {
            if let img = MediaStore.image(block.file) {
                Image(uiImage: img).resizable().scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                Text("Foto indisponível").font(.round(14)).foregroundStyle(Color.muted)
            }
            TextField("Escreva uma legenda", text: $block.caption, axis: .vertical)
                .font(.hand(16))
                .foregroundStyle(Color.acc)
                .multilineTextAlignment(.center)
        }
        .overlay(alignment: .topTrailing) { RemoveButton(action: onRemove).padding(8) }
    }
}

struct StickerBlockView: View {
    @Binding var block: Block
    let onEmpty: () -> Void
    @State private var selected: Int?
    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(Array(block.stickers.enumerated()), id: \.offset) { i, k in
                Image("stk_" + k).resizable().scaledToFit()
                    .frame(width: 78, height: 78)
                    .padding(3)
                    .background(selected == i ? Color.lsoft : Color.clear, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(alignment: .topTrailing) {
                        if selected == i {
                            Button {
                                block.stickers.remove(at: i)
                                selected = nil
                                if block.stickers.isEmpty { onEmpty() }
                            } label: {
                                Image(systemName: "xmark.circle.fill").font(.system(size: 24))
                                    .foregroundStyle(.white, Color.navy)
                            }
                            .offset(x: 8, y: -8)
                            .accessibilityLabel("Tirar adesivo")
                        }
                    }
                    .onTapGesture { selected = selected == i ? nil : i }
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

struct AudioBlockView: View {
    @Binding var block: Block
    let onRemove: () -> Void
    @StateObject private var player: AudioPlayback

    init(block: Binding<Block>, onRemove: @escaping () -> Void) {
        self._block = block
        self.onRemove = onRemove
        self._player = StateObject(wrappedValue: AudioPlayback(file: block.wrappedValue.file ?? ""))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Button { player.toggle() } label: {
                    Image(systemName: player.playing ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 44)).foregroundStyle(Color.navy)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(player.playing ? "Pausar" : "Tocar")
                VStack(alignment: .leading, spacing: 2) {
                    Text("Nota de voz").font(.round(16))
                    Text(D.duration(player.duration)).font(.round(13, .medium)).opacity(0.8)
                }
                Spacer()
            }
            TextField("Sobre este áudio", text: $block.caption, axis: .vertical).font(.hand(16))
        }
        .foregroundStyle(Color.navy)
        .padding(14)
        .padding(.trailing, 30)
        .background(Theme.mix, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(alignment: .topTrailing) { RemoveButton(action: onRemove).padding(8) }
    }
}

struct MusicBlockView: View {
    @Binding var block: Block
    let onRemove: () -> Void
    @State private var showPlayer = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Vinyl()
                VStack(alignment: .leading, spacing: 2) {
                    Text(block.label).font(.round(16)).foregroundStyle(.white)
                    Text("Spotify · \(block.musicKind)").font(.round(12, .medium)).foregroundStyle(.white.opacity(0.8))
                }
                Spacer(minLength: 34)
            }
            HStack(spacing: 8) {
                if Spotify.embedURL(block.url) != nil {
                    Button(showPlayer ? "Esconder player" : "Tocar aqui") { showPlayer.toggle() }
                        .buttonStyle(PillButtonStyle())
                }
                if let u = URL(string: block.url) {
                    Link("Abrir no Spotify", destination: u).buttonStyle(PillButtonStyle())
                }
            }
            if showPlayer, let e = Spotify.embedURL(block.url) {
                SpotifyEmbed(url: e)
                    .frame(height: block.musicKind == "música" || block.musicKind == "episódio" ? 152 : 352)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(14)
        .background(Theme.night, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(alignment: .topTrailing) { RemoveButton(action: onRemove).padding(8) }
    }
}

// MARK: - Folhas (adesivos, música, sentimento, categoria)

struct StickerSheet: View {
    let onPick: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                Text("Toque para colar onde está o cursor. Pode escolher vários.")
                    .font(.round(14, .medium)).foregroundStyle(Color.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 78), spacing: 10)], spacing: 10) {
                    ForEach(stickerList) { s in
                        Button { onPick(s.key) } label: {
                            Image("stk_" + s.key).resizable().scaledToFit()
                                .padding(8)
                                .frame(maxWidth: .infinity)
                                .frame(height: 84)
                                .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(s.name)
                    }
                }
            }
            .padding(16)
            .background(Color.lsoft)
            .navigationTitle("Adesivos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Pronto") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}

struct MusicSheet: View {
    let onAdd: (Block) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var url = ""
    @State private var name = ""
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("https://open.spotify.com/…", text: $url)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Nome (ex.: Playlist da viagem)", text: $name)
                } header: {
                    Text("Link do Spotify")
                } footer: {
                    Text("No Spotify, toque em Compartilhar › Copiar link e cole aqui. Pode ser música, álbum, playlist ou podcast.")
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle("Música")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Adicionar", action: add).bold() }
            }
            .onAppear {
                if let s = UIPasteboard.general.string, Spotify.parse(s) != nil { url = s }
            }
        }
        .presentationDetents([.medium])
    }

    private func add() {
        let u = url.trimmed
        guard let info = Spotify.parse(u) else {
            error = "Cole um link do Spotify que comece com https://open.spotify.com/"
            return
        }
        let label = name.trimmed.isEmpty ? info.kind.capFirst + " do dia" : name.trimmed
        onAdd(Block(kind: .music, url: u, label: label, musicKind: info.kind))
        dismiss()
    }
}

struct FeelingSheet: View {
    let onCreate: (String) -> Void
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \CustomFeeling.created) private var customs: [CustomFeeling]
    @State private var name = ""
    @State private var hex = swatches[3]

    var body: some View {
        NavigationStack {
            Form {
                Section("Novo sentimento") {
                    TextField("Ex.: Esperança, Orgulho, Nostalgia…", text: $name)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(swatches, id: \.self) { h in
                            Circle().fill(Color(hex: h)).frame(width: 36, height: 36)
                                .overlay(Circle().stroke(Color.navy, lineWidth: hex == h ? 3 : 0))
                                .onTapGesture { hex = h }
                                .accessibilityLabel("Cor")
                                .accessibilityAddTraits(hex == h ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 6)
                }
                if !customs.isEmpty {
                    Section {
                        ForEach(customs) { c in
                            HStack {
                                Circle().fill(Color(hex: c.hex)).frame(width: 14, height: 14)
                                Text(c.name)
                            }
                        }
                        .onDelete { idx in idx.forEach { ctx.delete(customs[$0]) } }
                    } header: { Text("Seus sentimentos") } footer: { Text("Deslize para a esquerda para apagar.") }
                }
            }
            .navigationTitle("Sentimento")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fechar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Adicionar") {
                        let f = CustomFeeling(key: "m" + UUID().uuidString.prefix(8).lowercased(), name: String(name.trimmed.prefix(24)), hex: hex)
                        ctx.insert(f)
                        onCreate(f.key)
                        dismiss()
                    }
                    .bold()
                    .disabled(name.trimmed.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct CategorySheet: View {
    let onCreate: (String) -> Void
    @Environment(\.modelContext) private var ctx
    @Environment(\.library) private var lib
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \CustomCategory.created) private var customs: [CustomCategory]
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Nova categoria") {
                    TextField("Ex.: Receitas, Terapia, Sonhos…", text: $name)
                }
                if !customs.isEmpty {
                    Section {
                        ForEach(customs) { c in Text(c.name) }
                            .onDelete { idx in idx.forEach { ctx.delete(customs[$0]) } }
                    } header: { Text("Suas categorias") } footer: { Text("Deslize para a esquerda para apagar.") }
                }
            }
            .navigationTitle("Categoria")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fechar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Adicionar") {
                        if let k = CategorySheet.create(name: name, lib: lib, ctx: ctx) { onCreate(k) }
                        dismiss()
                    }
                    .bold()
                    .disabled(name.trimmed.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// Cria a categoria (ou devolve a que já tem esse nome)
    static func create(name: String, lib: Library, ctx: ModelContext) -> String? {
        let n = String(name.trimmed.prefix(28))
        guard !n.isEmpty else { return nil }
        if let ex = lib.categories.first(where: { $0.name.lowercased() == n.lowercased() }) { return ex.key }
        var k = n.slug.isEmpty ? "cat" : n.slug
        if lib.category(k) != nil { k += "-" + UUID().uuidString.prefix(4).lowercased() }
        ctx.insert(CustomCategory(key: k, name: n))
        return k
    }
}
