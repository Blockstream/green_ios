# AppUI Architecture and Migration Guide

Architecture, folder conventions, state management, and UIKit-to-SwiftUI migration rules for the `AppUI` framework and `gaios` app target.

## 1. Target boundary and access control

`AppUI` is a standalone UI and presentation-only framework. Business logic, session state, hardware communication, and navigation routing stay in `gaios`.

How a feature connects across the two targets:
1. A Coordinator in `gaios` creates a Service Adapter (`<Feature>ServiceAdapter`), which talks to `WalletDataModel`, `WalletManager`, GDK, LWK, or hardware managers.
2. The Coordinator injects that Service Adapter into the `AppUI` ViewModel (`<Feature>ViewModel`) and provides an `onRoute` closure.
3. The Coordinator creates the `AppUI` View (`<Feature>View(viewModel:)`), wraps it in `FixedDynamicTypeHostingController`, and pushes or presents it on `UINavigationController`.
4. When the user interacts with the screen, the View calls methods on the ViewModel. The ViewModel calls the `ServiceProtocol` for data work and calls `onRoute` when navigation is needed.

### Strict boundary rules

1. `AppUI` must only import UI and system packages such as `SwiftUI`, `UIKit`, `Foundation`, `Combine`, `RiveRuntime`, etc. Never import `core`, `greenaddress`, `hw`, `lightning`, `LiquidWalletKit`, or other core modules in `AppUI`.
2. `AppUI` defines the `Sendable` data structs and service protocols a feature needs. `gaios` implements those protocols in a service adapter.
3. SwiftUI Views and ViewModels should never reference `UINavigationController`, `UIViewController`, or `UIStoryboard`.
4. A feature in `AppUI/Features/<FeatureA>` must never reference types from `AppUI/Features/<FeatureB>`. Each feature defines its own models, and shared visual components live in `AppUI/DesignSystem/Components/` and `AppUI/DesignSystem/CompositeViews/`.

### Access control (`public` vs `internal`)

`gaios` imports `AppUI` as a separate module, so only types that `gaios` instantiates or conforms to should be `public`. Keep subviews and helpers `internal`. `internal` in this section means omitting `public` or `private` and keeping the default framework scope.

| Symbol in `AppUI` | Access level | Reason |
| --- | --- | --- |
| Screen `View` (`ReceiveView`) and its `init` | `public` | Instantiated by the Coordinator in `gaios`. |
| Screen `ViewModel`, its `init`, and `Route` enum | `public` | Created and wired by the Coordinator in `gaios`. |
| Feature `ServiceProtocol` and its methods | `public` | Implemented by `<Feature>ServiceAdapter` in `gaios`. |
| Feature `Models` used in `ServiceProtocol` or `Route` | `public` (with `public init`) | Constructed by `<Feature>ServiceAdapter` in `gaios`. |
| `Mock<Feature>Service` | `internal` | Used by `#Preview` inside `AppUI`. |
| Subviews in `Components/` and `@Published` properties read only by the `View` | `internal` | Consumed only inside the `AppUI` module. |
| Design system tokens and components (`AppButton`, `AppColors`, `AppTypography`) | `internal` (except bridge hosts such as `AppBottomSheetBridgeHost`) | Feature views live inside `AppUI`, so `gaios` does not call design system components directly. |

## 2. Folder architecture

Inside `AppUI/Features/<FeatureName>/`, co-locate `View` and `ViewModel` by screen and keep the folder structure flat by default.

### Layout and file order inside a feature

Keep folders at the top of each group (`Components/` first, then sub-screen folders), followed by `.swift` files in a consistent order:
1. `Components/` (when extracted subviews exist)
2. Sub-screen folders (when the feature has multiple screens)
3. `<Feature>Models.swift` (or `<Feature><Screen>Models.swift`)
4. `<Feature>ServiceProtocol.swift`
5. `Mock<Feature>Service.swift`
6. `<Feature>View.swift` (or `<Feature><Screen>View.swift`)
7. `<Feature>ViewModel.swift` (or `<Feature><Screen>ViewModel.swift`)

For a single-screen feature, keep all files flat at the root of the feature folder:

```text
AppUI/Features/TransactionDetails/
├── TransactionDetailsModels.swift            # Feature data structs and enums
├── TransactionDetailsServiceProtocol.swift   # Service protocol
├── MockTransactionDetailsService.swift       # Preview and test mock
├── TransactionDetailsView.swift              # Main screen view
└── TransactionDetailsViewModel.swift         # @MainActor ObservableObject + nested Route enum
```

For a multi-screen flow (such as `Send`, `Lightning`, or `Onboarding`), create one subfolder per screen containing its `View` and `ViewModel`, and place the shared flow models, service protocol, and mock at the root of the feature folder:

```text
AppUI/Features/Lightning/
├── Create/
│   ├── LightningCreateView.swift
│   └── LightningCreateViewModel.swift
├── Details/
│   ├── LightningDetailsView.swift
│   └── LightningDetailsViewModel.swift
├── Redeem/
│   ├── LightningRedeemView.swift
│   └── LightningRedeemViewModel.swift
├── LightningModels.swift                     # Shared flow models at feature root
├── LightningServiceProtocol.swift            # Shared flow service protocol at feature root
└── MockLightningService.swift                # Shared flow mock at feature root
```

If a model is used only on a single screen inside a multi-screen flow, place it inside that screen's subfolder (for example, `Send/Amount/SendAmountModels.swift`).

### `AppUI` folder structure

Features in `AppUI/Features/` are grouped by product user journey. The blueprint below shows the target structure for the migration; minor details inside individual features may adjust during implementation, but the top-level feature boundaries and layout rules remain the same:

```text
AppUI/
├── README.md                                    # Architecture and migration documentation
├── DesignSystem/                                # UI tokens, components, and hosting bridges
│   ├── Tokens/                                  # AppColors, AppTypography, AppAssetColors
│   ├── Components/                              # Reusable design system components only
│   ├── CompositeViews/                          # Common views shared across features, built from Components/
│   ├── Extensions/                              # Token and view extensions
│   ├── Animations/                              # AppRiveView
│   ├── Resources/                               # Fonts, color catalogs, icons, illustrations, animations
│   └── Preview/                                 # Catalog previews for tokens and components
│
└── Features/                                    # Self-contained feature slices
    ├── Home/                                    # Pre-login wallet list and BTC price chart
    │   ├── Components/                          # Wallet row, price chart card, rename/delete modals
    │   ├── HomeModels.swift
    │   ├── HomeServiceProtocol.swift
    │   ├── MockHomeService.swift
    │   ├── HomeView.swift
    │   └── HomeViewModel.swift
    │
    ├── AppSettings/                             # Global app settings (Tor, Proxy, Electrum, Testnet)
    │   ├── Components/                          # Electrum section, language picker
    │   ├── AppSettingsModels.swift
    │   ├── AppSettingsServiceProtocol.swift
    │   ├── MockAppSettingsService.swift
    │   ├── AppSettingsView.swift
    │   └── AppSettingsViewModel.swift
    │
    ├── Support/                                 # Contact support and bug report
    │   ├── SupportModels.swift
    │   ├── SupportServiceProtocol.swift
    │   ├── MockSupportService.swift
    │   ├── SupportView.swift
    │   └── SupportViewModel.swift
    │
    ├── Authentication/                          # Unlocking an existing wallet
    │   ├── PinLogin/                            # Software wallet PIN, biometrics, and passphrase
    │   ├── WatchOnlyLogin/                      # Watch-Only password and session login
    │   ├── HardwareLogin/                       # Jade/Ledger BLE connect and air-gapped QR unlock
    │   ├── AuthenticationModels.swift
    │   ├── AuthenticationServiceProtocol.swift
    │   └── MockAuthenticationService.swift
    │
    ├── Onboarding/                              # Adding, restoring, or pairing a wallet
    │   ├── Welcome/                             # Get started and analytics consent
    │   ├── WalletType/                          # Choose Mobile, Hardware, or Watch-Only
    │   ├── RestorePhrase/                       # 12/24/27-word mnemonic entry
    │   ├── PinSetup/                            # Set new PIN and enable FaceID/TouchID
    │   ├── WatchOnlySetup/                      # Singlesig descriptor/xpub or Multisig setup
    │   ├── HardwareWelcome/                     # Connect Jade/Ledger intro guide
    │   ├── HardwareScan/                        # BLE scan, pairing, and initialization
    │   ├── GenuineCheck/                        # Jade genuine check (also reachable from Security tab)
    │   ├── OnboardingModels.swift
    │   ├── OnboardingServiceProtocol.swift
    │   └── MockOnboardingService.swift
    │
    ├── Wallet/                                      # Authenticated 4-tab wallet workspace
    │   ├── Home/                                    # Tab 1: Dashboard, balance, alert cards, asset list
    │   │   ├── Components/
    │   │   ├── WalletHomeView.swift
    │   │   └── WalletHomeViewModel.swift
    │   ├── Transact/                                # Tab 2: Balance, action bar, transaction history
    │   │   ├── WalletTransactView.swift
    │   │   └── WalletTransactViewModel.swift
    │   ├── Security/                                # Tab 3: Security tier, unlock methods, backup, firmware
    │   │   ├── Protection/                          # WalletSecurityProtectionView & ViewModel
    │   │   ├── Backup/                              # WalletSecurityBackupView & ViewModel
    │   │   ├── FirmwareUpdate/                      # WalletSecurityFirmwareUpdateView & ViewModel
    │   │   ├── WalletSecurityView.swift
    │   │   └── WalletSecurityViewModel.swift
    │   ├── Settings/                                # Tab 4: Wallet and account settings
    │   │   ├── Denomination/                        # WalletSettingsDenominationView & ViewModel
    │   │   ├── TwoFactor/                           # WalletSettingsTwoFactorView & ViewModel
    │   │   ├── WalletDetails/                       # WalletSettingsWalletDetailsView & ViewModel
    │   │   ├── Pgp/                                 # WalletSettingsPgpView & ViewModel
    │   │   ├── WalletSettingsView.swift
    │   │   └── WalletSettingsViewModel.swift
    │   ├── WalletModels.swift                       # Shared tab models (Balance, AlertCard, AssetRow)
    │   ├── WalletServiceProtocol.swift              # Streams backed by WalletDataModel actor
    │   └── MockWalletService.swift
    │
    ├── Buy/                                     # Buy BTC via Meld providers
    │   ├── SelectProvider/                      # Select Meld payment provider
    │   ├── SelectCountry/                       # Select billing country
    │   ├── BuyModels.swift
    │   ├── BuyServiceProtocol.swift
    │   ├── MockBuyService.swift
    │   ├── BuyView.swift                        # Root buy amount and quote screen
    │   └── BuyViewModel.swift
    │
    ├── Send/                                    # Unified on-chain and Lightning send + Coin Control
    │   ├── Address/                             # Paste or scan recipient address/invoice
    │   ├── SelectAccount/                       # Pick source account and asset when ambiguous
    │   ├── Amount/                              # Enter amount, pick fee tier, and denomination
    │   │   ├── Components/
    │   │   ├── SendAmountModels.swift           # FeeEstimateTier, SendQuote, DenominationInput
    │   │   ├── SendAmountView.swift
    │   │   └── SendAmountViewModel.swift
    │   ├── CoinControl/                         # Manual UTXO selection, filter, and sort
    │   │   ├── SendCoinControlModels.swift      # UtxoItem, CoinSortOption, CoinFilterOption
    │   │   ├── SendCoinControlView.swift
    │   │   └── SendCoinControlViewModel.swift
    │   ├── Confirm/                             # Review and sign (Software, 2FA, Jade BLE, or QR PSBT)
    │   ├── Result/                              # Send success or failure status screen
    │   ├── SendModels.swift                     # Only the shared model for Draft and PaymentTarget
    │   ├── SendServiceProtocol.swift
    │   └── MockSendService.swift
    │
    ├── Receive/                                 # Unified on-chain, invoices, and swap receive
    │   ├── Components/                          # Amount input and verify address modals
    │   ├── SelectAsset/                         # Select asset and account before receiving
    │   ├── AddressList/                         # Previous addresses list and message signing
    │   ├── ReceiveModels.swift
    │   ├── ReceiveServiceProtocol.swift
    │   ├── MockReceiveService.swift
    │   ├── ReceiveView.swift                    # Root QR code, amount request, note, and share screen
    │   └── ReceiveViewModel.swift
    │
    ├── Swap/                                    # Cross-asset and submarine/Boltz swaps
    │   ├── Components/                          # Asset selector and fee breakdown
    │   ├── Maintenance/                         # Unavailable screen
    │   ├── JadeExport/                          # Export Boltz swap key from Jade
    │   ├── Confirm/                             # Sign and broadcast swap
    │   ├── SwapModels.swift
    │   ├── SwapServiceProtocol.swift
    │   ├── MockSwapService.swift
    │   ├── SwapView.swift                       # Root swap screen (from/to asset, amount, and quote)
    │   └── SwapViewModel.swift
    │
    ├── Lightning/                               # Dedicated Lightning node and account lifecycle
    │   ├── Create/                              # Enable Lightning account and export BIP85 key from Jade
    │   ├── Details/                             # Node ID, inbound liquidity, rescan, diagnostics
    │   ├── Redeem/                              # Sweep on-chain funds from Lightning node
    │   ├── LightningModels.swift
    │   ├── LightningServiceProtocol.swift
    │   └── MockLightningService.swift
    │
    ├── Accounts/                                # Asset details, subaccount details, create, and archive
    │   ├── AssetDetail/                         # Asset-level balance and subaccounts holding that asset
    │   ├── SubaccountDetail/                    # Subaccount balance, actions, tx list, descriptor modals
    │   ├── Create/                              # Create new account (Standard, Liquid, AMP, Multisig)
    │   ├── Archive/                             # View and unarchive archived subaccounts
    │   ├── AccountsModels.swift
    │   ├── AccountsServiceProtocol.swift
    │   └── MockAccountsService.swift
    │
    ├── TransactionDetails/                      # Single transaction details
    │   ├── Components/                          # Edit note and share modals
    │   ├── MoreInfo/                            # Raw transaction and unblinding details screen
    │   ├── TransactionDetailsModels.swift
    │   ├── TransactionDetailsServiceProtocol.swift
    │   ├── MockTransactionDetailsService.swift
    │   ├── TransactionDetailsView.swift
    │   └── TransactionDetailsViewModel.swift
    │
    └── Profile/                                 # Demo / reference sandbox flow
        ├── ProfileModels.swift
        ├── ProfileServiceProtocol.swift
        ├── MockProfileService.swift
        ├── ProfileView.swift
        └── ProfileViewModel.swift
```

### `gaios` folder structure for migrated features

On the `gaios` target side, place new Coordinators and Service Adapters inside `gaios/SwiftUIFeatures/<Feature>/`, mirroring `AppUI/Features/<Feature>/` 1:1. Do not place new SwiftUI Coordinators or Service Adapters inside legacy UIKit folders (`LTFlow/`, `WOFlow/`, `UserSettings/`):

```text
gaios/
└── SwiftUIFeatures/                             # Mirrors AppUI/Features/
    ├── Home/
    │   ├── HomeCoordinator.swift
    │   └── HomeServiceAdapter.swift
    ├── AppSettings/
    │   ├── AppSettingsCoordinator.swift
    │   └── AppSettingsServiceAdapter.swift
    ├── Support/
    │   ├── SupportCoordinator.swift
    │   └── SupportServiceAdapter.swift
    └── ...
```

When all screens of a legacy UIKit folder have been migrated into `AppUI/Features/` and `gaios/SwiftUIFeatures/`, delete the old legacy folder from `gaios/`. Even when a feature in `AppUI/Features/<Feature>/` contains multiple sub-screen folders, keep `gaios/SwiftUIFeatures/<Feature>/` flat with a single `<Feature>Coordinator.swift` and `<Feature>ServiceAdapter.swift`. When migrating a single screen inside a flow that is still owned by a legacy UIKit Coordinator (such as `SendCoordinator`), place the new `ServiceAdapter` in `gaios/SwiftUIFeatures/<Feature>/` right away and keep the legacy Coordinator in place until the rest of the flow is migrated.

## 3. Naming rules

All files in `AppUI` compile into a single Swift module (`AppUI`), and Xcode folders do not create separate namespaces.

1. Match file names 1:1 to their primary type name. Always spell out `ViewModel` (`*ViewModel.swift`, never `*VM.swift`).
2. For sub-screens inside a folder, always prefix with the full parent folder chain in `<Feature><Screen>` order (such as `LightningCreateView`, not `CreateLightningView` or `CreateView`), and `<Feature><Section><Screen>` when nested a second level (such as `WalletSettingsTwoFactorView` inside `Wallet/Settings/TwoFactor/`). Bare names like `CreateView.swift` collide across features at compile time, while prefixing from the feature root groups all files of a feature together in Xcode autocomplete and `Cmd + Shift + O`.
3. For a screen at the root of a feature folder, use `<Feature>View.swift` and `<Feature>ViewModel.swift` (such as `ReceiveView.swift` and `ReceiveViewModel.swift`).

| Role | Naming pattern | Example (`Lightning` / `Receive` / `Wallet`) |
| --- | --- | --- |
| Feature models file (and types inside) | `<Feature>Models.swift` (`<Feature><Name>Model`) | `LightningModels.swift` (`LightningChannelModel`) |
| Screen-specific models | `<Feature><Screen>Models.swift` | `SendCoinControlModels.swift` |
| Service protocol | `<Feature>ServiceProtocol.swift` | `LightningServiceProtocol.swift` |
| Preview / test mock | `Mock<Feature>Service.swift` | `MockLightningService.swift` |
| Root screen view | `<Feature>View.swift` | `ReceiveView.swift` |
| Root screen ViewModel | `<Feature>ViewModel.swift` | `ReceiveViewModel.swift` |
| Sub-screen view | `<Feature><Screen>View.swift` | `LightningCreateView.swift` |
| Sub-screen ViewModel | `<Feature><Screen>ViewModel.swift` | `LightningCreateViewModel.swift` |
| Nested sub-screen view | `<Feature><Section><Screen>View.swift` | `WalletSettingsTwoFactorView.swift` |
| Nested sub-screen ViewModel | `<Feature><Section><Screen>ViewModel.swift` | `WalletSettingsTwoFactorViewModel.swift` |
| Extracted subview | `<Feature><Screen><Part>View.swift` | `LightningDetailsChannelRowView.swift` |
| `gaios` Coordinator | `<Feature>Coordinator.swift` | `LightningCoordinator.swift` |
| `gaios` service adapter | `<Feature>ServiceAdapter.swift` | `LightningServiceAdapter.swift` |

## 4. State management and observation

ViewModels use `ObservableObject` and `@Published`.

### ViewModel rules

1. Declare every ViewModel as `@MainActor public final class <Screen>ViewModel: ObservableObject`.
2. Mark output state as `@Published private(set) var` so only the ViewModel mutates it. Use a writable `@Published var` only for two-way SwiftUI bindings.
3. Feed each screen's ViewModel directly from its `ServiceProtocol`. Do not use Combine `.receive(on: RunLoop.main).sink` to copy `@Published` properties from a Store into a ViewModel.

### View ownership (`@ObservedObject` vs `@StateObject`)

| How the `ObservableObject` is created | Property wrapper in `View` | Why |
| --- | --- | --- |
| Created by the Coordinator and passed into `View.init(viewModel:)` | `@ObservedObject private var viewModel` | The Coordinator owns the instance. Wrapping an injected object in `@StateObject` breaks SwiftUI state lifecycle. |
| Created privately inside the `View` itself | `@StateObject private var model = MyModel()` | The View owns the instance across re-renders. |

### One-shot actions vs live observation (`AsyncStream`)

Use `async throws` methods on the `ServiceProtocol` for one-shot mutations (such as saving a note, rescanning swaps, or broadcasting a transaction). Trigger them from action methods in the ViewModel (using `Task { ... }`), never from the View's `.task` modifier, so view disappearance does not cancel an in-flight transaction or hardware operation midway.

For passive live updates, return `AsyncStream` when updates cannot fail (such as state updates from `WalletDataModel`), or `AsyncThrowingStream<Model, Error>` with `for try await` when the stream performs actions that can fail:

```swift
public protocol TransactionDetailsServiceProtocol: Sendable {
    func transactionUpdates(txId: String) async -> AsyncStream<TransactionDetailsModel>
    func saveNote(txId: String, note: String) async throws
}
```

```swift
@MainActor
public final class TransactionDetailsViewModel: ObservableObject {
    @Published private(set) var details: TransactionDetailsModel?

    private let txId: String
    private let service: any TransactionDetailsServiceProtocol

    public func observe() async {
        for await update in await service.transactionUpdates(txId: txId) {
            self.details = update
        }
    }
}
```

Start observation in the View using `.task`:

```swift
public struct TransactionDetailsView: View {
    @ObservedObject private var viewModel: TransactionDetailsViewModel

    public init(viewModel: TransactionDetailsViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        ScrollView {
            // Screen content
        }
        .task {
            await viewModel.observe()
        }
    }
}
```

Two rules for `AsyncStream` implementations in `gaios` Service Adapters:
1. Yield the current cached value immediately when the stream is created. SwiftUI cancels `.task` when the view disappears and restarts it when the view reappears, so yielding the cached value immediately populates the screen without a separate `load()` call.
2. Clean up resources (such as cancelling forwarding tasks, stopping BLE scanning, or removing subscriber IDs) inside `continuation.onTermination` so cancelling `.task` on view disappearance never leaks tasks or listeners:

```swift
// In gaios/SwiftUIFeatures/TransactionDetails/TransactionDetailsServiceAdapter.swift
struct TransactionDetailsServiceAdapter: TransactionDetailsServiceProtocol {
    private let walletDataModel: WalletDataModel

    init(walletDataModel: WalletDataModel) {
        self.walletDataModel = walletDataModel
    }

    func transactionUpdates(txId: String) async -> AsyncStream<TransactionDetailsModel> {
        let (stream, continuation) = AsyncStream<TransactionDetailsModel>.makeStream()
        let task = Task {
            // walletDataModel.states() yields the cached WalletState immediately,
            // then emits subsequent updates until cancelled.
            for await update in await walletDataModel.states() {
                guard !Task.isCancelled else { break }
                if let model = Self.mapTransaction(txId: txId, from: update.state) {
                    continuation.yield(model)
                }
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in
            task.cancel()
        }
        return stream
    }
}
```

## 5. Navigation and routing

Keep `public enum Route` nested inside `<Screen>ViewModel.swift` instead of passing multiple closures to `init` or creating separate `*Route.swift` files.

### Routing rules

1. Declare `public enum Route` at the top of `<Screen>ViewModel` containing only navigation events that `<Screen>View` can trigger (such as pushing, popping, dismissing, or opening an external URL). Do not add `Route` cases for in-place error alerts; present blocking errors with a SwiftUI `.alert` bound to `@Published` ViewModel state. Add explicit labels to associated values when a type like `String` is not self-explanatory (such as `case share(text: String)` instead of `case share(String)`).
2. Accept `onRoute: @escaping (Route) -> Void = { _ in }` as the last argument of the ViewModel's `init`. The default `{ _ in }` allows `#Preview` blocks to omit `onRoute`.
3. Handle `route` with an exhaustive `switch` inside `<Feature>Coordinator` in `gaios`.

```swift
@MainActor
public final class TransactionDetailsViewModel: ObservableObject {
    public enum Route {
        case speedUp(txId: String)
        case moreInfo
        case openExplorer(url: URL)
        case share(text: String)
        case close
    }

    private let txId: String
    private let service: any TransactionDetailsServiceProtocol
    private let onRoute: (Route) -> Void

    public init(
        txId: String,
        service: any TransactionDetailsServiceProtocol,
        onRoute: @escaping (Route) -> Void = { _ in }
    ) {
        self.txId = txId
        self.service = service
        self.onRoute = onRoute
    }

    func speedUp() {
        onRoute(.speedUp(txId: txId))
    }

    func close() {
        onRoute(.close)
    }
}
```

Wiring the routes in `<Feature>Coordinator` in `gaios`:

```swift
let viewModel = TransactionDetailsViewModel(txId: txId, service: service) { [weak self] route in
    guard let self else { return }
    switch route {
    case .speedUp(let txId):
        self.presentSpeedUp(txId: txId)
    case .moreInfo:
        self.pushMoreInfo(txId: txId)
    case .openExplorer(let url):
        self.openExplorer(url: url)
    case .share(let text):
        self.presentShareSheet(text: text)
    case .close:
        self.navigationController.popViewController(animated: true)
    }
}
```

## 6. Hosting and bridging

### Hosting screens (`FixedDynamicTypeHostingController`)

Always wrap full SwiftUI screens in `FixedDynamicTypeHostingController` instead of raw `UIHostingController` so text sizing and locale settings match UIKit screens:

```swift
let viewModel = ReceiveViewModel(service: service) { [weak self] route in
    self?.handle(route)
}
let view = ReceiveView(viewModel: viewModel)
let hostingController = FixedDynamicTypeHostingController(rootView: view)
navigationController.pushViewController(hostingController, animated: true)
```

### Presenting a bottom sheet over a UIKit screen (`AppBottomSheetBridgeHost`)

When a SwiftUI screen presents its own bottom sheet, use `.appBottomSheet(...)` directly inside the SwiftUI view (see [Design System: Bottom sheets](DesignSystem/README.md#bottom-sheets)).

When a legacy UIKit `UIViewController` or Coordinator needs to present a SwiftUI bottom sheet, wrap the sheet content in `AppBottomSheetBridgeHost` inside `AppUI`:

```swift
public struct HomeWalletDeleteSheetHostView: View {
    public enum Action {
        case delete
        case cancel
    }

    private let walletName: String
    private let onDismiss: (Action?) -> Void

    public init(walletName: String, onDismiss: @escaping (Action?) -> Void) {
        self.walletName = walletName
        self.onDismiss = onDismiss
    }

    public var body: some View {
        AppBottomSheetBridgeHost(title: "id_delete_wallet", onDismiss: onDismiss) { dismiss in
            VStack(alignment: .leading, spacing: 12) {
                Text(walletName)
                    .font(.body.m)
                    .foregroundStyle(.text.subtle)

                HStack(spacing: 8) {
                    AppButton("id_cancel", variant: .secondary, size: .md) {
                        dismiss(.cancel)
                    }

                    AppButton("id_delete", variant: .negative, size: .md) {
                        dismiss(.delete)
                    }
                }
            }
            .appSheetPadding()
        }
    }
}
```

Present it from the `gaios` Coordinator with `.overFullScreen`, a `.clear` background, and `animated: false` so SwiftUI animates the sheet presentation itself:

```swift
let hostingController = FixedDynamicTypeHostingController(
    rootView: HomeWalletDeleteSheetHostView(walletName: walletName) { [weak self] action in
        self?.dismissSheetHost(animated: false) {
            if action == .delete {
                self?.deleteWallet()
            }
        }
    }
)
sheetHostController = hostingController
hostingController.modalPresentationStyle = .overFullScreen
hostingController.view.backgroundColor = .clear
navigationController.present(hostingController, animated: false)
```

### Presenting toasts (`AppToastCenter`)

Use `AppToastCenter.shared.show(...)` instead of the legacy UIKit `DropAlert`. Keep `AppToastCenter` `internal` to `AppUI`.

Because `AppToastCenter` manages its own dedicated overlay window at `.statusBar` level, toasts stay visible across screen navigation transitions (such as remaining visible for the standard duration after a screen pops). Trigger toasts directly inside `AppUI`, typically from the ViewModel right before calling `onRoute(.close)`. This keeps `Route` focused strictly on navigation, avoids exposing `AppToastCenter` to `gaios`, and allows direct use of `AppUI` dot-notation localization symbols:

```swift
// Inside the AppUI ViewModel
func rescanSwaps() {
    isLoading = true
    Task {
        do {
            try await service.rescanSwaps()
            guard !Task.isCancelled else { return }
            isLoading = false
            AppToastCenter.shared.show(.idSwapsProcessed, variant: .positive)
            onRoute(.close)
        } catch {
            guard !Task.isCancelled else { return }
            isLoading = false
            alert = .error(error)
        }
    }
}
```

The Coordinator in `gaios` handles only navigation:

```swift
// In the gaios Coordinator handling Route
case .close:
    navigationController.popViewController(animated: true)
```

## 7. Localization

`AppUI` uses String Catalogs (`.xcstrings`) with Xcode symbol generation enabled. Legacy `.strings` tables in `gaios` remain untouched for existing UIKit screens.

1. Use dot-notation symbols in SwiftUI views instead of string keys:
```swift
Text(.idCancel)
Text(.idSave)
Text(.idAttemptsRemainingD(Int32(attempts)))
```

> `DesignSystem` components currently accept `LocalizedStringKey` instead of `LocalizedStringResource`, so they do not support `.dotNotation` on their text parameters yet. An upcoming update will migrate all component text parameters to `LocalizedStringResource`. Until then, pass a string literal key (such as `"id_save"`).

2. Keep localization inside Views. In ViewModels and Models, expose typed state or enums and map them to localized text in the View:
```swift
// In TransactionDetailsModels.swift
public enum TransactionStatus: Sendable, Equatable {
    case unconfirmed
    case confirming(count: Int)
    case confirmed
}

// In TransactionDetailsView.swift
switch details.status {
case .unconfirmed:
    Text(.idUnconfirmed)
case .confirming(let count):
    Text(.idD6Confirmations(Int32(count)))
case .confirmed:
    Text(.idCompleted)
}
```
3. `FixedDynamicTypeHostingController` injects the active in-app language into SwiftUI via `.environment(\.locale, ...)`. When a component parameter requires a plain `String` instead of `LocalizedStringKey` or `LocalizedStringResource`, resolve it in the View using `@Environment(\.locale)` rather than `String(localized:)` (which uses `Locale.current`):
```swift
@Environment(\.locale) private var locale

private func localizedString(_ resource: LocalizedStringResource) -> String {
    var copy = resource
    copy.locale = locale
    return String(localized: copy)
}
```

## 8. Design system and view style

### Tokens and assets

All tokens, assets, and reusable components live in `AppUI/DesignSystem/`. See [`DesignSystem/README.md`](DesignSystem/README.md) for the full token and component reference, including how to add new colors, fonts, and images to `AppUI/DesignSystem/Resources/`.

1. Use semantic color tokens with leading-dot syntax (`.text.primary`, `.surface.raised`) instead of asset-name strings or hex values. Write `Color.text.primary` only when the compiler requires an explicit `Color` type:
```swift
Text(.idWalletDetails)
    .foregroundStyle(.text.primary)
    .background(.surface.raised)
```
2. Apply typography tokens before any modifier that turns `Text` into a generic `View` so custom line-height handling is preserved:
```swift
Text(.idTotalBalance)
    .font(.body.m)
    .foregroundStyle(.text.primary)
    .padding(.vertical, 8)
```
3. Reference images through Xcode's generated `ImageResource` namespaces (`.Icons`, `.Assets`, `.Branding`, `.Illustrations`) rather than string literals:
```swift
Image(.Icons.walletLight)
    .resizable()
    .scaledToFit()
    .frame(width: 24, height: 24)
```

### Layout and view style

1. Use `.appScreenPadding()` for full screens and `.appSheetPadding()` inside `AppBottomSheet`. Do not add extra outer `.padding(.horizontal, ...)` on containers that already use these modifiers. Always apply `.background(.surface.canvas)` after padding on a `VStack` screen, or on the outer `ScrollView` when scrollable:
```swift
// Static screen
VStack(spacing: 24) {
    contentSection
}
.appScreenPadding()
.background(.surface.canvas)

// Scrollable screen
ScrollView {
    VStack(alignment: .leading, spacing: 24) {
        contentSection
    }
    .appScreenPadding()
}
.background(.surface.canvas)
```
2. Control spacing between siblings with `VStack(spacing:)` or `HStack(spacing:)` instead of adding `.padding(.top)` or `.padding(.bottom)` to individual child views. Reserve `.padding(...)` for container insets:
```swift
VStack(alignment: .leading, spacing: 12) {
    Text(.idTitle)
        .font(.title.mSemiBold)
    Text(.idSubtitle)
        .font(.body.m)
}
```
3. Use 4-space indentation everywhere. Place each view modifier on its own line indented one level (4 spaces) under the view it modifies, and align container modifiers directly with the closing brace of the container:
```swift
VStack(alignment: .leading, spacing: 24) {
    Text(.idReceive)
        .font(.title.lSemiBold)
        .foregroundStyle(.text.primary)

    AppButton("id_share", variant: .primary, size: .lg) {
        viewModel.shareAddress()
    }
}
.appScreenPadding()
.background(.surface.canvas)
```
4. Follow the Swift API Design Guidelines for methods, properties, and subviews:
   - Name action methods as imperative verbs (`save()`, `copyAddress()`, `refresh()`), never UIKit event names (`didTapSave()`, `onCopyTapped()`).
   - Name boolean properties with `is`, `has`, or `can` prefixes (`isLoading`, `hasError`, `canSubmit`).
   - Extract subviews as computed properties when they take no parameters (`headerSection`, `footerActions`), and as `private func` only when they require arguments (`rowView(for item: TransactionItem)`).

## 9. Screen layout conventions

When a legacy screen is missing from Figma or a design frame differs from our component library, follow these layout rules:

1. Use `24` pt spacing (`VStack(spacing: 24)`) between distinct contextual sections on a screen.
2. For screens with a title and subtitle at the top and actions at the bottom:
   - Style the title with `.font(.title.lSemiBold)` and `.foregroundStyle(.text.primary)`, adding `.multilineTextAlignment(.center)` when centered.
   - Style the subtitle with `.font(.label.m)` and `.foregroundStyle(.text.subtle)`, adding `.multilineTextAlignment(.center)` when centered.
   - Place the title and subtitle inside their own `VStack(spacing: 8)`.
   - Keep bottom actions in a separate bottom container separated by `Spacer()`, not inside the text stack.
3. Group multiple buttons (`AppButton` + `AppButton`) or a button and a link (`AppButton` + `AppLink`) in a `VStack(spacing: 8)` or `HStack(spacing: 8)`. When placing an `AppLink` below a primary `AppButton`, apply `.padding(.vertical, 16)` to the `AppLink`:
```swift
VStack(spacing: 24) {
    VStack(spacing: 8) {
        Text(.idTitle)
            .font(.title.lSemiBold)
            .foregroundStyle(.text.primary)
            .multilineTextAlignment(.center)

        Text(.idSubtitle)
            .font(.label.m)
            .foregroundStyle(.text.subtle)
            .multilineTextAlignment(.center)
    }

    Spacer()

    VStack(spacing: 8) {
        AppButton("id_continue", variant: .primary, size: .lg) {
            viewModel.continueFlow()
        }

        AppLink("id_learn_more", size: .m) {
            viewModel.openLearnMore()
        }
        .padding(.vertical, 16)
    }
}
.appScreenPadding()
.background(.surface.canvas)
```
4. For form sections with a label above an interactive control (`AppTextField`, `AppSegmentedControl`, `AppFeeAmountField`), place the label and control in a `VStack(alignment: .leading, spacing: 8)` with `.font(.label.m)` and `.foregroundStyle(.text.primary)` on the label:
```swift
VStack(alignment: .leading, spacing: 8) {
    Text(.idWalletName)
        .font(.label.m)
        .foregroundStyle(.text.primary)

    AppTextField(
        text: $viewModel.walletName,
        placeholder: "id_wallet_name",
        accessibilityLabel: "id_wallet_name"
    )
}
```
5. Build custom interactive elements with `Button { ... } label: { ... }` rather than `.onTapGesture` (use `.onTapGesture` only when `Button` cannot be used). For interactive selection or action cards:
   - Style the title with `.font(.label.lMedium)` and `.foregroundStyle(.text.primary)`.
   - Style the optional description with `.font(.label.m)` and `.foregroundStyle(.text.subtle)`.
   - Place the optional `24x24` icon at the trailing edge of an `HStack` with `.foregroundStyle(.icon.base)` so it mirrors automatically in right-to-left (RTL) layouts.
   - Apply `.padding(.horizontal, 16)` and `.padding(.vertical, 12)`, a `.surface.base` background, and a `1` pt `.border.subtle` stroke with a `4` pt corner radius.
   - When stacking multiple cards in a list, use `8` pt spacing (`VStack(spacing: 8)` or `LazyVStack(spacing: 8)`):
```swift
VStack(spacing: 8) {
    ForEach(viewModel.options) { option in
        Button {
            viewModel.select(option)
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(.idOptionTitle)
                        .font(.label.lMedium)
                        .foregroundStyle(.text.primary)

                    Text(.idOptionDescription)
                        .font(.label.m)
                        .foregroundStyle(.text.subtle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(.Icons.caretRightLight)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(.icon.base)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.surface.base, in: RoundedRectangle(cornerRadius: 4))
            .overlay {
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(.border.subtle, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
    }
}
```
6. For bottom sheets (`AppBottomSheet` and `.appBottomSheet`):
   - Always use leading title alignment (`titleAlignment: .leading`) and show the close button (`showsCloseButton: true`), even if a Figma frame omits it.
   - Style sheet body text with `.font(.body.m)` and `.foregroundStyle(.text.subtle)`.
   - Use `12` pt spacing (`VStack(spacing: 12)`) between interactive inputs (such as `AppTextField` or `AppNoteTextArea`) and the confirmation button.
   - Apply `.appSheetPadding()` only to the root content stack inside the sheet:
```swift
.appBottomSheet(isPresented: $isShowingRename, title: "id_rename_wallet") {
    VStack(alignment: .leading, spacing: 12) {
        Text(.idEnterNewWalletName)
            .font(.body.m)
            .foregroundStyle(.text.subtle)

        AppTextField(
            text: $viewModel.walletName,
            placeholder: "id_wallet_name",
            accessibilityLabel: "id_wallet_name"
        )

        AppButton("id_save", variant: .primary, size: .lg) {
            viewModel.saveWalletName()
        }
    }
    .appSheetPadding()
}
```
7. For inline icon and label rows, use an `HStack(spacing: 8)` with the icon first and text second. Style the icon at `20x20` pt with `.foregroundStyle(.icon.subtle)` and the label with `.font(.label.m)` and `.foregroundStyle(.text.primary)`:
```swift
HStack(spacing: 8) {
    Image(.Icons.shieldCheckLight)
        .resizable()
        .scaledToFit()
        .frame(width: 20, height: 20)
        .foregroundStyle(.icon.subtle)
        .accessibilityHidden(true)

    Text(.idTwoFactorProtected)
        .font(.label.m)
        .foregroundStyle(.text.primary)
}
```
8. For secondary action menus in the navigation bar (such as the options menu on the Receive QR code screen), use a native SwiftUI `Menu` inside `.toolbar` instead of presenting a bottom sheet on iOS 26+ with Liquid Glass.

## 10. Accessibility

1. Hide decorative icons and illustrations from VoiceOver with `.accessibilityHidden(true)` when nearby text already explains their meaning. When an image or icon-only control stands alone, provide a localized `.accessibilityLabel(...)` describing its purpose or action:
```swift
// Decorative icon next to text
HStack(spacing: 8) {
    Image(.Icons.shieldCheckLight)
        .resizable()
        .scaledToFit()
        .frame(width: 20, height: 20)
        .foregroundStyle(.icon.subtle)
        .accessibilityHidden(true)

    Text(.idTwoFactorProtected)
        .font(.label.m)
        .foregroundStyle(.text.primary)
}

// Standalone icon action
AppIconButton(image: .Icons.copyLight, variant: .secondary, size: .md) {
    viewModel.copyAddress()
}
.accessibilityLabel(.idCopyAddress)
```
2. Use `.accessibilityAddTraits(.isHeader)` on screen titles and section headings outside the system navigation bar, and `.accessibilityAddTraits(isSelected ? .isSelected : [])` on selectable cards or rows. Use `.disabled(...)` instead of manual opacity changes so VoiceOver announces dimmed controls properly:
```swift
Text(.idTransactionDetails)
    .font(.title.lSemiBold)
    .foregroundStyle(.text.primary)
    .accessibilityAddTraits(.isHeader)
```
3. Group related read-only elements (such as a label and value row) into a single VoiceOver stop with `.accessibilityElement(children: .combine)`, or use `.accessibilityElement(children: .ignore)` with a custom `.accessibilityLabel(...)` when the spoken phrasing needs a specific order:
```swift
HStack {
    Text(.idNetworkFee)
        .font(.label.m)
        .foregroundStyle(.text.subtle)

    Spacer()

    Text(viewModel.formattedFee)
        .font(.label.mMedium)
        .foregroundStyle(.text.primary)
}
.accessibilityElement(children: .combine)
```
4. Always use dedicated modifiers (`.accessibilityLabel()`, `.accessibilityValue()`, `.accessibilityHint()`, `.accessibilityAddTraits()`, `.accessibilityHidden()`) instead of deprecated `.accessibility(label:)` variants.