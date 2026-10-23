import SwiftUI

struct DesignSystemNavigationBarCatalogView: View {
    private let longWalletTitle = "My Bitcoin Savings Wallet with a Very Long Name"

    var body: some View {
        List {
            Section("Leading Slot") {
                NavigationLink("Back (System)") {
                    NavigationBarPreviewContent(title: "Back (System)")
                        .navigationBarTitleDisplayMode(.inline)
                }
                previewLink("Wallet Chip", hidesBackButton: true) {
                    AppNavigationBarLeadingWalletChip(title: "Wallet #1", action: {})
                }
                previewLink("Wallet Chip (Long Title)", hidesBackButton: true) {
                    AppNavigationBarLeadingWalletChip(title: longWalletTitle, action: {})
                }
                NavigationLink("Back + Title") {
                    NavigationBarBackTitlePreview()
                }
                previewLink("Logo (Blockstream)", hidesBackButton: true) {
                    AppNavigationBarLeadingLogo()
                }
                previewLink("Title", hidesBackButton: true) {
                    AppNavigationBarLeadingTitle(title: "Portfolio")
                }
                previewLink("Title (Long Title)", hidesBackButton: true) {
                    AppNavigationBarLeadingTitle(title: "Portfolio with a Very Long Navigation Title")
                }
            }

            Section("Principal Slot") {
                previewLink("Title + Icon") {
                    sendTitle
                }
                NavigationLink("Title (System)") {
                    NavigationBarPreviewContent(title: "Title (System)")
                        .navigationTitle("Confirm Transaction")
                        .navigationBarTitleDisplayMode(.inline)
                }
            }

            Section("Trailing Slot") {
                previewLink("Text Action") {
                    AppNavigationBarTrailingTextAction(title: "Add Note", action: {})
                }
                previewLink("Icon Button (Plain)") {
                    iconButton(style: .plain)
                }
                previewLink("Icon Button (Bordered)") {
                    iconButton(style: .bordered)
                }
                previewLink("Wallet Chip") {
                    AppNavigationBarTrailingWalletChip(title: "Wallet #1", action: {})
                }
                previewLink("Wallet Chip (Long Title)") {
                    AppNavigationBarTrailingWalletChip(title: longWalletTitle, action: {})
                }
            }

            Section("Trailing Avatar Button") {
                previewLink("Avatar Button (Icon)") {
                    avatarButton()
                }
                previewLink("Avatar Button (Icon, Add)") {
                    avatarButton(badge: .add)
                }
                previewLink("Avatar Button (Icon, Warning)") {
                    avatarButton(badge: .warning)
                }
                previewLink("Avatar Button (Icon, Dot)") {
                    avatarButton(badge: .dot)
                }
                previewLink("Avatar Button (Initials)") {
                    avatarButton(content: .initials("JA"))
                }
                previewLink("Avatar Button (Initials, Add)") {
                    avatarButton(content: .initials("JA"), badge: .add)
                }
                previewLink("Avatar Button (Initials, Warning)") {
                    avatarButton(content: .initials("JA"), badge: .warning)
                }
                previewLink("Avatar Button (Initials, Dot)") {
                    avatarButton(content: .initials("JA"), badge: .dot)
                }
            }

            Section("Trailing Groups") {
                previewLink("Scan + Avatar (Icon)") {
                    avatarGroup()
                }
                previewLink("Scan + Avatar (Icon, Add)") {
                    avatarGroup(badge: .add)
                }
                previewLink("Scan + Avatar (Icon, Warning)") {
                    avatarGroup(badge: .warning)
                }
                previewLink("Scan + Avatar (Icon, Dot)") {
                    avatarGroup(badge: .dot)
                }
                previewLink("Settings + Avatar (Icon, Add)") {
                    avatarGroup(image: .Icons.gearSixLight, iconLabel: "Settings", badge: .add)
                }
                previewLink("Settings + Avatar (Icon, Warning)") {
                    avatarGroup(image: .Icons.gearSixLight, iconLabel: "Settings", badge: .warning)
                }
                previewLink("Settings + Avatar (Initials)") {
                    avatarGroup(image: .Icons.gearSixLight, iconLabel: "Settings", content: .initials("JA"))
                }
            }

            Section("Combined Slots") {
                previewLink("Send BTC Screen") {
                    sendTitle
                    AppNavigationBarTrailingTextAction(title: "Add Note", action: {})
                }
                previewLink("Transact Screen", hidesBackButton: true) {
                    AppNavigationBarLeadingTitle(title: "Transact")
                    AppNavigationBarTrailingWalletChip(title: "Wallet #1", action: {})
                }
                previewLink("Home Screen (Blockstream)", hidesBackButton: true) {
                    AppNavigationBarLeadingLogo()
                    avatarGroup(image: .Icons.gearSixLight, iconLabel: "Settings")
                }
            }
        }
        .navigationTitle("Navigation Bar")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func previewLink<Items: ToolbarContent>(
        _ title: String,
        hidesBackButton: Bool = false,
        @ToolbarContentBuilder toolbar: () -> Items
    ) -> some View {
        let items = toolbar()
        return NavigationLink(title) {
            NavigationBarPreviewContent(title: title)
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarBackButtonHidden(hidesBackButton)
                .toolbar { items }
        }
    }

    private var sendTitle: AppNavigationBarPrincipalTitleIcon {
        AppNavigationBarPrincipalTitleIcon(
            title: "Send BTC",
            image: .Assets.bitcoin
        )
    }

    private func iconButton(
        style: AppNavigationBarTrailingIconButton.Style = .bordered,
        image: ImageResource = .Icons.scanLight,
        accessibilityLabel: String = "Scan"
    ) -> AppNavigationBarTrailingIconButton {
        AppNavigationBarTrailingIconButton(
            style: style,
            image: image,
            accessibilityLabel: accessibilityLabel,
            action: {}
        )
    }

    private func avatarButton(
        content: AppNavigationBarTrailingAvatarButton.Content = .icon(.Icons.userLight),
        badge: AppNavigationBarTrailingAvatarButton.Badge? = nil
    ) -> AppNavigationBarTrailingAvatarButton {
        AppNavigationBarTrailingAvatarButton(
            content: content,
            badge: badge,
            accessibilityLabel: "Profile",
            action: {}
        )
    }

    private func avatarGroup(
        image: ImageResource = .Icons.scanLight,
        iconLabel: String = "Scan",
        content: AppNavigationBarTrailingAvatarButton.Content = .icon(.Icons.userLight),
        badge: AppNavigationBarTrailingAvatarButton.Badge? = nil
    ) -> some ToolbarContent {
        AppNavigationBarTrailingGroup {
            iconButton(image: image, accessibilityLabel: iconLabel)
        } second: {
            avatarButton(content: content, badge: badge)
        }
    }

    private func walletGroup(title: String) -> some ToolbarContent {
        AppNavigationBarTrailingGroup {
            AppNavigationBarTrailingTextAction(title: "Add Note", action: {})
        } second: {
            AppNavigationBarTrailingWalletChip(title: title, action: {})
        }
    }
}

private struct NavigationBarPreviewContent: View {
    let title: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text(title)
            Button("Back") { dismiss() }
                .buttonStyle(.bordered)
        }
        .padding()
    }
}

private struct NavigationBarBackTitlePreview: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationBarPreviewContent(title: "Back + Title")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                AppNavigationBarLeadingBackTitle(title: "Settings") { dismiss() }
            }
    }
}

#Preview {
    DesignSystemNavigationBarCatalogView()
}
