import SwiftUI
import Combine

@MainActor
public class DemoAccountsViewModel: ObservableObject {

    @Published var accounts: [AccountData]?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let store: DemoStore
    private var cancellables = Set<AnyCancellable>()

    public init(store: DemoStore) {
        self.store = store

        store.$accounts
            .receive(on: RunLoop.main)
            .sink { [weak self] accounts in
                self?.accounts = accounts
            }
            .store(in: &cancellables)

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
    }

    public convenience init(demoService: DemoServiceProtocol) {
        self.init(store: DemoStore(demoService: demoService))
    }

    @MainActor
    func loadAccounts() async {
        await store.loadIfNeeded()
    }

    @MainActor
    func archiveAccount(accountId: String) async {
        await store.archiveAccount(accountId: accountId)
    }

    @MainActor
    func clearError() {
        store.clearError()
    }
}
