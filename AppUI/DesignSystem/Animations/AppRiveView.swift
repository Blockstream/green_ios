import Combine
import RiveRuntime
import SwiftUI
import os

enum AppRiveAnimation: String {
    case lightningSuccess

    var accessibilityLabel: LocalizedStringResource {
        switch self {
        case .lightningSuccess: "Lightning success"
        }
    }
}

@MainActor
struct AppRiveView: View {
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    private let animation: AppRiveAnimation
    private let isPlaying: Bool
    private let reduceMotion: Bool

    private var shouldReduceMotion: Bool {
        accessibilityReduceMotion || reduceMotion
    }

    init(_ animation: AppRiveAnimation, isPlaying: Bool = true, reduceMotion: Bool = false) {
        self.animation = animation
        self.isPlaying = isPlaying
        self.reduceMotion = reduceMotion
    }

    var body: some View {
        AppRiveContent(animation: animation, isPlaying: isPlaying && !shouldReduceMotion)
            .id(animation)
            // Recreate playback at its initial pose when the motion preference changes
            .id(shouldReduceMotion)
            .allowsHitTesting(false)
    }
}

@MainActor
private struct AppRiveContent: View {
    @StateObject private var playback: AppRivePlayback

    private let animation: AppRiveAnimation
    private let isPlaying: Bool

    init(animation: AppRiveAnimation, isPlaying: Bool) {
        self.animation = animation
        self.isPlaying = isPlaying
        // The parent keys this view by animation so each resource owns its state
        _playback = StateObject(wrappedValue: AppRivePlayback(animation: animation, autoPlay: isPlaying))
    }

    var body: some View {
        Group {
            if let viewModel = playback.viewModel {
                viewModel.view()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(animation.accessibilityLabel)
                    .accessibilityAddTraits(.isImage)
            } else {
                AppRiveLoadFailure()
            }
        }
        .task(id: isPlaying) {
            guard !Task.isCancelled else { return }
            playback.setPlaying(isPlaying)
        }
        .onDisappear {
            playback.setPlaying(false)
        }
    }
}

private struct AppRiveLoadFailure: View {
    @ScaledMetric(relativeTo: AppTypography.Label.sm.relativeTo) private var iconSize = AppTypography.Label.sm.lineHeight

    private let shape = RoundedRectangle(cornerRadius: 4)

    var body: some View {
        ViewThatFits {
            HStack(alignment: .top, spacing: 4) {
                icon
                    .frame(width: iconSize, height: iconSize)

                Text("Animation unavailable")
                    .font(.label.sm)
                    .foregroundStyle(.text.primary)
            }
            .fixedSize()

            icon
                .frame(maxWidth: iconSize, maxHeight: iconSize)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.feedback.negative.fill, in: shape)
        .overlay {
            shape.strokeBorder(.feedback.negative.stroke, lineWidth: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Error: Animation unavailable")
    }

    private var icon: some View {
        Image(.Icons.warningDiamondFill)
            .resizable()
            .scaledToFit()
            .foregroundStyle(.feedback.negative.accent)
            .accessibilityHidden(true)
    }
}

@MainActor
private final class AppRivePlayback: ObservableObject {
    let viewModel: RiveViewModel?

    // Cache parsed files, never the mutable artboard or playback model
    private static let files = NSCache<NSString, RiveFile>()
    private static let bundle = Bundle(for: BundleMarker.self)
    private static let logger = Logger(subsystem: bundle.bundleIdentifier ?? "AppUI", category: "Rive")

    init(animation: AppRiveAnimation, autoPlay: Bool) {
        do {
            let file = try Self.file(for: animation)
            let model = RiveRuntime.RiveModel(riveFile: file)
            // Validate defaults before entering Rive 3.1.10's force-throwing initializer
            try model.setArtboard()
            if (try? model.setStateMachine()) == nil {
                try model.setAnimation()
            }
            viewModel = RiveViewModel(model, autoPlay: autoPlay)
        } catch {
            viewModel = nil
            Self.logger.error("Failed to load \(animation.rawValue, privacy: .public): \(error.localizedDescription, privacy: .public)")
        }
    }

    func setPlaying(_ isPlaying: Bool) {
        guard let viewModel else { return }
        // Rive uses this flag when its SwiftUI view creates the underlying player
        viewModel.autoPlay = isPlaying
        if isPlaying {
            if !viewModel.isPlaying {
                viewModel.play()
            }
        } else {
            viewModel.pause()
        }
    }

    private static func file(for animation: AppRiveAnimation) throws -> RiveFile {
        let key = animation.rawValue as NSString
        if let file = files.object(forKey: key) {
            return file
        }
        guard let url = bundle.url(forResource: animation.rawValue, withExtension: "riv") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let data = try Data(contentsOf: url)
        let file = try RiveFile(byteArray: [UInt8](data))
        files.setObject(file, forKey: key)
        return file
    }

    private final class BundleMarker {}
}
