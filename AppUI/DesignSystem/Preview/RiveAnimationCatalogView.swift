import SwiftUI

struct RiveAnimationCatalogView: View {
    @State private var isPlaying = true
    @State private var replayCount = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Screen example")
                        .font(.title.sSemiBold)
                    Text("A portrait layout based on the Enable Lightning design. Try different phone sizes and text sizes in Previews.")
                        .font(.label.m)
                        .foregroundStyle(.text.subtle)
                    NavigationLink("Open Enable Lightning") {
                        EnableLightningCatalogScreen()
                    }
                    .buttonStyle(.appButton(.secondary, size: .md))
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Playback")
                        .font(.title.sSemiBold)
                    HStack(spacing: 24) {
                        AppRiveView(.lightningSuccess, isPlaying: isPlaying)
                            .id(replayCount)
                            .frame(width: 96, height: 96)
                        AppRiveView(.lightningSuccess, isPlaying: false)
                            .frame(width: 96, height: 96)
                    }
                    Text("The second animation starts paused.")
                        .font(.label.m)
                        .foregroundStyle(.text.subtle)
                    AppToggle("Play animation", isOn: $isPlaying)
                    Button("Replay") {
                        isPlaying = true
                        replayCount += 1
                    }
                    .buttonStyle(.appButton(.secondary, size: .md))
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Reduce Motion")
                        .font(.title.sSemiBold)
                    AppRiveView(.lightningSuccess, reduceMotion: true)
                        .frame(width: 96, height: 96)
                    Text("The animation stays at its initial pose.")
                        .font(.label.m)
                        .foregroundStyle(.text.subtle)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(.surface.canvas)
    }
}

private struct EnableLightningCatalogScreen: View {
    @State private var showsActionMessage = false
    @State private var actionMessage = ""

    var body: some View {
        VStack(spacing: 24) {
            heading

            AppRiveView(.lightningSuccess, isPlaying: !showsActionMessage)
                .accessibilityHidden(true)

            benefits

            actions

        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.surface.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Catalog example", isPresented: $showsActionMessage) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(actionMessage)
        }
    }

    private var heading: some View {
        VStack(spacing: 8) {
            Text("Lightning Network")
                .font(.title.lSemiBold)
                .foregroundStyle(.text.primary)
            Text("A scaling solution for faster, cheaper Bitcoin payments.")
                .font(.label.m)
                .foregroundStyle(.text.subtle)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 8) {
            LightningBenefitRow("Low Fees", systemImage: "banknote")
            LightningBenefitRow("Instant Transactions", systemImage: "bolt")
            LightningBenefitRow("Global, Permissionless Payments", systemImage: "globe")
        }
        .padding(.horizontal, 16)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var actions: some View {
        VStack(spacing: 12) {
            AppAlertBanner(
                title: "Lightning Is in Beta",
                message: "You may experience bugs or instability during active development.",
                feedback: .info
            )

            AppButton("Enable Lightning", variant: .primary, size: .lg) {
                showActionMessage("In the app, this action starts Lightning setup. This catalog example does not change your wallet.")
            }

            AppLink("Learn More", size: .l) {
                showActionMessage("In the app, this action opens the Lightning support article.")
            }
            .padding(.vertical, 16)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func showActionMessage(_ message: String) {
        actionMessage = message
        showsActionMessage = true
    }
}

private struct LightningBenefitRow: View {
    @ScaledMetric(relativeTo: AppTypography.Label.m.relativeTo) private var iconSize = AppTypography.Label.m.lineHeight

    let title: LocalizedStringResource
    let systemImage: String

    init(_ title: LocalizedStringResource, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: systemImage)
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .foregroundStyle(.icon.subtle)
                .accessibilityHidden(true)

            Text(title)
                .font(.label.m)
                .foregroundStyle(.text.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct RiveAnimationCatalogPreview: View {
    var body: some View {
        NavigationStack {
            RiveAnimationCatalogView()
                .navigationTitle("Rive View")
                .navigationBarTitleDisplayMode(.inline)
        }
        .tint(.icon.base)
    }
}

#Preview {
    RiveAnimationCatalogPreview()
}
