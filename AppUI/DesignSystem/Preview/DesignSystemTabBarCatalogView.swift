import SwiftUI
import UIKit

struct DesignSystemTabBarCatalogView: View {
    private enum CurrentTab: CaseIterable {
        case home, transact, security, settings

        var title: String {
            switch self {
            case .home: return "Home"
            case .transact: return "Transact"
            case .security: return "Security"
            case .settings: return "Settings"
            }
        }

        var icon: ImageResource {
            switch self {
            case .home: return .Icons.houseLight
            case .transact: return .Icons.arrowsDownUpLight
            case .security: return .Icons.shieldCheckLight
            case .settings: return .Icons.gearSixLight
            }
        }

        var filledIcon: ImageResource {
            switch self {
            case .home: return .Icons.houseFill
            case .transact: return .Icons.arrowsDownUpFill
            case .security: return .Icons.shieldCheckFill
            case .settings: return .Icons.gearSixFill
            }
        }
    }

    @State private var selection: CurrentTab = .home
    @State private var showsSecurityBadge = true

    private var items: [AppTabBarItem<CurrentTab>] {
        CurrentTab.allCases.map { tab in
            AppTabBarItem(
                id: tab,
                title: tab.title,
                icon: tab.icon,
                selectedIcon: tab.filledIcon,
                showsBadge: tab == .security && showsSecurityBadge,
            )
        }
    }

    var body: some View {
        AppTabBar(selection: $selection, items: items) { tab in
            switch tab {
            case .home:
                TabBarHomeDemoView(
                    onShowTransactions: { selection = .transact },
                    onShowSecurity: { selection = .security }
                )
            case .transact:
                TabBarTransactionsDemoView()
            case .security:
                TabBarSecurityDemoView(requiresBackup: $showsSecurityBadge)
            case .settings:
                TabBarSettingsDemoView()
            }
        }
    }
}

private struct TabBarHomeDemoView: View {
    let onShowTransactions: () -> Void
    let onShowSecurity: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Home")
                    .font(.title.lSemiBold)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Total balance")
                        .font(.body.m)
                        .foregroundStyle(.text.subtle)
                    Text("0.0248 BTC")
                        .font(.title.xxlBold)
                    Text("Personal wallet · Bitcoin")
                        .font(.body.m)
                        .foregroundStyle(.text.subtle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
                .background(.surface.raised, in: RoundedRectangle(cornerRadius: 12))

                AppButton("View transactions", variant: .primary, size: .lg, action: onShowTransactions)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Keep your wallet safe")
                        .font(.title.sSemiBold)
                    Text("Review your recovery phrase backup before adding more funds.")
                        .font(.body.m)
                        .foregroundStyle(.text.subtle)
                    AppButton("Review security", variant: .secondary, size: .lg, action: onShowSecurity)
                }
            }
            .padding(16)
        }
        .foregroundStyle(.text.primary)
        .background(.surface.canvas)
    }
}

private struct TabBarTransactionsDemoView: View {
    @State private var incomingOnly = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Transactions")
                    .font(.title.lSemiBold)

                AppToggle("Incoming only", isOn: $incomingOnly)
                    .font(.label.lSemiBold)

                ForEach(transactions) { transaction in
                    HStack(alignment: .top, spacing: 16) {
                        Image(transaction.isIncoming ? .Icons.arrowLineDownLight : .Icons.arrowLineUpLight)
                            .renderingMode(.template)
                            .foregroundStyle(.icon.base)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(transaction.title)
                                .font(.label.lSemiBold)
                            Text(transaction.date)
                                .font(.body.s)
                                .foregroundStyle(.text.subtle)
                            Text(transaction.amount)
                                .font(.body.m)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(24)
                    .background(.surface.raised, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(16)
        }
        .foregroundStyle(.text.primary)
        .background(.surface.canvas)
    }

    private struct Transaction: Identifiable {
        let id: Int
        let title: String
        let date: String
        let amount: String
        let isIncoming: Bool
    }

    private var transactions: [Transaction] {
        Self.sampleTransactions.filter { !incomingOnly || $0.isIncoming }
    }

    private static let sampleTransactions: [Transaction] = [
        .init(id: 1, title: "Received from savings", date: "Today, 10:42", amount: "+0.0100 BTC", isIncoming: true),
        .init(id: 2, title: "Sent to personal wallet", date: "Today, 09:15", amount: "−0.0020 BTC", isIncoming: false),
        .init(id: 3, title: "Received from exchange", date: "Yesterday, 18:30", amount: "+0.0080 BTC", isIncoming: true),
        .init(id: 4, title: "Coffee", date: "Yesterday, 08:20", amount: "−0.0001 BTC", isIncoming: false),
        .init(id: 5, title: "Monthly savings", date: "October 18, 12:00", amount: "+0.0050 BTC", isIncoming: true),
        .init(id: 6, title: "Sent to a friend", date: "October 17, 16:45", amount: "−0.0010 BTC", isIncoming: false),
        .init(id: 7, title: "Received payment", date: "October 16, 14:10", amount: "+0.0040 BTC", isIncoming: true),
        .init(id: 8, title: "First deposit", date: "October 15, 11:05", amount: "+0.0009 BTC", isIncoming: true)
    ]
}

private struct TabBarSecurityDemoView: View {
    @Binding var requiresBackup: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Security")
                    .font(.title.lSemiBold)

                VStack(alignment: .leading, spacing: 12) {
                    Image(.Icons.shieldCheckLight)
                        .renderingMode(.template)
                        .foregroundStyle(.icon.base)
                        .accessibilityHidden(true)
                    Text(requiresBackup ? "Back up your wallet" : "Wallet backed up")
                        .font(.title.mSemiBold)
                    Text("Keep your recovery phrase somewhere safe. It is the only way to restore access to your wallet.")
                        .font(.body.m)
                        .foregroundStyle(.text.subtle)
                }
                .padding(24)
                .background(.surface.raised, in: RoundedRectangle(cornerRadius: 12))

                AppToggle("Recovery phrase needs backup", isOn: $requiresBackup)
                    .font(.label.lSemiBold)

                Text("This demo shares the backup state with the Security tab badge. Turn it off to clear the badge.")
                    .font(.body.m)
                    .foregroundStyle(.text.subtle)
            }
            .padding(16)
        }
        .foregroundStyle(.text.primary)
        .background(.surface.canvas)
    }
}

private struct TabBarSettingsDemoView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Settings")
                    .font(.title.lSemiBold)

                VStack(alignment: .leading, spacing: 16) {
                    Text("About this wallet")
                        .font(.title.sSemiBold)
                    LabeledContent("Network", value: "Bitcoin")
                    LabeledContent("Wallet", value: "Personal wallet")
                }

            }
            .font(.label.lSemiBold)
            .padding(16)
        }
        .foregroundStyle(.text.primary)
        .background(.surface.canvas)
    }
}

#Preview("Light") {
    UITabBar.configureAppearance()
    return DesignSystemTabBarCatalogView()
}
