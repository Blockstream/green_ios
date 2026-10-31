import UIKit
#if DEBUG
import SwiftUI
import AppUI
#endif

import core
import ObjectiveC

enum HomeSection: Int, CaseIterable {
    case remoteAlerts
    case swWallet
    case ephWallet
    case hwWallet
    case chart
}

class HomeViewController: UIViewController {

    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var newWalletView: UIView!
    @IBOutlet weak var lblNewWallet: UILabel!
    @IBOutlet weak var btnNewWallet: UIButton!

    var headerH: CGFloat = 44.0
    var footerH: CGFloat = 54.0

    private var remoteAlert: RemoteAlert?
    private let priceChartViewModel = PriceChartViewModel()
    private var activeToken: NSObjectProtocol?

    override func viewDidLoad() {
        super.viewDidLoad()

        setContent()
        setStyle()
        setNavigationBarItems()

        ["WalletListCell", "AlertCardCell", "PriceChartCell"].forEach {
            tableView.register(UINib(nibName: $0, bundle: nil), forCellReuseIdentifier: $0)
        }
        remoteAlert = RemoteAlertManager.shared.alerts(screen: .home, networks: []).first

        AnalyticsManager.shared.delegate = self
        AnalyticsManager.shared.recordView(.home)
        AnalyticsManager.shared.appLoadingFinished()
        view.accessibilityIdentifier = AccessibilityIds.HomeScreen.view
        btnNewWallet.accessibilityIdentifier = AccessibilityIds.HomeScreen.btnSetUpNewWallet
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        Task { [weak self] in
            guard let self else { return }
            await self.priceChartViewModel.load()
            self.tableView.reloadData()
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        activeToken = NotificationCenter.default.addObserver(
            forName: UIScene.didActivateNotification,
            object: view.window?.windowScene,
            queue: .main,
            using: sceneDidActivate
        )
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)

        if let token = activeToken {
            NotificationCenter.default.removeObserver(token)
            activeToken = nil
        }
    }

    func setContent() {
        lblNewWallet.text = "id_set_up_a_new_wallet".localized
    }

    func setStyle() {
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }
        tableView.backgroundColor = UIColor.gBlackBg()
        newWalletView.setStyle(CardStyle.defaultStyle)
    }

    func setNavigationBarItems() {
        let settingsBtn = UIButton(type: .system)
        settingsBtn.translatesAutoresizingMaskIntoConstraints = false
        settingsBtn.setImage(UIImage(resource: .icGearSixLight), for: .normal)
        settingsBtn.accessibilityIdentifier = AccessibilityIds.HomeScreen.btnAppSettings
        settingsBtn.accessibilityLabel = "id_app_settings".localized
        settingsBtn.tintColor = .white
        settingsBtn.layer.cornerRadius = 22
        settingsBtn.layer.borderWidth = 1
        settingsBtn.layer.borderColor = UIColor.gGrayCardBorder().cgColor
        settingsBtn.backgroundColor = .gGrayCard()
        settingsBtn.addTarget(self, action: #selector(settingsBtnTapped), for: .touchUpInside)

        NSLayoutConstraint.activate([
            settingsBtn.widthAnchor.constraint(equalToConstant: 44),
            settingsBtn.heightAnchor.constraint(equalToConstant: 44)
        ])

        let settingsItem = UIBarButtonItem(customView: settingsBtn)
#if DEBUG
        navigationItem.rightBarButtonItems = [settingsItem, UIBarButtonItem(customView: designSystemButton())]
#else
        navigationItem.rightBarButtonItems = [settingsItem]
#endif

        guard let logoImage = UIImage(named: "ic_logo_blockstream") else { return }

        let logo = UIImageView(image: logoImage)
        logo.translatesAutoresizingMaskIntoConstraints = false
        logo.contentMode = .scaleAspectFit

        let targetHeight = logoImage.size.height
        let aspectRatio = logoImage.size.width / logoImage.size.height

        NSLayoutConstraint.activate([
            logo.heightAnchor.constraint(equalToConstant: targetHeight),
            logo.widthAnchor.constraint(equalTo: logo.heightAnchor, multiplier: aspectRatio)
        ])

        navigationItem.leftBarButtonItem = UIBarButtonItem(customView: logo)
    }

#if DEBUG
    private func designSystemButton() -> UIButton {
        let button = UIButton(type: .custom)
        button.frame = CGRect(x: 0, y: 0, width: 44, height: 44)
        button.accessibilityLabel = "Design System"
        button.addTarget(self, action: #selector(showDesignSystemCatalog), for: .touchUpInside)

        let icon = UIHostingConfiguration {
            Image(systemName: "paintpalette")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(red: 0.07, green: 0.72, blue: 0.65),
                            Color(red: 0.32, green: 0.43, blue: 0.96),
                            Color(red: 0.76, green: 0.32, blue: 0.87)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .dynamicTypeSize(.large)
        }
        .margins(.all, 0)
        .makeContentView()
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.isUserInteractionEnabled = false
        button.addSubview(icon)
        NSLayoutConstraint.activate([
            icon.centerXAnchor.constraint(equalTo: button.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: button.centerYAnchor)
        ])
        return button
    }

    @objc private func showDesignSystemCatalog() {
        let viewController = FixedDynamicTypeHostingController(rootView: DesignSystemCatalogView { [weak self] destination in
            let detail = FixedDynamicTypeHostingController(rootView: destination.content)
            detail.title = destination.title
            self?.navigationController?.pushViewController(detail, animated: true)
        })
        viewController.title = "Design System"
        navigationController?.pushViewController(viewController, animated: true)
    }
#endif

    func remoteAlertDismiss() {
        remoteAlert = nil
        tableView.reloadData()
    }

    func remoteAlertLink() {
        guard let link = remoteAlert?.link else { return }
        SafeNavigationManager.shared.navigate(link)
    }

    func walletDelete(_ index: String) {
        let storyboard = UIStoryboard(name: "Dialogs", bundle: nil)
        if let vc = storyboard.instantiateViewController(withIdentifier: "DialogDeleteViewController") as? DialogDeleteViewController {
            vc.modalPresentationStyle = .overFullScreen
            vc.delegate = self
            vc.index = index
            present(vc, animated: false, completion: nil)
        }
    }

    func walletRename(_ index: String) {
        let wallet = WalletsStorage.shared.get(for: index)
        let storyboard = UIStoryboard(name: "Dialogs", bundle: nil)
        if let vc = storyboard.instantiateViewController(withIdentifier: "DialogRenameViewController") as? DialogRenameViewController {
            vc.modalPresentationStyle = .overFullScreen
            vc.delegate = self
            vc.index = index
            vc.prefill = wallet?.name ?? ""
            present(vc, animated: false, completion: nil)
        }
    }

    func getWalletFromTableView(_ indexPath: IndexPath) -> Wallet? {
        switch HomeSection(rawValue: indexPath.section) {
        case .swWallet:
            return WalletsStorage.shared.sws[indexPath.row]
        case .ephWallet:
            return WalletsStorage.shared.ephs[indexPath.row]
        case .hwWallet:
            return WalletsStorage.shared.hwsVisible[indexPath.row]
        default:
            return nil
        }
    }

    func goWallet(walletId: String) {
        if let wm = WalletsRepository.shared.get(for: walletId), wm.logged {
            WalletNavigator.navLogged(walletId: walletId)
        } else {
            if let vc = WalletNavigator.login(walletId: walletId, autologin: true) {
                navigationController?.pushViewController(vc, animated: true)
            }
        }
    }

    func onTapOverview(_ indexPath: IndexPath) {
        if let wallet = getWalletFromTableView(indexPath) {
            goWallet(walletId: wallet.id)
        }
    }

    func isOverviewSelected(_ wallet: Wallet) -> Bool {
        WalletsRepository.shared
            .get(for: wallet.id)?.activeNetworkIds.count ?? 0 > 0
    }

    @objc private func sceneDidActivate(_ notification: Notification) {
        Task { [weak self] in
            guard let self else { return }
            await self.priceChartViewModel.load()
            self.tableView.reloadData()
        }
    }
    @objc private func settingsBtnTapped() {
        let storyboard = UIStoryboard(name: "AppSettings", bundle: nil)
        if let vc = storyboard.instantiateViewController(withIdentifier: "AppSettingsViewController") as? AppSettingsViewController {
            navigationController?.pushViewController(vc, animated: true)
        }
    }
    @IBAction func btnNewWallet(_ sender: Any) {
        newWalletView.pressAnimate {
            let hwFlow = UIStoryboard(name: "OnBoard", bundle: nil)
            if let vc = hwFlow.instantiateViewController(withIdentifier: "GetStartedOnBoardViewController") as? GetStartedOnBoardViewController {
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
    }
}

extension HomeViewController: UITableViewDelegate, UITableViewDataSource {

    private func canEditRow(at indexPath: IndexPath) -> Bool {
        switch HomeSection(rawValue: indexPath.section) {
        case .swWallet, .ephWallet, .hwWallet:
            return true
        default:
            return false
        }
    }

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        return canEditRow(at: indexPath)
    }
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard canEditRow(at: indexPath) else {
            return nil
        }
        let renameTitle = "id_rename".localized
        let deleteTitle = "id_delete".localized

        let renameRowAction = UIContextualAction(style: .normal, title: renameTitle) { [weak self] (_, _, completed) -> Void in
            if let wallet = self?.getWalletFromTableView(indexPath) {
                self?.walletRename(wallet.id)
            }
            completed(true)
        }
        let pencilImage = UIImage(named: "ic_wallet_list_pencil")?.withRenderingMode(.alwaysOriginal)
        pencilImage?.setSwipeTag(AccessibilityIds.CommonElements.ctaSwipeEditAction)
        renameRowAction.image = pencilImage

        let deleteRowAction = UIContextualAction(style: .destructive, title: deleteTitle) { [weak self] (_, _, completed) -> Void in
            if let wallet = self?.getWalletFromTableView(indexPath) {
                self?.walletDelete(wallet.id)
            }
            completed(true)
        }
        let binImage = UIImage(named: "ic_wallet_list_bin")?.withRenderingMode(.alwaysOriginal)
        binImage?.setSwipeTag(AccessibilityIds.CommonElements.ctaSwipeDeleteAction)
        deleteRowAction.image = binImage

        let configuration = UISwipeActionsConfiguration(actions: [deleteRowAction, renameRowAction])
        configuration.performsFirstActionWithFullSwipe = false

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard let self = self, let cell = tableView.cellForRow(at: indexPath) else { return }

            let searchRoot: UIView = {
                if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
                   let window = scene.windows.first(where: { $0.isKeyWindow }) {
                    return window
                }
                return self.view
            }()

            // Candidate views are those overlapping the cell's vertical area and located to the right of the cell
            let candidates = searchRoot.allSubviews().filter { cand in
                let candFrameInTable = cand.convert(cand.bounds, to: tableView)
                // overlapping vertically
                let verticalOverlap = candFrameInTable.minY < cell.frame.maxY && candFrameInTable.maxY > cell.frame.minY
                // positioned to the right of cell's content area (swipe actions appear beside the cell)
                let toTheRight = candFrameInTable.minX >= cell.frame.maxX - 1
                return verticalOverlap && toTheRight
            }
            var attached = 0
            for view in candidates {
                // try finding a tagged image view inside the candidate first
                let imageViews = view.allSubviews().compactMap({ $0 as? UIImageView })
                var foundTag: String?
                for iv in imageViews {
                    if let tag = iv.image?.swipeTag() {
                        foundTag = tag
                        break
                    }
                }
                if let tag = foundTag {
                    view.isAccessibilityElement = true
                    view.accessibilityIdentifier = tag
                    view.accessibilityLabel = tag
                    print("Tagged: \(tag)")
                    attached += 1
                }
            }
        }
        return configuration
    }
    func numberOfSections(in tableView: UITableView) -> Int {
        return HomeSection.allCases.count
    }
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {

        switch HomeSection(rawValue: section) {
        case .remoteAlerts:
            return remoteAlert != nil ? 1 : 0
        case .chart:
            return 1
        case .swWallet:
            return WalletsStorage.shared.sws.count
        case .ephWallet:
            return WalletsStorage.shared.ephs.count
        case .hwWallet:
            return WalletsStorage.shared.hwsVisible.count
        default:
            return 0
        }
    }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch HomeSection(rawValue: indexPath.section) {
        case .remoteAlerts:
            if let cell = tableView.dequeueReusableCell(withIdentifier: "AlertCardCell", for: indexPath) as? AlertCardCell, let remoteAlert = self.remoteAlert {
                cell.configure(AlertCardCellModel(type: .remoteAlert(remoteAlert)),
                               onLeft: nil,
                               onRight: (remoteAlert.link ?? "" ).isEmpty ? nil : {[weak self] in
                    self?.remoteAlertLink() // to solve cylomatic complexity
                },
                               onDismiss: {[weak self] in
                    self?.remoteAlertDismiss()
                })
                cell.selectionStyle = .none
                return cell
            }
        case .chart:
            if let cell = tableView.dequeueReusableCell(withIdentifier: PriceChartCell.identifier, for: indexPath) as? PriceChartCell {
                cell.configure(
                    priceChartViewModel.cellModel(),
                    timeFrame: priceChartViewModel.timeFrame,
                    onBuy: nil,
                    onNewFrame: { [weak self] timeFrame in
                        self?.priceChartViewModel.timeFrame = timeFrame
                    })
                cell.selectionStyle = .none
                return cell
            }
        case .swWallet:
            let wallet = WalletsStorage.shared.sws[indexPath.row]
            if let cell = tableView.dequeueReusableCell(withIdentifier: "WalletListCell") as? WalletListCell {
                cell.configure(item: wallet,
                               indexPath: indexPath,
                               onTap: { [weak self] indexPath in self?.onTapOverview(indexPath) })
                cell.selectionStyle = .none
                cell.buttonView.accessibilityIdentifier = AccessibilityIds.CommonElements.cellWalletSelect(indexPath.row)
                return cell
            }
        case .ephWallet:
            let wallet = WalletsStorage.shared.ephs[indexPath.row]
            if let cell = tableView.dequeueReusableCell(withIdentifier: "WalletListCell") as? WalletListCell {
                cell.configure(item: wallet,
                               indexPath: indexPath,
                               onTap: { [weak self] indexPath in self?.onTapOverview(indexPath) })
                cell.selectionStyle = .none
                cell.buttonView.accessibilityIdentifier = AccessibilityIds.CommonElements.cellWalletSelect(indexPath.row)
                return cell
            }
        case .hwWallet:
            let wallet = WalletsStorage.shared.hwsVisible[indexPath.row]
            if let cell = tableView.dequeueReusableCell(withIdentifier: "WalletListCell") as? WalletListCell {
                cell.configure(
                    item: wallet,
                    indexPath: indexPath,
                    onTap: { [weak self] indexPath in self?.onTapOverview(indexPath) })
                cell.selectionStyle = .none
                cell.buttonView.accessibilityIdentifier = AccessibilityIds.CommonElements.cellWalletSelect(indexPath.row)
                return cell
            }
        default:
            break
        }

        return UITableViewCell()
    }
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        switch HomeSection(rawValue: section) {
        case .swWallet:
            return headerH
        case .chart:
            return headerH
        default:
            return 0.1
        }
    }
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        switch HomeSection(rawValue: section) {
        case .swWallet:
            return headerView("id_my_wallets".localized)
        case .chart:
            return headerView("id_bitcoin_price".localized)
        default:
            return nil
        }
    }
}

extension HomeViewController {
    func headerView(_ txt: String) -> UIView {
        guard let tView = tableView else { return UIView(frame: .zero) }
        let section = UIView(frame: CGRect(x: 0, y: 0, width: tView.frame.width, height: headerH))
        section.backgroundColor = UIColor.gBlackBg()
        let title = UILabel(frame: .zero)
        title.setStyle(.txtSectionHeader)
        title.text = txt
        title.textColor = UIColor.gGrayTxt()
        title.numberOfLines = 0
        title.translatesAutoresizingMaskIntoConstraints = false
        section.addSubview(title)
        NSLayoutConstraint.activate([
            title.centerYAnchor.constraint(equalTo: section.centerYAnchor, constant: 10.0),
            title.leadingAnchor.constraint(equalTo: section.leadingAnchor, constant: 24),
            title.trailingAnchor.constraint(equalTo: section.trailingAnchor, constant: -24)
        ])
        return section
    }
}

extension HomeViewController: AnalyticsManagerDelegate {
    func remoteConfigIsReady() {
        DispatchQueue.main.async {
            self.remoteAlert = RemoteAlertManager.shared.alerts(screen: .home, networks: []).first
            self.tableView.reloadData()
        }
    }
}

extension HomeViewController: UIPopoverPresentationControllerDelegate {

    func adaptivePresentationStyle(for controller: UIPresentationController) -> UIModalPresentationStyle {
        return .none
    }

    func presentationController(_ controller: UIPresentationController, viewControllerForAdaptivePresentationStyle style: UIModalPresentationStyle) -> UIViewController? {
        return UINavigationController(rootViewController: controller.presentedViewController)
    }
}

extension HomeViewController: DialogRenameViewControllerDelegate, DialogDeleteViewControllerDelegate {
    func didRename(name: String, index: String?) {
        if let index = index, var wallet = WalletsStorage.shared.get(for: index) {
            wallet.name = name
            WalletsStorage.shared.upsert(wallet)
            AnalyticsManager.shared.renameWallet()
            tableView.reloadData()
        }
    }
    func didDelete(_ index: String?) {
        if let index = index, let wallet = WalletsStorage.shared.get(for: index) {
            Task {
                self.startLoader(message: "id_removing_wallet".localized)
                await WalletsStorage.shared.remove(wallet)
                await MainActor.run {
                    self.stopLoader()
                    AnalyticsManager.shared.deleteWallet()
                    if WalletsStorage.shared.wallets.isEmpty {
                        WalletNavigator.navStarted()
                    } else {
                        tableView.reloadData()
                    }
                }
            }
        }
    }
    func didCancel() {}
}
