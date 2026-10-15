import Foundation
import SwiftUI
import Combine

@MainActor
public final class DemoSettingsViewModel: ObservableObject {
    struct ToggleRow: Identifiable {
        enum Kind: Hashable {
            case tor
            case proxy
            case hardware
            case testnet
            case help
            case experimental
            case meld
        }

        let id: Kind
        let title: LocalizedStringResource
        let subtitle: LocalizedStringResource?
        let footer: LocalizedStringResource?
        let keyPath: ReferenceWritableKeyPath<DemoSettingsViewModel, Bool>
    }

    private enum L10n {
        static var header: LocalizedStringResource { "id_these_settings_apply_for_every" }
        static var language: LocalizedStringResource { "id_language" }
        static var infoTitle: LocalizedStringResource { "Information" }
        static var connectWithTor: LocalizedStringResource { "id_connect_with_tor" }
        static var privateLessStable: LocalizedStringResource { "id_private_but_less_stable" }
        static var connectThroughProxy: LocalizedStringResource { "id_connect_through_a_proxy" }
        static var rememberHardwareDevices: LocalizedStringResource { "id_remember_hardware_devices" }
        static var enableTestnet: LocalizedStringResource { "id_enable_testnet" }
        static var helpUsImprove: LocalizedStringResource { "id_help_us_improve" }
        static var enableUsageData: LocalizedStringResource { "id_enable_limited_usage_data" }
        static var moreInfo: LocalizedStringResource { "id_more_info" }
        static var experimentalFeatures: LocalizedStringResource { "id_enable_experimental_features" }
        static var experimentalWarning: LocalizedStringResource { "id_experimental_features_might" }
        static var meld: LocalizedStringResource { "Meld" }
        static var meldSandbox: LocalizedStringResource { "Enable Meld Sandbox" }
    }

    @Published public var showsInfo = false
    @Published public var connectWithTor = false
    @Published public var connectThroughProxy = false
    @Published public var rememberHardwareDevices = true
    @Published public var enableTestnet = true
    @Published public var helpUsImprove = true
    @Published public var enableExperimentalFeatures = false
    @Published public var meldEnabled = false

    let headerTitle: LocalizedStringResource
    let languageTitle: LocalizedStringResource
    let infoTitle: LocalizedStringResource
    let topRows: [ToggleRow]
    let bottomRows: [ToggleRow]

    public init() {
        headerTitle = L10n.header
        languageTitle = L10n.language
        infoTitle = L10n.infoTitle

        topRows = [
            ToggleRow(
                id: .tor,
                title: L10n.connectWithTor,
                subtitle: L10n.privateLessStable,
                footer: nil,
                keyPath: \DemoSettingsViewModel.connectWithTor
            ),
            ToggleRow(
                id: .proxy,
                title: L10n.connectThroughProxy,
                subtitle: nil,
                footer: nil,
                keyPath: \DemoSettingsViewModel.connectThroughProxy
            ),
            ToggleRow(
                id: .hardware,
                title: L10n.rememberHardwareDevices,
                subtitle: nil,
                footer: nil,
                keyPath: \DemoSettingsViewModel.rememberHardwareDevices
            ),
            ToggleRow(
                id: .testnet,
                title: L10n.enableTestnet,
                subtitle: nil,
                footer: nil,
                keyPath: \DemoSettingsViewModel.enableTestnet
            ),
            ToggleRow(
                id: .help,
                title: L10n.helpUsImprove,
                subtitle: L10n.enableUsageData,
                footer: L10n.moreInfo,
                keyPath: \DemoSettingsViewModel.helpUsImprove
            )
        ]

        bottomRows = [
            ToggleRow(
                id: .experimental,
                title: L10n.experimentalFeatures,
                subtitle: L10n.experimentalWarning,
                footer: nil,
                keyPath: \DemoSettingsViewModel.enableExperimentalFeatures
            ),
            ToggleRow(
                id: .meld,
                title: L10n.meld,
                subtitle: L10n.meldSandbox,
                footer: nil,
                keyPath: \DemoSettingsViewModel.meldEnabled
            )
        ]
    }

    func maxLimitText(_ value: String) -> String {
        String(format: NSLocalizedString("id_max_limit_s", comment: ""), value)
    }

    func binding<Value>(for keyPath: ReferenceWritableKeyPath<DemoSettingsViewModel, Value>) -> Binding<Value> {
        Binding(
            get: { self[keyPath: keyPath] },
            set: { self[keyPath: keyPath] = $0 }
        )
    }
}
