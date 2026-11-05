import SwiftUI

// Switch preview only and does not require review
struct DesignSystemToggleCatalogView: View {
    @State private var designOn = true
    @State private var designOff = false
    @State private var experimentalFeaturesEnabled = false
    @State private var emailEnabled = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Design states")
                        .font(.caption)
                        .foregroundStyle(.text.subtle)
                        .textCase(.uppercase)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.leading, 16)

                    VStack(spacing: 0) {
                        AppToggle("On", isOn: $designOn)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                        Divider()
                            .padding(.leading, 16)
                        AppToggle("Off", isOn: $designOff)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                        Divider()
                            .padding(.leading, 16)
                        AppToggle("Disabled off", isOn: .constant(false))
                            .disabled(true)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                    }
                    .background(.surface.canvas, in: RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Figma cards")
                        .font(.caption)
                        .foregroundStyle(Color.text.subtle)
                        .textCase(.uppercase)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.leading, 16)

                    SettingsSwitchPreviewCard(
                        title: "Enable Experimental Features",
                        subtitle: "Experimental features might change, break, or be discontinued at any time, so you agree to use them at your own risk.",
                        showsEmailIcon: false,
                        isOn: $experimentalFeaturesEnabled
                    )
                    SettingsSwitchPreviewCard(
                        title: "Email",
                        subtitle: "ja***@gm**",
                        showsEmailIcon: true,
                        isOn: $emailEnabled
                    )
                }
            }
            .padding(20)
        }
    }
}

private struct SettingsSwitchPreviewCard: View {
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource
    let showsEmailIcon: Bool
    @Binding var isOn: Bool

    var body: some View {
        AppToggle(isOn: $isOn) {
            HStack(alignment: .center, spacing: 12) {
                if showsEmailIcon {
                    Image(systemName: "envelope")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .foregroundStyle(Color.icon.subtle)
                        .accessibilityHidden(true)
                }
                cardText
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.surface.base, in: RoundedRectangle(cornerRadius: 4))
        .overlay {
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(Color.border.subtle, lineWidth: 1)
        }
    }

    private var cardText: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.label.lMedium)
                .foregroundStyle(Color.text.primary)
            Text(subtitle)
                .font(.label.m)
                .foregroundStyle(Color.text.subtle)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    DesignSystemToggleCatalogView()
}
