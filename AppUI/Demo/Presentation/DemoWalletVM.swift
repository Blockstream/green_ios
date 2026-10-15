import SwiftUI
import Combine

@MainActor
public final class DemoWalletViewModel: ObservableObject {

    @Published public private(set) var demoData: WalletData?
    @Published public private(set) var isLoading = false
    @Published public private(set) var errorMessage: String?

    private let store: DemoStore
    private let onAccounts: () -> Void
    private var cancellables = Set<AnyCancellable>()

    public init(
        store: DemoStore,
        onAccounts: @escaping () -> Void = {}
    ) {
        self.store = store
        self.onAccounts = onAccounts

        store.$isLoading
            .receive(on: RunLoop.main)
            .sink { [weak self] isLoading in
                self?.isLoading = isLoading
            }
            .store(in: &cancellables)

        store.$errorMessage
            .receive(on: RunLoop.main)
            .sink { [weak self] errorMessage in
                self?.errorMessage = errorMessage
            }
            .store(in: &cancellables)

        store.$baseWalletData
            .combineLatest(store.$accounts)
            .map { baseWalletData, accounts -> WalletData? in
                guard let baseWalletData else {
                    return nil
                }

                return WalletData(
                    walletName: baseWalletData.walletName,
                    walletType: baseWalletData.walletType,
                    network: baseWalletData.network,
                    accountsCount: accounts.count,
                    isConnected: baseWalletData.isConnected,
                    isLoggedIn: baseWalletData.isLoggedIn
                )
            }
            .receive(on: RunLoop.main)
            .sink { [weak self] demoData in
                self?.demoData = demoData
            }
            .store(in: &cancellables)
    }

    public convenience init(demoService: any DemoServiceProtocol) {
        self.init(store: DemoStore(demoService: demoService))
    }

    public func showAccounts() {
        onAccounts()
    }

    public func loadIfNeeded() async {
        await store.loadIfNeeded()
    }

    public func load() async {
        await store.load()
    }
}
