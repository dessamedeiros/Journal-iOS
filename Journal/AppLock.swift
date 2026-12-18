import LocalAuthentication
import SwiftUI
import UIKit

/// Tranca o Journal com Face ID (ou o código do iPhone) ao abrir e ao voltar para o app.
/// A tela de bloqueio fica numa janela própria, por cima até das folhas e dos avisos abertos.
@MainActor
@Observable
final class AppLock {
    private(set) var locked = true
    private(set) var checking = false
    private(set) var message: String? = nil
    /// Só vira true depois do primeiro desbloqueio; antes disso nenhuma página é desenhada
    private(set) var openedOnce = false

    @ObservationIgnored private var window: UIWindow?
    @ObservationIgnored private var context: LAContext?
    @ObservationIgnored private var active = false
    @ObservationIgnored private var asked = false

    init() {
        observe(UIScene.didActivateNotification) { lock in
            lock.active = true
            lock.refresh()
            if lock.locked && !lock.asked { lock.unlock() }
        }
        observe(UIScene.willDeactivateNotification) { lock in
            lock.active = false
            lock.refresh()
        }
        observe(UIScene.didEnterBackgroundNotification) { lock in
            lock.context?.invalidate()
            lock.context = nil
            lock.checking = false
            lock.locked = true
            lock.asked = false
            lock.message = nil
            hideKeyboard()
            lock.refresh()
        }
    }

    private func observe(_ name: Notification.Name, _ action: @escaping @MainActor (AppLock) -> Void) {
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                if let self { action(self) }
            }
        }
    }

    func unlock() {
        guard locked, !checking else { return }
        asked = true
        message = nil
        let c = LAContext()
        c.localizedCancelTitle = "Cancelar"
        var error: NSError?
        guard c.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            // Sem código no iPhone não existe como conferir; não deixa a pessoa presa fora do diário
            if error?.code == LAError.passcodeNotSet.rawValue { open() } else { message = "Não consegui usar o Face ID agora." }
            return
        }
        context = c
        checking = true
        Task {
            let ok = (try? await c.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Desbloqueie para abrir seu Journal.")) ?? false
            guard context === c else { return } // o app foi para segundo plano no meio
            context = nil
            checking = false
            if ok { open() } else { message = "Não deu para confirmar que é você." }
        }
    }

    private func open() {
        locked = false
        openedOnce = true
        refresh()
    }

    /// Cobre a tela quando está trancado e também no seletor de apps
    private func refresh() {
        if locked || !active {
            if window == nil, let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
                let w = UIWindow(windowScene: scene)
                w.windowLevel = .alert + 1
                w.overrideUserInterfaceStyle = .light
                w.accessibilityViewIsModal = true
                w.rootViewController = UIHostingController(rootView: LockView(lock: self))
                window = w
            }
            window?.isHidden = false
        } else {
            window?.isHidden = true
        }
    }
}

struct LockView: View {
    let lock: AppLock
    var body: some View {
        VStack(spacing: 18) {
            Image("cat_sleep").resizable().scaledToFit().frame(width: 190).accessibilityHidden(true)
            Text("Journal").font(.brand(40)).foregroundStyle(Theme.brand).padding(.horizontal, 8)
            if lock.locked {
                Text(lock.message ?? "Seu diário está trancado.")
                    .font(.hand(18)).foregroundStyle(Color.muted).multilineTextAlignment(.center)
                Button { lock.unlock() } label: {
                    Label("Desbloquear", systemImage: "faceid")
                        .font(.round(17, .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .frame(height: 52)
                        .background(Color.navy, in: Capsule())
                }
                .buttonStyle(.plain)
                .opacity(lock.checking ? 0.5 : 1)
                .disabled(lock.checking)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.cloud.ignoresSafeArea())
    }
}
