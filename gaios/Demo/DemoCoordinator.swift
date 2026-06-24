import UIKit
import SwiftUI
import AppUI
import core

@MainActor
final class DemoCoordinator {

    private weak var navigationController: UINavigationController?
    private let store: DemoStore

    init(
        demoService: any DemoServiceProtocol,
        navigationController: UINavigationController?
    ) {
        self.navigationController = navigationController
        self.store = DemoStore(demoService: demoService)
    }

    func start() -> UIViewController {
        return FixedDynamicTypeHostingController(rootView: makeDemoView())
    }

    private func makeDemoView() -> DemoView {
        let viewModel = DemoViewModel(
            store: store,
            onAccounts: { [weak self] in
                self?.showAccounts()
            }
        )

        return DemoView(viewModel: viewModel)
    }

    private func showAccounts() {
        guard let navigationController else {
            return
        }

        navigationController.pushViewController(makeAccountsViewController(), animated: true)
    }

    private func makeAccountsViewController() -> UIViewController {
        let viewModel = DemoAccountsViewModel(store: store)

        return FixedDynamicTypeHostingController(
            rootView: DemoAccountsView(
                viewModel: viewModel
            )
        )
    }
}
