import Foundation
import UIKit
import core

class ContactUsViewController: KeyboardViewController {

    @IBOutlet weak var btnSubmit: UIButton!
    @IBOutlet weak var lblHint: UILabel!

    @IBOutlet weak var emailField: UITextField!
    @IBOutlet weak var messageTextView: UITextView!
    @IBOutlet weak var lblCounter: UILabel!
    @IBOutlet weak var emailBox: UIView!
    @IBOutlet weak var messageBox: UIView!
    @IBOutlet weak var lblPlaceMessage: UILabel!
    @IBOutlet weak var lblLogs: UILabel!
    @IBOutlet weak var lblPubkey: UILabel!
    @IBOutlet weak var lblSettings: UILabel!
    @IBOutlet weak var lblTor: UILabel!
    @IBOutlet weak var btnLogs: UIButton!
    @IBOutlet weak var btnPubkey: UIButton!
    @IBOutlet weak var btnSettings: UIButton!
    @IBOutlet weak var btnTor: UIButton!
    @IBOutlet weak var iconLogs: UIImageView!
    @IBOutlet weak var iconPubkey: UIImageView!
    @IBOutlet weak var iconSettings: UIImageView!
    @IBOutlet weak var iconTor: UIImageView!
    @IBOutlet weak var btnScreenRecord: UIButton!
    @IBOutlet weak var btnScreenshot: UIButton!
    @IBOutlet weak var btnGallery: UIButton!
    @IBOutlet weak var modalBar: UIView!
    @IBOutlet weak var lblModalTitle: UILabel!
    @IBOutlet weak var torCheckbox: UIView!
    @IBOutlet weak var btnCopy: UIButton!

    var request: ZendeskRequest!
    var isFeedback: Bool = false

    var imgUnchecked: UIImage {
        return UIImage(named: "ic_checkbox_off")!
    }
    var imgChecked: UIImage {
        return UIImage(named: "ic_checkbox_on")!
    }
    var torAllow: Bool = false
    var torEnabled: Bool {
        return AppSettings.shared.gdkSettings?.tor ?? false
    }
    let limit = 1000

    var isValid: Bool {
        if torEnabled {
            if torAllow == false {
                return false
            }
        }
        return messageTextView.text.count > 3 && (emailField.text ?? "").isValidEmailAddr()
    }
    override func viewDidLoad() {
        super.viewDidLoad()

        setContent()
        setStyle()
        torCheckbox.isHidden = !torEnabled
        emailField.delegate = self
        messageTextView.delegate = self
        updateState()
    }

    func updateState() {
        lblCounter.text = "\(messageTextView.text.count)/\(limit)"
        lblPlaceMessage.isHidden = messageTextView.text.count > 0
        btnSubmit.setStyle(isValid ? .primary : .primaryDisabled)
        iconLogs.image = request.shareLogs ? imgChecked : imgUnchecked
        iconSettings.image = request.shareSettings ? imgChecked : imgUnchecked
        iconTor.image = torAllow ? imgChecked : imgUnchecked
    }

    func setContent() {
        title = "id_contact_us".localized
        lblModalTitle.text = "id_contact_us".localized
        lblHint.text = "id_please_be_as_detailed_as".localized
        btnSubmit.setTitle("id_submit".localized, for: .normal)
        emailField.attributedPlaceholder = NSAttributedString(string: "id_email_address".localized, attributes: [NSAttributedString.Key.foregroundColor: UIColor.white.withAlphaComponent(0.4)])
        lblPlaceMessage.text = "id_issue_description".localized
        lblLogs.text = "id_share_logs".localized
        lblTor.text = "id_i_understand_that_asking_for".localized
        lblPubkey.text = "id_share_pubkeydescriptors".localized
        lblSettings.text = "id_share_app_settings".localized
        btnScreenRecord.setTitle("Take a screen recording".localized, for: .normal)
        btnScreenshot.setTitle("id_take_a_screenshot".localized, for: .normal)
        btnGallery.setTitle("id_upload_from_gallery".localized, for: .normal)
        btnCopy.setTitle("id_copy_to_clipboard".localized, for: .normal)
        [btnScreenRecord, btnScreenshot, btnGallery, btnPubkey, lblPubkey, iconPubkey].forEach {
            $0?.isHidden = true
        }
        btnCopy.isHidden = !Bundle.main.dev
        if isFeedback {
            lblPlaceMessage.text = "id_feedback".localized
            lblHint.text = "id_give_us_your_feedback".localized
            btnCopy.isHidden = true
            lblLogs.isHidden = true
            btnLogs.isHidden = true
        }
    }

    func setStyle() {
        lblModalTitle.setStyle(.txtBigger)
        lblHint.setStyle(.txtBigger)
        lblCounter.setStyle(.txtCard)
        btnSubmit.setStyle(.primaryDisabled)
        [emailBox, messageBox].forEach {
            $0?.backgroundColor = .clear
            $0?.cornerRadius = 5.0
            $0?.borderWidth = 1.0
            $0?.borderColor = .white.withAlphaComponent(0.1)
        }
        [lblPlaceMessage].forEach {
            $0?.setStyle(.txt)
            $0?.textColor = UIColor.gW40()
        }
        [btnScreenRecord, btnScreenshot, btnGallery, btnCopy].forEach {
            $0?.setStyle(.outlinedWhite)
        }
        emailField.addDoneButtonToKeyboard(myAction: #selector(self.emailField.resignFirstResponder))
        messageTextView.addDoneButtonToKeyboard(myAction: #selector(self.messageTextView.resignFirstResponder))
    }

    override func viewDidAppear(_ animated: Bool) {

        updateState()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        modalBar.isHidden = !self.isBeingPresented
    }

    override func keyboardWillShow(notification: Notification) {
        super.keyboardWillShow(notification: notification)
    }

    override func keyboardWillHide(notification: Notification) {
        super.keyboardWillHide(notification: notification)
    }

    @IBAction func btnCopy(_ sender: Any) {
        startLoader(message: "id_copying".localized)
        DispatchQueue.main.async {
            UIPasteboard.general.string = ZendeskService.shared.copyLogs()
            self.stopLoader()
            DropAlert().success(message: "id_copied_to_clipboard".localized, delay: 1.0)
        }
    }

    @IBAction func btnSubmit(_ sender: Any) {
        guard let email = emailField.text else {
            DropAlert().error(message: "id_enter_your_email_address".localized)
            return
        }
        guard let message = messageTextView.text else {
            DropAlert().error(message: "Insert description".localized)
            return
        }

        request.email = email
        request.message = message
        if torEnabled {
            showOpenSupportUrl(request)
            return
        }
        Task {
            startLoader(message: "id_submitting_support_request".localized)
            do {
                _ = try await ZendeskService.shared.submitNewTicket(req: request)
                stopLoader()
                let viewModel = AlertViewModel(
                    title: "id_support_request_created".localized,
                    hint: (
                        isFeedback ? "id_thank_you_for_your_feedback" : "id_you_will_receive_an_email_from"
                    ).localized
                )
                let storyboard = UIStoryboard(name: "Alert", bundle: nil)
                if let vc = storyboard.instantiateViewController(withIdentifier: "AlertViewController") as? AlertViewController {
                    vc.viewModel = viewModel
                    vc.delegate = self
                    vc.modalPresentationStyle = .overFullScreen
                    self.present(vc, animated: false, completion: nil)
                }
            } catch {
                stopLoader()
                DropAlert().error(message: error.localizedDescription)
            }
        }
    }

    func close() {
        if let navigationController {
            navigationController.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }

    @IBAction func textFieldDidChange(_ sender: Any) {
        updateState()
    }
    @IBAction func btnLogs(_ sender: Any) {
        request.shareLogs.toggle()
        updateState()
    }
    @IBAction func btnTor(_ sender: Any) {
        torAllow.toggle()
        updateState()
    }
    @IBAction func btnSettings(_ sender: Any) {
        request.shareSettings.toggle()
        updateState()
    }
    @IBAction func btnModalClose(_ sender: Any) {
        close()
    }
}

extension ContactUsViewController: UITextFieldDelegate {
    func didbeginEditing(_ textField: UITextField) {
        self.updateState()
    }
    func dideditEnding(_ textField: UITextField) {
        self.updateState()
    }
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true}
}
extension ContactUsViewController: UITextViewDelegate {

    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let newText = (textView.text as NSString).replacingCharacters(in: range, with: text)
        let numberOfChars = newText.count
        return numberOfChars <= limit
    }

    func textViewDidChange(_ textView: UITextView) {
        lblCounter.text = "\(messageTextView.text.count)/\(limit)"
        self.updateState()
    }
}
extension ContactUsViewController: AlertViewControllerDelegate {
    func onAlertOk() {
        close()
    }
}
