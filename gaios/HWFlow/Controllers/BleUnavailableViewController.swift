import Foundation
import UIKit
import AsyncBluetooth
import Combine
import CoreBluetooth

enum BleUnavailableAction {
    case settings
    case cancel
}

enum BleUnavailableState {
    case powerOff
    case unauthorized
    case other
}

class BleUnavailableViewController: UIViewController {

    @IBOutlet weak var bgLayer: UIView!
    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var lblHint: UILabel!
    @IBOutlet weak var btnCancel: UIButton!
    @IBOutlet weak var btnSettings: UIButton!

    var state: BleUnavailableState = .other
    var centralManager: CentralManager = .shared
    private var bluetoothStateCancellable: AnyCancellable?
    private var isDismissing = false

    override func viewDidLoad() {
        super.viewDidLoad()

        setStyle()
        setContent()
        view.alpha = 0.0
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        observeBluetoothState()
        guard !isDismissing else { return }
        UIView.animate(withDuration: 0.3) {
            self.view.alpha = 1.0
        }
    }

    func setContent() {
        lblHint.text = "id_blockstream_uses_bluetooth_for".localized
        btnCancel.setTitle("id_cancel".localized, for: .normal)
        switch state {
        case .unauthorized:
            lblTitle.text = "id_grant_blockstream_bluetooth".localized
            btnSettings.setTitle("id_open_permissions".localized, for: .normal)
        case .other, .powerOff:
            lblTitle.text = "id_enable_bluetooth_from_ios".localized
            btnSettings.isHidden = true
        }
    }

    func setStyle() {
        cardView.setStyle(.alert)
        lblTitle.setStyle(.subTitle)
        lblHint.setStyle(.txtCard)
        btnCancel.setStyle(.outlinedWhite)
        btnSettings.setStyle(.primary)
    }

    func dismiss(_ action: BleUnavailableAction) {
        guard !isDismissing else { return }
        isDismissing = true
        bluetoothStateCancellable?.cancel()
        bluetoothStateCancellable = nil
        UIView.animate(withDuration: 0.3, animations: {
            self.view.alpha = 0.0
        }, completion: { _ in
            self.dismiss(animated: false)
        })
    }

    private func observeBluetoothState() {
        bluetoothStateCancellable = centralManager.eventPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] event in
                guard case .didUpdateState(.poweredOn) = event else { return }
                self?.dismiss(.cancel)
            }

        if centralManager.bluetoothState == .poweredOn {
            dismiss(.cancel)
        }
    }

    @IBAction func btnCancel(_ sender: Any) {
        dismiss(.cancel)
    }

    @IBAction func btnSettings(_ sender: Any) {
        switch state {
        case .powerOff:
            let url = URL(string: "App-Prefs:root=")
            if let url = url {
                UIApplication.shared.open(url)
            }
        default:
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }
        dismiss(.settings)
    }
}
