import UIKit
import LocalAuthentication
import CoreBluetooth
import AsyncBluetooth
import Combine

import hw
import core

enum ConnectionState: Equatable {
    case watchonly
    case wait
    case scan
    case connect
    case connected
    case auth(JadeVersionInfo?)
    case login
    case logged
    case none
    case errorWatchonly
    case error(Error?)
    case firmware(String?)
    static func == (lhs: ConnectionState, rhs: ConnectionState) -> Bool {
        lhs.value == rhs.value
    }
    var value: String? {
        return String(describing: self).components(separatedBy: "(").first
    }
}

class ConnectViewController: HWFlowBaseViewController {
   
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var lblSubtitle: UILabel!
    //@IBOutlet weak var image: UIImageView!
    @IBOutlet weak var retryButton: UIButton!
    @IBOutlet weak var retryWoButton: UIButton!
    @IBOutlet weak var progressView: ProgressView!

    private var activeToken: NSObjectProtocol?
    private var loginStatusTimer: Timer?
    private var statusRange: NSRange?
    var firmwareContinuation: CheckedContinuation<Firmware?, Never>?
    var watchonlyContinuation: CheckedContinuation<EnableBiometricsDialogAction, Never>?

    var viewModel: ConnectViewModel!

    private var selectedItem: ScanListItem?
    private var hasCredentials: Bool { viewModel.wallet.hasWoCredentials || viewModel.wallet.hasWoBioCredentials || viewModel.wallet.hasBioPin }
    private var isQRmode: Bool { viewModel.wallet.uuid == nil }

    var state: ConnectionState = .none {
        didSet {
            DispatchQueue.main.async { [weak self] in
                self?.updateLoginStatusTimer(for: self?.state ?? .none)
                self?.reload()
            }
        }
    }

    @MainActor
    private func updateLoginStatusTimer(for state: ConnectionState) {
        invalidateLoginStatusTimer()
        guard state == .login else { return }
        loginStatusTimer = Timer.scheduledTimer(withTimeInterval: StatusPageMessageHelper.delaySeconds, repeats: false) { [weak self] timer in
            timer.invalidate()
            guard let self = self else { return }
            self.loginStatusTimer = nil
            Task { @MainActor in
                self.showStatusDelayMessage()
            }
        }
    }

    @MainActor
    private func invalidateLoginStatusTimer() {
        loginStatusTimer?.invalidate()
        loginStatusTimer = nil
    }

    @MainActor
    func reload() {
        switch state {
        case .watchonly:
            progress("id_connecting".localized)
            progressView.isHidden = false
            retryButton.isHidden = true
            retryWoButton.isHidden = true
            progress("")
        case .wait:
            progressView.isHidden = true
            retryButton.isHidden = false
            retryWoButton.isHidden = !hasCredentials
            if hasCredentials {
                progress("id_try_face_id_again_or_enter_your".localized)
            } else {
                progress("id_enter_your_pin".localized)
            }
        case .scan:
            progressView.isHidden = false
            retryButton.isHidden = true
            retryWoButton.isHidden = true
            progress("id_looking_for_device".localized)
        case .connect:
            progressView.isHidden = false
            retryButton.isHidden = true
            retryWoButton.isHidden = true
            progress("id_connecting".localized)
        case .connected:
            progressView.isHidden = false
            retryButton.isHidden = true
            retryWoButton.isHidden = true
            progress("id_connecting".localized)
        case .auth(let version):
            progressView.isHidden = false
            retryButton.isHidden = true
            retryWoButton.isHidden = true
            if !viewModel.isJade {
                progress("id_connect_your_ledger_to_use_it".localized)
            } else if version?.jadeHasPin ?? false {
                progress("id_unlock_jade_to_continue".localized)
            } else {
                progress("id_enter_and_confirm_a_unique_pin".localized)
            }
        case .login:
            progressView.isHidden = false
            retryButton.isHidden = true
            retryWoButton.isHidden = true
            progress("id_logging_in".localized)
        case .none:
            progressView.isHidden = true
            retryButton.isHidden = true
            retryWoButton.isHidden = true
            progress("")
        case .logged:
            progressView.isHidden = false
            WalletsStorage.shared.upsert(viewModel.wallet)
            WalletNavigator.navLogged(walletId: viewModel.wallet.id)
        case .errorWatchonly:
            progressView.isHidden = true
            retryButton.isHidden = false
            retryWoButton.isHidden = !hasCredentials
            lblSubtitle.text = "id_try_face_id_again_or_connect".localized
        case .error(let err):
            progressView.isHidden = true
            retryButton.isHidden = false
            retryWoButton.isHidden = !hasCredentials
            if let loginError = err as? LoginError, case .walletsJustRestored = loginError {
                lblSubtitle.text = loginError.description().localized
            } else if let err = err {
                let txt = viewModel.bleHwManager.toBleError(err, network: nil).localizedDescription
                lblSubtitle.text = txt.localized
                logger.info("error: \(txt)")
            }
        case .firmware(let hash):
            progressView.isHidden = false
            let text = progressLoaderMessage(
                title: "id_updating_firmware".localized,
                subtitle: hash != nil ? "Hash: \(hash ?? "")" : "")
            lblSubtitle.attributedText = text
        }
        if isQRmode {
            retryButton.isHidden = true
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setContent()
        setStyle()
        viewModel.updateState = { self.state = $0 }
        viewModel.delegate = self
        if viewModel.autologin {
            if hasCredentials {
                Task { [weak self] in
                    await self?.loginSinglesig()
                }
            } else {
                Task { [weak self] in
                    await self?.startScan()
                }
            }
        } else {
            state = .wait
        }
    }

    func authenticated() async throws -> Bool {
        let context = LAContext()
        var error: NSError?
        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            return try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Authentication")
        }
        return false
    }

    func loginSinglesig() async {
        if self.viewModel.wallet.hasBioPin {
            await loginBiometric(method: .AuthKeyBiometric)
        } else if self.viewModel.wallet.hasManualPin {
            await loginBiometric(method: .AuthKeyPIN)
        } else if self.viewModel.wallet.hasWoBioCredentials {
            await loginBiometric(method: .AuthKeyWoBioCredentials)
        } else {
            switch AuthenticationTypeHandler.biometryType {
            case .faceID, .touchID:
                let evaluate = try? await authenticated()
                if evaluate ?? false {
                    await loginBiometric(method: .AuthKeyWoCredentials)
                } else {
                    state = .errorWatchonly
                }
            default:
                await loginBiometric(method: .AuthKeyWoCredentials)
            }
        }
    }

    @MainActor
    func setContent() {
        retryButton.isHidden = true
        retryWoButton.isHidden = true
        retryButton.setTitle("id_connect_with_bluetooth".localized, for: .normal)
        retryWoButton.setTitle("", for: .normal)
        lblTitle.text = viewModel.wallet.name
        lblSubtitle.text = ""
        switch AuthenticationTypeHandler.biometryType {
        case .faceID:
            retryWoButton.setImage(UIImage(systemName: "faceid"), for: .normal)
        case .touchID:
            retryWoButton.setImage(UIImage(systemName: "touchid"), for: .normal)
        default:
            retryWoButton.setImage(UIImage(), for: .normal)
        }
    }

    func setStyle() {
        retryButton.setStyle(.inline)
        lblTitle.setStyle(.subTitle24)
        lblSubtitle.setStyle(.txtCard)
        lblSubtitle.isUserInteractionEnabled = true
        lblSubtitle.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onSubtitleTap(_:))))
        lblSubtitle.numberOfLines = 0
        lblSubtitle.translatesAutoresizingMaskIntoConstraints = false
        retryWoButton.backgroundColor = UIColor.gAccent()
        retryWoButton.cornerRadius = retryWoButton.frame.size.width / 2
    }

    @MainActor
    private func showStatusDelayMessage() {
        let styled = StatusPageMessageHelper.styleMessage(NSAttributedString(string: StatusPageMessageHelper.delayMessage))
        statusRange = styled.statusRange
        lblSubtitle.attributedText = styled.message
    }

    @objc private func onSubtitleTap(_ gesture: UITapGestureRecognizer) {
        guard let range = statusRange,
              let attributedText = lblSubtitle.attributedText,
              let url = StatusPageMessageHelper.url else {
            return
        }

        if StatusPageMessageHelper.didTap(label: lblSubtitle, inRange: range, attributedText: attributedText, gesture: gesture) {
            SafeNavigationManager.shared.navigate(url)
        }
    }

    @objc func progressTor(_ notification: NSNotification) {
        if let info = notification.userInfo as? [String: Any],
           let tor = TorNotification.from(info) as? TorNotification {
            progress("id_tor_status".localized + " \(tor.progress)%")
        }
    }

    func onScannedDevice(_ item: ScanListItem) {
        AnalyticsManager.shared.hwwConnect(wallet: viewModel.wallet)

        viewModel?.type = item.type
        viewModel?.peripheralID = item.identifier
        viewModel.wallet.uuid = item.identifier
        if !viewModel.firstConnection {
            state = .connect
        }

        Task {
            let task = Task { try await handleLogin(isJade: viewModel.isJade, firstConnection: viewModel.firstConnection) }
            switch await task.result {
            case .success:
                state = .logged
            case .failure(let error):
                try? await viewModel.bleHwManager.disconnect()
                switch error {
                case LoginError.walletsJustRestored:
                    showAlert(
                        title: "id_error".localized,
                        message: error.description().localized,
                        completion: {
                            self.navigationController?.popToRootViewController(animated: true)
                        }
                    )
                case HWError.Rebooted:
                    state = .none
                    Task { await startScan() }
                default:
                    state = .error(error)
                }
            }
        }
    }
    nonisolated func handleLogin(isJade: Bool, firstConnection: Bool) async throws {
        let wallet = await viewModel.wallet
        await viewModel.stopScan()
        try await viewModel.connect()
        if isJade {
            let bleHw = await viewModel.bleHwManager
            let targetNetwork = await viewModel.targetNetwork
            // Skip login only if the ble session belongs to this wallet:
            // two wallets on the same device must not share a session.
            let alreadyLogged = WalletManager.current?.logged(on: bleHw.hwProtocol, network: targetNetwork) == true
                && WalletsStorage.shared.current?.id == wallet.id
            // loginJade refreshes watch-only credentials after a new login.
            // An existing session on this device does not.
            if !alreadyLogged {
                try await viewModel.loginJade()
            }
        } else {
            try await viewModel.loginLedger()
        }
        if isJade {
            if let (version, lastFirmware) = try? await viewModel.checkFirmware(), let version, let lastFirmware {
                if let confirmedFirmware = await suspendFirmwareViewController(version: version, lastFirmware: lastFirmware) {
                    try? await handleFirmwareUpdate(firmware: confirmedFirmware)
                    try await viewModel.bleHwManager.disconnect()
                    try await Task.sleep(nanoseconds: 5 * 1_000_000_000)
                    throw HWError.Rebooted("Firmware upgraded")
                }
            }
            if firstConnection && AuthenticationTypeHandler.supportsBiometricAuthentication() {
                try await handleBiometricSetup()
            }
        }
    }
    func handleBiometricSetup() async throws {
        // The firmware prompt can change the active wallet before this runs.
        let wm = WalletsRepository.shared.get(for: viewModel.wallet)
        let hasNoMultisig = (wm?.accounts ?? []).filter({ $0.network.multisig }).isEmpty
        if hasNoMultisig {
            let action = await suspendEnableBiometricsDialogViewController()
            if action == .bio, let wm {
                try? await viewModel.createJadeWatchonly(wm: wm)
            }
        }
    }
    func handleFirmwareUpdate(firmware: Firmware) async throws {
        await MainActor.run {
            self.state = .firmware(nil)
        }
        let binary = try await Task.detached(priority: .userInitiated) { [weak viewModel] in
            try await viewModel?.bleHwManager.fetchFirmware(firmware: firmware)
        }.value
        guard let binary else {
            throw HWError.NoNewFirmwareFound("No New Firmware Found".localized)
        }
        let hash = viewModel?.bleHwManager.jade?.jade.sha256(binary)
        let hashHex = hash?.hex.separated(by: " ", every: 8)
        await MainActor.run {
            self.state = .firmware(hashHex)
        }
        let success = try await Task.detached(priority: .userInitiated) { [weak viewModel] in
            try await viewModel?.bleHwManager.updateFirmware(firmware: firmware, binary: binary)
        }.value
        await MainActor.run {
            if success ?? false {
                DropAlert().success(message: "id_firmware_update_completed".localized)
            } else {
                DropAlert().error(message: "id_firmware_update_failed".localized)
            }
        }
    }
    func suspendEnableBiometricsDialogViewController() async -> EnableBiometricsDialogAction {
        return await withCheckedContinuation { continuation in
            self.watchonlyContinuation = continuation
            DispatchQueue.main.async {
                let vc = self.enableBiometricsDialogViewController()
                self.present(vc, animated: true)
            }
        }
    }
    func enableBiometricsDialogViewController() -> EnableBiometricsDialogViewController {
        let storyboard = UIStoryboard(name: "HWDialogs", bundle: nil)
        let vc = storyboard.instantiateViewController(identifier: "EnableBiometricsDialogViewController") { coder in
            EnableBiometricsDialogViewController(coder: coder, delegate: self)
        }
        vc.modalPresentationStyle = .fullScreen
        return vc
    }
    func suspendFirmwareViewController(version: JadeVersionInfo, lastFirmware: Firmware) async -> Firmware? {
        return await withCheckedContinuation { continuation in
            self.firmwareContinuation = continuation
            DispatchQueue.main.async {
                let vc = self.updateFirmwareViewController(version: version, lastFirmware: lastFirmware)
                vc.delegate = self
                vc.modalPresentationStyle = .fullScreen
                self.present(vc, animated: true)
            }
        }
    }
    func updateFirmwareViewController(version: JadeVersionInfo, lastFirmware: Firmware) -> UpdateFirmwareViewController {
        let storyboard = UIStoryboard(name: "HWFlow", bundle: nil)
        // swiftlint:disable force_cast
        let vc = storyboard.instantiateViewController(withIdentifier: "UpdateFirmwareViewController") as! UpdateFirmwareViewController
        vc.firmware = lastFirmware
        vc.version = version.jadeVersion
        vc.delegate = self
        return vc
    }

    @IBAction func retryWoBtnTapped(_ sender: Any) {
        Task {
            await self.loginSinglesig()
        }
    }

    @IBAction func retryBtnTapped(_ sender: Any) {
        setContent()
        connectViaBle()
    }

    func connectViaBle() {
        Task {
            await stopScan()
            await startScan()
        }
    }

    func loginBiometric(method: AuthenticationTypeHandler.AuthType) async {
        let task = Task.detached { [weak self] in
            try await self?.viewModel.loginJadeWatchonly(method: method)
        }
        switch await task.result {
        case .success:
            state = .logged
        case .failure(let error):
            state = .wait
            switch error as? HWError {
            case .Declined:
                break
            case .Disconnected(let error), .InvalidResponse(let error):
                DropAlert().error(message: error.localized)
            default:
                DropAlert().error(message: error.description().localized)
            }
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        NotificationCenter.default.addObserver(self, selector: #selector(progressTor), name: NSNotification.Name(rawValue: EventType.Tor.rawValue), object: nil)
        progressView.isAnimating = true
        activeToken = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main, using: applicationDidBecomeActive)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        invalidateLoginStatusTimer()
        NotificationCenter.default.removeObserver(self, name: NSNotification.Name(rawValue: EventType.Tor.rawValue), object: nil)
        Task { [weak self] in
            await self?.stopScan()
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        progressView.isAnimating = true
    }

    deinit {
        loginStatusTimer?.invalidate()
        print("deinit")
    }

    @MainActor
    func startScan() async {
        state = .scan
        selectedItem = nil
        do {
            try await viewModel.startScan(deviceType: self.viewModel.isJade ? .Jade : .Ledger)
        } catch {
            switch error {
            case BluetoothError.bluetoothUnavailable(_):
                progress("id_enable_bluetooth".localized)
            default:
                progress(error.localizedDescription)
            }
        }
    }
    @MainActor
    func showBleUnavailable() {
        let centralManager = viewModel.bleHwManager.centralManager
        var state: BleUnavailableState = .other
        switch centralManager.bluetoothState {
        case .unauthorized:
            state = .unauthorized
        case .poweredOff:
            state = .powerOff
        default:
            state = .other
        }
        let storyboard = UIStoryboard(name: "BleUnavailable", bundle: nil)
        if let vc = storyboard.instantiateViewController(withIdentifier: "BleUnavailableViewController") as? BleUnavailableViewController {
            vc.state = state
            vc.centralManager = centralManager
            vc.modalPresentationStyle = .overFullScreen
            present(vc, animated: false, completion: nil)
        }
    }

    @MainActor
    func stopScan() async {
        await viewModel.stopScan()
    }

    @MainActor
    func progress(_ txt: String) {
        statusRange = nil
        DispatchQueue.main.async { [weak self] in
            self?.lblSubtitle.text = txt
        }
    }
}

extension ConnectViewController: UpdateFirmwareViewControllerDelegate {
    func didUpdate(version: String, firmware: Firmware) {
        firmwareContinuation?.resume(returning: firmware)
        firmwareContinuation = nil
    }

    func didSkip() {
        firmwareContinuation?.resume(returning: nil)
        firmwareContinuation = nil
    }
}
extension ConnectViewController: EnableBiometricsDialogViewControllerDelegate {
    func onEnableBioAction(_ action: EnableBiometricsDialogAction) {
        watchonlyContinuation?.resume(returning: action)
        watchonlyContinuation = nil
    }
}

extension ConnectViewController: ConnectViewModelDelegate {
    func onScan(peripherals: [ScanListItem]) {
        if self.selectedItem != nil { return }
        if let item = peripherals.filter({ $0.identifier == self.viewModel.wallet.uuid || $0.name == self.viewModel.wallet.name }).first {
            self.selectedItem = item
            self.onScannedDevice(item)
        }
    }
    func onError(message: String) {
        DropAlert().error(message: message.localized)
    }
    func onUpdateState(_ state: CBManagerState, isScanning: Bool) {
        switch state {
        case .poweredOn:
            switch self.state {
            case .scan:
                if !isScanning || self.viewModel.state == .none {
                    Task { [weak self] in
                        await self?.startScan()
                    }
                }
            default:
                break
            }
        case .poweredOff:
            switch self.state {
            case .scan:
                if !isScanning {
                    progress("id_enable_bluetooth".localized)
                    showBleUnavailable()
                    Task { [weak self] in
                        await self?.stopScan()
                    }
                }
            default:
                break
            }
        default:
            break
        }
    }
}
