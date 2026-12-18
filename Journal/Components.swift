import SwiftUI
import PhotosUI

// MARK: - Estilos de botão

struct PrimaryButtonStyle: ButtonStyle {
    var full = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.round(16, .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .frame(maxWidth: full ? .infinity : nil, minHeight: 48)
            .background(Color.navy, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct SoftButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.round(15, .bold))
            .foregroundStyle(Color.navy)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(Color.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.round(15, .bold))
            .foregroundStyle(Color.navy)
            .padding(.horizontal, 16)
            .frame(minHeight: 40)
            .background(Color.white.opacity(0.92), in: Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(Color.navy)
            .frame(width: 44, height: 44)
            .background(Color.lsoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - Página com rolagem

struct PageScroll<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) { content }
                .padding(16)
                .padding(.bottom, 30)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.cloud)
    }
}

struct PageHeader: View {
    let title: String
    let subtitle: String
    var kitty: String? = nil
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.round(32)).foregroundStyle(Color.navy)
                Text(subtitle).font(.round(15, .medium)).foregroundStyle(Color.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if let kitty {
                Image(kitty).resizable().scaledToFit().frame(width: 80)
            }
        }
    }
}

struct SectionTitle: View {
    let text: String
    var body: some View { Text(text).font(.round(22)).foregroundStyle(Color.navy) }
}

extension View {
    func card(radius: CGFloat = 22, padding: CGFloat = 16) -> some View {
        card(Color.white, radius: radius, padding: padding)
    }
    func card<S: ShapeStyle>(_ bg: S, radius: CGFloat = 22, padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(bg, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

// MARK: - Capa

struct CoverView: View {
    var preset: String
    var file: String?
    var thumb = false
    var body: some View {
        Color.lsoft
            .overlay {
                if let img = thumb ? MediaStore.thumb(file) : MediaStore.image(file) {
                    Image(uiImage: img).resizable().scaledToFill()
                } else {
                    Image("cover_" + validPreset(preset)).resizable().scaledToFill()
                }
            }
            .clipped()
    }
}

// MARK: - Estado vazio com gatinho

struct EmptyState: View {
    let title: String
    let text: String
    var image = "cat_sleep"
    var button: String? = nil
    var action: (() -> Void)? = nil
    var body: some View {
        VStack(spacing: 8) {
            Image(image).resizable().scaledToFit().frame(width: 140)
            Text(title).font(.hand(20, "Medium")).foregroundStyle(Color.navy).multilineTextAlignment(.center)
            Text(text).font(.round(15, .medium)).foregroundStyle(Color.muted).multilineTextAlignment(.center)
            if let button, let action {
                Button(button, action: action).buttonStyle(PrimaryButtonStyle(full: false)).padding(.top, 6)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

// MARK: - Cartão de página (capa, data e título)

struct FeelingDots: View {
    let keys: [String]
    @Environment(\.library) private var lib
    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(keys.compactMap { lib.feeling($0) }.prefix(3))) { f in
                Circle().fill(f.color).frame(width: 11, height: 11)
                    .overlay(Circle().stroke(Color.line, lineWidth: 1))
            }
        }
    }
}

struct EntryCard: View {
    let entry: JournalEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CoverView(preset: entry.coverPreset, file: entry.coverFile, thumb: true).frame(height: 104)
            VStack(alignment: .leading, spacing: 4) {
                Text(D.short(entry.date)).font(.hand(14)).foregroundStyle(Color.acc)
                HStack(alignment: .center, spacing: 6) {
                    FeelingDots(keys: entry.feelingKeys)
                    Text(entry.title.isEmpty ? "Sem título" : entry.title)
                        .font(.round(16)).foregroundStyle(Color.navy)
                        .lineLimit(2).multilineTextAlignment(.leading)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.navy.opacity(0.08), radius: 10, y: 6)
    }
}

struct EntryGrid: View {
    let entries: [JournalEntry]
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(entries) { e in
                NavigationLink(value: e) { EntryCard(entry: e) }.buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Chips e layout em fluxo

struct Chip: View {
    let label: String
    var color: Color? = nil
    var on = false
    var dashed = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let color {
                    Circle().fill(color).frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.line, lineWidth: 1))
                }
                Text(label).font(.round(15, on ? .bold : .semibold))
            }
            .padding(.horizontal, 14)
            .frame(height: 38)
            .foregroundStyle(dashed ? Color.acc : Color.navy)
            .background(on ? Color.lsoft : Color.white.opacity(0.001), in: Capsule())
            .overlay(Capsule().strokeBorder(on ? Color.lav : Color.line,
                                            style: StrokeStyle(lineWidth: on ? 2 : 1, dash: dashed ? [4, 3] : [])))
        }
        .buttonStyle(.plain)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, widest: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > 0 && x + sz.width > maxW { x = 0; y += rowH + spacing; rowH = 0 }
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowH)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > bounds.minX && x + sz.width > bounds.maxX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
        }
    }
}

// MARK: - Escala "como você está"

struct RateRow: View {
    let selected: Int
    let action: (Int) -> Void
    var body: some View {
        HStack(spacing: 6) {
            ForEach(rates) { r in
                Button { action(r.v) } label: {
                    VStack(spacing: 6) {
                        Circle().fill(Color(hex: r.dot)).frame(width: CGFloat(16 + r.v * 4), height: CGFloat(16 + r.v * 4))
                        Text(r.name).font(.round(12, .bold)).multilineTextAlignment(.center)
                            .lineLimit(2).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 80)
                    .foregroundStyle(Color.navy)
                    .background(selected == r.v ? Color.white : Color.white.opacity(0.5), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(selected == r.v ? Color.navy : .clear, lineWidth: 2))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct RemoveButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.navy)
                .frame(width: 34, height: 34)
                .background(Color.white.opacity(0.92), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Remover")
    }
}

struct Vinyl: View {
    var size: CGFloat = 56
    var body: some View {
        ZStack {
            Circle().fill(Color.navy)
            Circle().stroke(Color(hex: "1a2a45"), lineWidth: 2).padding(size * 0.18)
            Circle().stroke(Color(hex: "1a2a45"), lineWidth: 2).padding(size * 0.32)
            Circle().fill(Color.lav).frame(width: size * 0.3, height: size * 0.3)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Seletor de capa

struct CoverPicker: View {
    let title: String
    let selectedPreset: String?
    let onPreset: (String) -> Void
    let onPhoto: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var item: PhotosPickerItem?
    @State private var loading = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(coverPresets) { p in
                            Button { onPreset(p.key); dismiss() } label: {
                                VStack(alignment: .leading, spacing: 0) {
                                    CoverView(preset: p.key, file: nil).frame(height: 80)
                                    Text(p.name).font(.round(14, .bold)).foregroundStyle(Color.navy).padding(10)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.soft)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(selectedPreset == p.key ? Color.acc : .clear, lineWidth: 3))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    PhotosPicker(selection: $item, matching: .images) {
                        Label(loading ? "Carregando…" : "Usar foto minha", systemImage: "photo")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                .padding(16)
            }
            .background(Color.cloud)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fechar") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
        .onChange(of: item) { _, it in
            guard let it else { return }
            loading = true
            Task {
                if let d = try? await it.loadTransferable(type: Data.self),
                   let j = MediaStore.jpeg(d, maxSide: 2400),
                   let n = MediaStore.save(j, ext: "jpg") {
                    onPhoto(n)
                    dismiss()
                }
                loading = false
            }
        }
    }
}
