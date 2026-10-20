import SwiftUI
import Combine
import UIKit

@MainActor
final class AppToastCenter: NSObject, ObservableObject {
    static let shared = AppToastCenter()

    private static let transitionDuration: TimeInterval = 0.25
    fileprivate static let transitionAnimation: Animation = .easeInOut(duration: transitionDuration)

    @Published fileprivate private(set) var currentToast: AppToastItem?

    private var dismissalTask: Task<Void, Never>?
    private var overlayWindow: ToastPassThroughWindow?
    private var dismissalDuration: Duration?

    private override init() {
        super.init()

        NotificationCenter.default.addObserver(
            self, selector: #selector(handleSceneLifecycleChange(_:)),
            name: UIScene.willDeactivateNotification, object: nil
        )
        NotificationCenter.default.addObserver(
            self, selector: #selector(handleSceneLifecycleChange(_:)),
            name: UIScene.didDisconnectNotification, object: nil
        )
        NotificationCenter.default.addObserver(
            self, selector: #selector(handleVoiceOverStatusChange),
            name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil
        )
    }

    func show(_ message: LocalizedStringResource, variant: AppToastConfiguration.Variant = .neutral, duration: Duration = .seconds(5)) {
        dismissalTask?.cancel()
        dismissalTask = nil

        guard duration > .zero, setUpWindowIfNeeded() else {
            dismiss()
            return
        }

        let toast = AppToastItem(message, variant: variant)
        dismissalDuration = duration
        overlayWindow?.toastHitTestFrame = .zero
        overlayWindow?.isHidden = false
        withAnimation(Self.transitionAnimation) {
            currentToast = toast
        }

        if !UIAccessibility.isVoiceOverRunning {
            scheduleDismissal(after: duration, for: toast.id)
        }
    }

    fileprivate func dismiss(id: AppToastItem.ID? = nil) {
        if let id, currentToast?.id != id { return }
        dismissalTask?.cancel()
        dismissalDuration = nil
        overlayWindow?.toastHitTestFrame = .zero
        withAnimation(Self.transitionAnimation) {
            currentToast = nil
        }

        dismissalTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(Self.transitionDuration))
            } catch {
                return
            }
            guard !Task.isCancelled, let self, currentToast == nil else { return }
            overlayWindow?.isHidden = true
            dismissalTask = nil
        }
    }

    fileprivate func updateToastFrame(_ frame: CGRect, for toastID: AppToastItem.ID) {
        guard currentToast?.id == toastID else { return }
        overlayWindow?.toastHitTestFrame = frame
    }

    private func setUpWindowIfNeeded() -> Bool {
        if let scene = overlayWindow?.windowScene, scene.activationState == .foregroundActive {
            return true
        }
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) else {
            return false
        }

        let window = ToastPassThroughWindow(windowScene: scene)
        // Stay above regular presentations and below the app's screen-protection window.
        window.windowLevel = .statusBar

        let controller = UIHostingController(rootView: ToastOverlayView(center: self))
        controller.view.backgroundColor = .clear

        window.rootViewController = controller
        overlayWindow = window

        return true
    }

    private func scheduleDismissal(after duration: Duration, for toastID: AppToastItem.ID) {
        dismissalTask?.cancel()
        dismissalTask = Task { [weak self] in
            do {
                try await Task.sleep(for: duration)
            } catch {
                return
            }
            guard !Task.isCancelled, !UIAccessibility.isVoiceOverRunning else { return }
            self?.dismiss(id: toastID)
        }
    }

    @objc private func handleSceneLifecycleChange(_ notification: Notification) {
        guard let scene = notification.object as? UIWindowScene, overlayWindow?.windowScene === scene else { return }

        dismissalTask?.cancel()
        dismissalTask = nil
        dismissalDuration = nil

        overlayWindow?.isHidden = true
        overlayWindow?.rootViewController = nil
        overlayWindow?.windowScene = nil
        overlayWindow = nil

        currentToast = nil
    }

    @objc private func handleVoiceOverStatusChange() {
        guard let toast = currentToast, let duration = dismissalDuration else { return }
        if UIAccessibility.isVoiceOverRunning {
            dismissalTask?.cancel()
            dismissalTask = nil
        } else {
            scheduleDismissal(after: duration, for: toast.id)
        }
    }
}

private struct ToastOverlayView: View {
    @ObservedObject var center: AppToastCenter

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverEnabled

    // Insert the toast after the overlay mounts so its first appearance can transition.
    @State private var isPresentationEnabled = false

    var body: some View {
        ZStack(alignment: .top) {
            if isPresentationEnabled, let toast = center.currentToast {
                AppToast(item: toast) {
                    center.dismiss(id: toast.id)
                }
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    center.updateToastFrame(frame, for: toast.id)
                }
                .task(id: locale) {
                    guard !Task.isCancelled else { return }
                    announce(toast)
                }
                .onChange(of: isVoiceOverEnabled) { isEnabled in
                    if isEnabled {
                        announce(toast)
                    }
                }
                .id(toast.id)
                .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .task {
            guard !Task.isCancelled else { return }
            withAnimation(AppToastCenter.transitionAnimation) {
                isPresentationEnabled = true
            }
        }
    }

    private func announce(_ toast: AppToastItem) {
        guard isVoiceOverEnabled, center.currentToast?.id == toast.id else { return }
        var message = toast.message
        message.locale = locale
        UIAccessibility.post(notification: .announcement, argument: String(localized: message))
    }
}

private final class ToastPassThroughWindow: UIWindow {
    var toastHitTestFrame: CGRect = .zero

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard toastHitTestFrame.contains(point) else { return nil }
        return super.hitTest(point, with: event)
    }
}
