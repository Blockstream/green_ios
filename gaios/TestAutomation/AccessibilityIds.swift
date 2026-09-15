import Foundation

struct AccessibilityIds {
    struct KeyboardView {
        static let done = "done_btn"
    }
    struct CommonElements {
        static let btnHeaderTapOpenDrawer = "btn_header_tab_open_drawer"
        static let ctaViewBuy = "cta_view_buy"
        static let ctaViewSend = "cta_view_send"
        static let ctaViewReceive = "cta_view_receive"
        static let ctaViewSwap = "cta_view_receive"
        static func cellAssetSelect(_ idx: Int) -> String {
            return "cell_asset_select_index_\(idx)"
        }
        static func cellCountrySelect(_ idx: Int) -> String {
            return "cell_country_select_index_\(idx)"
        }
        static func cellWalletSelect(_ idx: Int) -> String {
            return "cell_wallet_select_index_\(idx)"
        }
        static let ctaSwipeEditAction = "cta_swipe_edit_action"
        static let ctaSwipeDeleteAction = "cta_swipe_delete_action"
    }
    struct GetStartedOnBoardScreen {
        static let view = "view_get_started_on_board"
        static let btnOptionsMenu = "btn_get_started_on_board_options_menu"
        static let btnGetStarted = "btn_get_started_on_board_get_started"
    }
    struct DialogAnalyticsScreen {
        static let view = "view_dialog_analytics"
        static let btnAllowDataCollection = "btn_dialog_analytics_allow_data_collection"
        static let btnDenyDataCollection = "btn_dialog_analytics_deny_data_collection"
    }
    struct AppSettingsScreen {
        static let view = "view_app_settings"
        static let btnAbout = "btn_app_settings_about"
        static let switchEnableTestnet = "switch_app_settings_enable_testnet"
        static let switchEnableExperimental = "switch_app_settings_enable_experimental"
        static let btnPasteBTC = "btn_paste_btc"
        static let btnPasteLiquid = "btn_paste_liquid"
        static let btnPasteTestnet = "btn_paste_testnet"
        static let btnPasteLiquidTestnet = "btn_paste_liquid_testnet"
    }
    struct SetupNewScreen {
        static let view = "view_setup_new"
        static let btnSetUpMobileWallet = "btn_setup_new_setup_mobile_wallet"
    }
    struct SetPinScreen {
        static let view = "view_set_pin"
        static func btnPinNumber(_ number: Int) -> String {
            return "btn_set_pin_\(number)"
        }
        static let btnCancel = "btn_set_pin_cancel"
        static let btnUndo = "btn_set_pin_undo"
        static let btnConfirm = "btn_set_pin_confirm"
    }
    struct HomeScreen {
        static let view = "view_home"
        static let btnAppSettings = "btn_home_app_settings"
        // static let btnRenameWallet = "btn_home_rename_wallet"
        // static let btnDeleteWallet = "btn_home_delete_wallet"
        static let btnSetUpNewWallet = "btn_home_setup_new_wallet"
    }
    struct PairingSuccessScreen {
        static let btnAppSettings = "btn_pairing_success_app_settings"
    }
    struct DrawerScreen {
        static let view = "view_drawer"
        static let btnBack = "btn_drawer_back"
        static let btnSetUpNewWallet = "btn_drawer_setup_new_wallet"
    }
    struct WOSetupScreen {
        static let view = "view_wo_setup"
        static let textfieldUsername = "textfield_wo_setup_username"
        static let textfieldPassword = "textfield_wo_setup_password"
        static let btnNext = "btn_wo_setup_next"
    }
    struct BuyBTCScreen {
        static let view = "view_buy_btc"
        static let btnBuyBTCOpenCountry = "btn_buy_btc_open_country"
    }
    struct SelectCountryScreen {
        static let view = "view_select_country"
        static let viewSelectCountryHandle = "view_select_country_handle"
    }
    struct ReceiveScreen {
        static let view = "view_receive"
        static let btnQRCode = "btn_receive_qr_code"
        static let textFieldAmount = "textfield_receive_amount"
        static let lblLearnWhy = "lbl_receive_learn_why"
        static let swapsUnavailable = "view_receive_swaps_unavailable"
    }
    struct SwapsUnavailableScreen {
        static let view = "view_swaps_unavailable"
        static let btnRescan = "btn_swaps_unavailable_rescan"
    }
    struct SendAddressScreen {
        static let inlineError = "lbl_send_address_inline_error"
    }
    struct ManageAssetScreen {
        static let view = "view_manage_asset"
        static let viewAssetIcon = "view_manage_asset_asset_icon"
    }
    struct LNInvoiceScreen {
        static let view = "view_ln_invoice"
        static let viewQRCode = "view_ln_invoice_qr_code"
        static let btnFundFeeInfo = "btn_ln_invoice_fund_fee_info"
    }
    struct SendConfirmScreen {
        static let btnInfoFee = "btn_send_confirm_info_fee"
    }
    struct LTCreateScreen {
        static let viewAnimation = "view_lt_create_animation"
    }
    struct LTDetailsScreen {
        static let iconCopy = "icon_lt_details_copy"
    }
}
