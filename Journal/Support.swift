import SwiftUI
import UIKit
import AVFoundation
import WebKit

// MARK: - Caixa de texto que cresce e mantém o cursor sempre visível

struct GrowingTextView: UIViewRepresentable {
    @Binding var text: String
    var placeholder: String
    var onCaret: (Int) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.isScrollEnabled = false
        tv.backgroundColor = .clear
        tv.font = UIFont(name: "Mali-Regular", size: 18) ?? .systemFont(ofSize: 18)
        tv.textColor = UIColor(Color.navy)
        tv.tintColor = UIColor(Color.acc)
        tv.textContainerInset = UIEdgeInsets(top: 4, left: 0, bottom: 4, right: 0)
        tv.textContainer.lineFragmentPadding = 0
        tv.delegate = context.coordinator
        tv.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        tv.text = text

        let ph = UILabel()
        ph.font = tv.font
        ph.textColor = UIColor(Color.muted).withAlphaComponent(0.7)
        ph.numberOfLines = 0
        ph.translatesAutoresizingMaskIntoConstraints = false
        tv.addSubview(ph)
        NSLayoutConstraint.activate([
            ph.topAnchor.constraint(equalTo: tv.topAnchor, constant: 4),
            ph.leadingAnchor.constraint(equalTo: tv.leadingAnchor),
            ph.widthAnchor.constraint(equalTo: tv.widthAnchor),
        ])
        context.coordinator.placeholder = ph
        return tv
    }

    func updateUIView(_ tv: UITextView, context: Context) {
        context.coordinator.parent = self
        if tv.text != text { tv.text = text }
        context.coordinator.placeholder?.text = placeholder
        context.coordinator.placeholder?.isHidden = !text.isEmpty
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        let w = proposal.width ?? (UIScreen.main.bounds.width - 60)
        let s = uiView.sizeThatFits(CGSize(width: w, height: .greatestFiniteMagnitude))
        let phH = context.coordinator.placeholder.map { $0.isHidden ? 0 : $0.sizeThatFits(CGSize(width: w, height: .greatestFiniteMagnitude)).height + 8 } ?? 0
        return CGSize(width: w, height: max(36, s.height, phH))
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: GrowingTextView
        weak var placeholder: UILabel?
        init(_ p: GrowingTextView) { parent = p }

        func textViewDidChange(_ tv: UITextView) {
            parent.text = tv.text
            placeholder?.isHidden = !tv.text.isEmpty
            parent.onCaret(tv.selectedRange.location)
            keepCaretVisible(tv)
        }

        func textViewDidChangeSelection(_ tv: UITextView) {
            guard tv.isFirstResponder else { return }
            parent.onCaret(tv.selectedRange.location)
            keepCaretVisible(tv)
        }

        func textViewDidBeginEditing(_ tv: UITextView) {
            parent.onCaret(tv.selectedRange.location)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { self.keepCaretVisible(tv) }
        }

        /// Rola a página para o cursor ficar acima do teclado e da barra de ferramentas
        func keepCaretVisible(_ tv: UITextView) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                guard let range = tv.selectedTextRange else { return }
                var v: UIView? = tv.superview
                while let s = v, !(s is UIScrollView) { v = s.superview }
                guard let scroll = v as? UIScrollView else { return }
                let caret = tv.caretRect(for: range.end)
                guard !caret.isInfinite, !caret.isNull else { return }
                let r = tv.convert(caret, to: scroll).insetBy(dx: 0, dy: -28)
                scroll.scrollRectToVisible(r, animated: true)
            }
        }
    }
}

// MARK: - Gravador de áudio

final class AudioRecorder: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var elapsed: TimeInterval = 0
    private var rec: AVAudioRecorder?
    private var file: String?
    private var timer: Timer?

    @MainActor
    func start() async -> Bool {
        let granted = await AVAudioApplication.requestRecordPermission()
        guard granted else { return false }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            let name = UUID().uuidString + ".m4a"
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
            ]
            let r = try AVAudioRecorder(url: MediaStore.url(name), settings: settings)
            r.record()
            rec = r
            file = name
            elapsed = 0
            isRecording = true
            timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                self?.elapsed = self?.rec?.currentTime ?? 0
            }
            return true
        } catch {
            return false
        }
    }

    func stop() -> String? {
        rec?.stop()
        timer?.invalidate()
        timer = nil
        isRecording = false
        let f = file
        file = nil
        rec = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return f
    }
}

// MARK: - Tocador de áudio

final class AudioPlayback: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var playing = false
    let duration: TimeInterval
    private let url: URL
    private var player: AVAudioPlayer?

    init(file: String) {
        url = MediaStore.url(file)
        duration = (try? AVAudioPlayer(contentsOf: MediaStore.url(file)))?.duration ?? 0
        super.init()
    }

    func toggle() {
        if playing {
            player?.pause()
            playing = false
            return
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        if player == nil {
            player = try? AVAudioPlayer(contentsOf: url)
            player?.delegate = self
        }
        playing = player?.play() ?? false
    }

    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.playing = false }
    }
}

// MARK: - Player do Spotify dentro da página

struct SpotifyEmbed: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        let wv = WKWebView(frame: .zero, configuration: cfg)
        wv.isOpaque = false
        wv.backgroundColor = .clear
        wv.scrollView.isScrollEnabled = false
        wv.load(URLRequest(url: url))
        return wv
    }
    func updateUIView(_ wv: WKWebView, context: Context) {}
}
