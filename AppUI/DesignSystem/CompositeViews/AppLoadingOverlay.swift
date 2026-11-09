import SwiftUI
import UIKit

extension View {
    func appLoadingOverlay(isPresented: Bool, message: LocalizedStringResource) -> some View {
        background {
            if isPresented {
                LoadingOverlayAnchor(message: message)
            }
        }
    }
}

private struct LoadingOverlayContent: Equatable {
    let message: String
    let colorScheme: ColorScheme
    let dynamicTypeSize: DynamicTypeSize

    @MainActor var configuration: some UIContentConfiguration {
        UIHostingConfiguration {
            VStack(spacing: 8) {
                AppProgressRing().accessibilityHidden(true)

                Text(verbatim: message)
                    .font(.label.lSemiBold)
                    .foregroundStyle(.text.primary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea(edges: .vertical)
            .environment(\.colorScheme, colorScheme)
            .dynamicTypeSize(dynamicTypeSize)
        }
        .margins(.all, 0)
    }
}

private struct LoadingOverlayAnchor: UIViewRepresentable {
    let message: LocalizedStringResource

    @Environment(\.locale) private var locale
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func makeUIView(context: Context) -> Anchor {
        let anchor = Anchor()
        anchor.isUserInteractionEnabled = false
        return anchor
    }

    func updateUIView(_ view: Anchor, context: Context) {
        var message = message
        message.locale = locale
        view.content = LoadingOverlayContent(
            message: String(localized: message), colorScheme: colorScheme, dynamicTypeSize: dynamicTypeSize
        )
    }

    static func dismantleUIView(_ view: Anchor, coordinator: ()) {
        view.content = nil
    }

    final class Anchor: UIView {
        var content: LoadingOverlayContent? { didSet { updateOverlay() } }
        private weak var overlay: LoadingOverlayPresentation?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            updateOverlay()
        }

        private func updateOverlay() {
            let id = ObjectIdentifier(self)
            if content == nil || overlay?.window !== window {
                overlay?.setRequest(nil, for: id)
                overlay = nil
            }
            guard let window, let content else { return }

            let presentation = overlay
                ?? (window.subviews.first { $0 is LoadingOverlayPresentation } as? LoadingOverlayPresentation)
                ?? LoadingOverlayPresentation(content: content, in: window)
            overlay = presentation
            presentation.setRequest(content, for: id)
        }
    }
}

private final class LoadingOverlayPresentation: UIVisualEffectView {
    private let host: any UIView & UIContentView
    private let previousFocus: Any?
    private var requests: [(id: ObjectIdentifier, content: LoadingOverlayContent)] = []

    private var canNotifyVoiceOver: Bool {
        window?.isKeyWindow == true && UIAccessibility.isVoiceOverRunning
    }

    init(content: LoadingOverlayContent, in window: UIWindow) {
        host = content.configuration.makeContentView()
        previousFocus = window.isKeyWindow ? UIAccessibility.focusedElement(using: .notificationVoiceOver) : nil
        super.init(effect: UIBlurEffect(style: .systemUltraThinMaterial))
        frame = window.bounds
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.frame = contentView.bounds
        host.autoresizingMask = autoresizingMask
        contentView.addSubview(host)
        accessibilityViewIsModal = true
        window.endEditing(true)
        window.addSubview(self)

        NotificationCenter.default.addObserver(
            self, selector: #selector(announceStatus), name: UIWindow.didBecomeKeyNotification, object: window
        )
        NotificationCenter.default.addObserver(
            self, selector: #selector(announceStatus), name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil
        )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func setRequest(_ content: LoadingOverlayContent?, for id: ObjectIdentifier) {
        let previous = requests.last
        if let index = requests.firstIndex(where: { $0.id == id }) {
            if let content {
                requests[index].content = content
            } else {
                requests.remove(at: index)
            }
        } else {
            guard let content else { return }
            requests.append((id, content))
        }

        guard let current = requests.last else {
            let restoreFocus = canNotifyVoiceOver
            removeFromSuperview()
            if restoreFocus { UIAccessibility.post(notification: .layoutChanged, argument: previousFocus) }
            return
        }
        guard current.id != previous?.id || current.content != previous?.content else { return }

        overrideUserInterfaceStyle = current.content.colorScheme == .dark ? .dark : .light
        let traits = UITraitCollection(userInterfaceStyle: overrideUserInterfaceStyle)
        contentView.backgroundColor = UIColor(Color.surface.scrim).resolvedColor(with: traits)
        host.configuration = current.content.configuration

        if current.id != previous?.id || current.content.message != previous?.content.message {
            announceStatus()
        }
    }

    @objc private func announceStatus() {
        guard canNotifyVoiceOver, let message = requests.last?.content.message else { return }
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}
