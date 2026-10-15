import UIKit
import SwiftUI
import AppUI
import core

private final class DemoRootHostingController: FixedDynamicTypeHostingController<DemoHomeView> {
    private let onFinish: () -> Void

    init(rootView: DemoHomeView, onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
        super.init(rootView: rootView)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isMovingFromParent || isBeingDismissed {
            onFinish()
        }
    }
}

@MainActor
final class DemoCoordinator {

    private weak var navigationController: UINavigationController?
    private let store: DemoStore
    private let onFinish: () -> Void

    init(
        demoService: any DemoServiceProtocol,
        navigationController: UINavigationController?,
        onFinish: @escaping () -> Void = {}
    ) {
        self.navigationController = navigationController
        self.store = DemoStore(demoService: demoService)
        self.onFinish = onFinish
    }

    func start() -> UIViewController {
        DemoRootHostingController(
            rootView: DemoHomeView(
                onDemoWalletView: { [weak self] in
                    self?.showDemoWalletView()
                },
                onDemoSettingsView: { [weak self] in
                    self?.showDemoSettingsView()
                }
            ),
            onFinish: onFinish
        )
    }

    private func showDemoWalletView() {
        guard let navigationController else {
            return
        }

        let viewModel = DemoWalletViewModel(
            store: store,
            onAccounts: { [weak self] in
                self?.showAccounts()
            }
        )

        let viewController = FixedDynamicTypeHostingController(
            rootView: DemoWalletView(viewModel: viewModel)
        )

        navigationController.pushViewController(viewController, animated: true)
    }

    private func showDemoSettingsView() {
        guard let navigationController else {
            return
        }

        let viewModel = DemoSettingsViewModel()

        let viewController = FixedDynamicTypeHostingController(
            rootView: DemoSettingsView(viewModel: viewModel)
        )

        viewController.title = String(localized: "id_app_settings", bundle: .main)
        viewController.navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "info.circle"),
            primaryAction: UIAction { _ in
                viewModel.showsInfo = true
            }
        )

        navigationController.pushViewController(viewController, animated: true)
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
