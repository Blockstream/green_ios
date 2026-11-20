# Changelog
All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [5.8.0] - 2026-11-26

### Added

- Check Lightning availability before creating a Lightning node
- Notice on Home that iOS 18 is required from January 24, 2027

### Changed

- Update Blockstream logo and app icons
- Send support requests through the Zendesk Requests API, with feedback in Contact Support
- Update AMP accounts in real time through waterfalls subscriptions instead of polling
- Send and receive amounts follow the selected denomination
- Update the Home navigation and the settings screen flow
- Open About social links in their installed apps
- Refine onboarding and wallet copy, and skip the PIN info screen during setup
- Update GDK to version 0.78.2
- Update LWK to version 0.20.0
- Update Greenlight SDK to version 0.5.1

### Fixed

- Recover watch-only sessions and harden hardware wallet reconnects over Bluetooth (Jade and Ledger)
- Prevent a stale Jade Bluetooth connection from disconnecting a new session
- Replace duplicate keychain items in place so the stored secret is not lost
- Refresh the affected account when an LWK scan or a reorg updates it
- Drop stored Lightning credentials when the node ID does not match the wallet
- Fix navigation when the last wallet is deleted
- Fix the auto-logout dialog's background blur animation
- Fix the Buy screen background colour
- Improve stability of login, network and Lightning session handling

## [5.7.1] - 2026-11-06

### Changed
- Bump GDK to 0.78.1

## [5.7.0] - 2026-09-25

### Added
- Manual coin selection for Bitcoin and Liquid transactions
- Bitcoin price chart to the wallet list
- Transaction actions to the Home screen
- Status page link when login takes longer than expected
- Learn More guidance to the BIP39 passphrase login screen

### Changed
- Restore 2FA Protected and 2of3 account creation
- Revamp account creation and multisig settings
- Move Legacy SegWit accounts under Advanced options
- Improve account creation from Jade hardware watch-only sessions
- Display Liquid asset information and correctly formatted amounts when signing with Jade
- Update promotional banners on the Home screen
- Redesign transaction actions and network fee selection
- Improve login and wallet creation progress messages
- Improve Testnet asset and fiat currency presentation
- Add support for the iOS scene lifecycle
- Improve wallet and account creation analytics
- Bump GDK to 0.78.0
- Bump SwiftCBOR to 0.6.0
- Bump LWK to 0.19.1

### Fixed
- Fix wallet and account analytics events
- Fix a crash after requesting a 2FA reset
- Prevent duplicate or incorrectly archived multisig accounts during account creation
- Fix decimal amount input validation across send, receive, swap, and buy flows
- Fix a crash when opening the custom fee dialog
- Disable Send All for fixed-amount BIP21 payments
- Fix wallet session restoration and reconnection issues
- Fix incorrect backup warnings and Security tab badges
- Restore account settings for Bitcoin and Liquid accounts
- Fix missing account creation controls and settings navigation issues
- Improve redaction of sensitive data in support logs

## [5.6.1] - 2026-08-26

### Changed
- Bump LWK to 0.19.0
- Bump GDK to 0.77.9

## [5.6.0] - 2026-08-12

### Added
- AMP2 accounts on testnet using the LWK backend
- Lightning push notifications in development mode
- Transaction blinding for air-gapped Liquid signing

### Changed
- Disable new swaps while allowing in-progress swaps to complete
- Revamp the receive flow
- Rebuild session state around per-network backends
- Improve account list presentation
- Improve Buy Bitcoin error handling
- Improve Jade air-gapped QR signing and onboarding
- Require anti-exfil signing and support external blinding on compatible Jade firmware
- Bump GDK to 0.77.7
- Bump LWK to 0.18.3

### Fixed
- Fix the frozen camera preview in the QR scanner
- Fix PSBT QR code layout on small screens
- Prevent unlock-method changes for BIP39 passphrase wallets
- Fix swap settings refresh and the Learn More link
- Improve redaction of sensitive data in logs
- Reject mismatched invoice amounts from malicious LNURL-pay servers

## [5.5.1] - 2026-06-17

### Changed
- Bump GDK to version 0.77.6
- Bump LWK to version 0.18.0

## [5.5.0] - 2026-06-08

### Added
- Send: support LNURL, BOLT12, and BIP-353 payment instructions

### Changed
- Send: improve support for paying Lightning invoices
- Receive: update Lightning invoice screen
- Receive: display funding fees for Lightning invoices
- Settings: update "Enable Lightning" UX
- Improve scanning QR codes
- Bump LWK to version 0.17.2
- Bump minimum required Jade firmware version to v1.0.40

### Fixed
- Minor UI issues

## [5.4.1] - 2026-05-18

### Changed
- Bump LWK to version 0.17.0

### Fixed
- Fix passphrase validation for bip39 wallets

## [5.4.0] - 2026-05-07

### Added
- Aggregate fiat total balance across all wallet assets
- Update Send flow for lightning

### Fixed
- Swap improvements
- QR Code improvements
- Bug fixes

### Changed
- Migrate lightning from Breez to Greenlight
- Upload logs as attachments to Zendesk
- Update GDK to Release 0.77.3

## [5.3.0] - 2026-04-07 

### Added
- Add Jade Core device support
- Add Liquid asset pricing

### Changed
- Bump GDK to version 0.77.2
- Bump LWK to version 0.16.0
- Added swap ids to transaction details for lockup transactions
- Improve instructions for Jade Qr mode setup
- Improve error handling when no account is available to pay an invoice

#### Fixed
- Fix personal electrum server settings for testnet
- Trim non significant digits for min and max amount limits in swaps
- Fix ui glitch in transactions list
- Fix amount masking in transaction details when hide amounts option enabled

## [5.2.1] - 2026-03-17

### Added
- Added swap Id to transaction details 
- Rescan swaps in settings

### Changed
- Bug fixes

## [5.2.0] - 2026-03-05

### Added
- Added cross chain swaps
- Added subaccounts creation in settings
- Extend support for HW

## [5.1.6] - 2025-12-22

### Changed
- Bug fixes on Jade connection

## [5.1.5] - 2025-12-16

### Changed
- Bug fixes

## [5.1.4] - 2025-12-10

### Added
- Cross chain transfers between liquid and lightning
- Bug fixes

## [5.1.3] - 2025-11-28

#### Changed
- Check custom oracle URLs in QR mode
- Increase  minimum firmware version to 1.0.38

## [5.1.2] - 2025-11-12
 
### Changed
- Improved backup flow instructions
- Update security icons and copy
- Disable receive onchain for lightning node
- Improve error messages for lightning in receive
- Allow copy of lightning node diagnostic data in node info view

### Fixed
- Fix layout for send textfield when multiline input is pasted
- Fix firmware update dialog layout
- Fix sweep for lightning node onchain funds
- Transaction status label in tx details for unconfirmed transactions
- Removed invalid unicode characters from korean translations

## [5.1.1] - 2025-10-15

### Changed
- Update translations

## [5.1.0] - 2025-10-14

### Added
- Export and import PSBT from files in watch-only wallets

### Changed
- Uniform behaviour for preventing screenshots of sensitive info
- App settings screen redesign
- Streamlined watch-only wallets import flow with automatic detection
- Quicker access to watch-only wallets with faceID when selected from the wallets list
- Improved actions to rename and remove wallets in the list with swipe left gesture
- Consolidate app settings and about screen under a single menu

### Fixed
- Fixed sign message with Jade for address proof of ownership
- Fixes for ephemeral wallets login with bip39 passphrases
- Fix crash on pull down gesture to refresh in Home View

## [5.0.9] - 2025-09-08

### Changed
- Improved rename/remove wallet actions in home screen 
- Improved setup Watch-Only
- Enable lightning rescan swaps
- Bump GDK to 0.76.0
- Deprecate spv options: users who want to self validate should connect to their own electrum server in app settings

### Fixed
- Authentication errors on lightning mnemonic screen

## [5.0.8] - 2025-08-07

### Fixed
- Liquid Bip21 uri validation

## [5.0.7] - 2025-07-31

### Added
- New home screen asset view navigation
- Subaccount discovery on pull down gesture

### Changed
- Wallets list: simplified UI
- Security tab: improved watch-only

### Fixed
- Fix supported Ledger companion app
- Fix 2FA reactivation on liquid pre-csv utxos
- Fix validation on bip21 liquid uri

## [5.0.6] - 2025-07-02

### Fixed
- Fix recovery phrase check in login view
- Fix restore after all PIN attempts failed
- Fix faceID login for some old wallets

## [5.0.4] - 2025-06-18

### Added
- Reuse a buy provider that led to a successful purchase

### Changed
- Fixes on Watch Only jade wallet

## [5.0.3] - 2025-06-17

### Changed
- Fixes on Watch Only wallet with FaceId
- Fix wallets list

## [5.0.2] - 2025-06-07

### Changed
- Bug fixes

## [5.0.1] - 2025-05-28

### Changed
- Bug fixes

## [5.0.0] - 2025-05-27

### Added
- UI Refresh
- New tab based navigation
- Bitcoin price chart in Home
- Nags to backup recovery phrase
- Notifications for buy related events

### Changed
- Streamlined onboarding postponing recovery phrase backup
- Improved buy bitcoin experience with in app selection of best quote and exchange
- Allow access in watchonly mode for Jade users with singlesig accounts
- Unlock Jade from within the wallet to perform operations with the device
- Update gdk to version 0.75.2
- Update breez to version 0.8.0

## [4.1.8] - 2025-04-01

### Changed
- Renamed L-BTC to LBTC
- Improved notifications translations
- Persist wallet list across app reinstallation
- Reduce login time
- Improved background lightning payments
- Bump GDK to 0.75.1

## [4.1.7] - 2025-02-21

### Added
- Language preference in App Settings

### Changed
- Update translations 
- Bug fixing

## [4.1.6] - 2025-02-11

### Changed
- Update GDK to 0.74.3
- Improve support report
- Bug fixing

## [4.1.5] - 2025-02-03

### Changed
- Liquid network: enabled discount fees

## [4.1.4] - 2025-01-28

### Added
- Create support requests from the app

## [4.1.3] - 2025-01-09

### Changed
- Update GDK to 0.74.2
- Update Jade imagery
- Buy btc: UI improvement

## [4.1.1] - 2024-12-20

### Changed
- Update gdk to 0.74.0
- Added support for multilayout and video promos
- Update breez to 0.6.6

## [4.1.0] - 2024-11-20

### Added
- Buy btc through meld.io

### Changed
- Update gdk to 0.73.4
- Update breez to 0.6.3-rc2
- Countly promo data

## [4.0.38] - 2024-11-12

### Changed
- Improve promo banners

## [4.0.37] - 2024-11-06

### Added
- Jade upsells

### Changed
- Update gdk to 0.73.3
- QR code scan: improve visual feedback
- Various bug fixes

## [4.0.36] - 2024-10-23

### Added
- Allow redeposit of expired utxos in liquid multisig accounts
- QR mode for singlesig watch-only

### Changed
- Recovery phrase: improve QR view
- Minor bug fixes
- Update to breez 0.6.2 and enable trampoline payments by default
- Update gdk to 0.73.2

## [4.0.35] - 2024-09-24

### Added
- HW Address verification on expired 2FA ractivation

### Added
- Add OTA support for Jade v2

### Changed
- Improve QR code scanner
- 2fa dialog: improved usability with native keyboard
- Receive screen UI updates
- Update gdk to 0.73.0

## [4.0.32] - 2024-08-22

### Changed
- Improve LNURL auth and withdraw
- Update breez to 0.5.2
- Update gdk to 0.72.2

## [4.0.31] - 2024-07-25

### Added
- Rescan lightning swaps
- Set electrum TLS for custom electrum server

### Changed
- Updates in wallet preferences dialog
- Update breez to 0.5.1-rc6
- Improve lightning account deletion

## [4.0.30] - 2024-06-13

### Added
- Allow redeposit of expired utxos in bitcoin multisig accounts

### Changed
- Improvements to liquid assets caching
- Update breez to 0.4.2-rc1
- Improved send UI
- Update gdk to 0.71.3
- Improvements in transaction details

## [4.0.27] - 2024-05-03

### Added
- Support push notification to receive lightning payments
- Empty lightning account
- Export lightning logs

### Changed
- Update breez to 0.4.0-rc5
- Update gdk to 0.71.0
- Refactor transaction details screen
- Update translations

### Fixed
-  Show fee calculation in send

## [4.0.26] - 2024-03-19

### Changed
- Update breez to 0.3.6

## [4.0.25] - 2024-03-12

### Added
- Import and export of liquid accounts with ct-descriptors
- Allow changing btc unit in watch-only wallets

### Fixed
- Fix About and Close Channel buttons
- 2FA reset flow: UI improvement

### Changed
- UI improvement in onboarding
- HW: moved remember device from onboarding to settings
- Make Lightning Shortcut opt-out
- Improve UI on Jade exporting liquid master blinding key
- Update gdk to 0.70.3

## [4.0.24] - 2024-02-07

### Added
- Support new Jade authentication protocol

### Changed
- Improve account and asset selector
- Improve lightning sweep and refund
- Adjust 2FA SMS activation
- Update Breez SDK to 0.2.15 
- Disable 2FA limits in fiat
- Update GDK to 0.70.0

### Fixed
- Send screen: improved address typing and send all UX 

## [4.0.23] - 2024-01-11

### Changed
- Watch-only wallets: fix denomination warn
- Improve QRCode density area

### Fixed
- Minor bugs fixes in lightning

## [4.0.22] - 2023-12-22

### Changed
- Navigation of all external web urls in app web view
- Update Breez SDK to 0.2.10
- Improve Bluetooth scanner

### Fixed
- Show derived lightning mnemonic from Jade

## [4.0.21] - 2023-12-08

### Added
- Subaccount discovery on logged wallet

### Fixed
- Improve tor connectivity
- Improve reconnection from background state
- Improve QR code scanner on triple camera iPhone

## [4.0.20] - 2023-11-29

### Added
- Enable 2FA call method as an SMS backup

### Fixed
- Remove lightning account with shortcut

## [4.0.19] - 2023-11-22

### Added
- Scan BCUR animated qr code
- Add watch-only import from Jade
- Add delegated Lightning account for Jade (bip85)

### Changed
- Update Breez SDK to 0.2.7
- Update GDK to 0.69.0

## [4.0.18] - 2023-11-07

### Added
- Lightning support LNURL withdraw
- Lightning Shortcuts

### Changed
- Update GDK to release 0.68.4

### Fixed
- Improve QR Scanner
- Improve Tor and auto-logout after timeout time in background 

## [4.0.16] - 2023-10-17

### Fixed
- Fix racy crash when using camera
- Improve parsing of LNURL
- Fix connection to custom electrum server through Tor

### Changed
- Improve error messages

## [4.0.15] - 2023-10-12

### Changed
- Bump BreezSdk to 0.2.5
- Update GDK to Release 0.68.1

## [4.0.14] - 2023-10-05

### Changed
- Improving ble pairing and failure messages
- Bump BreezSdk to 0.2.3

## [4.0.13] - 2023-09-22

### Added
- Enable signing address with HW
- URI schema and deep link support

### Changed
- Update gdk to 0.67.1
- UI improvements on amount selection
- Warning for non-default PIN server 
- Increase QRCode scanner area
- Improve support for host unblinding on Jade
- Improve contact support

## [4.0.11] - 2023-08-11

### Changed
- Update gdk to 0.0.65
- Improve signing on Ledger
- Improve bluetooth scanning

### Added
- Address authentication for singlesig software wallets
- UI improvements to lightning accounts

## [4.0.10] - 2023-07-25

### Changed
- Improve QR code readability 
- Update performance metrics
- Update greenlight library

## [4.0.9] - 2023-06-29

### Changed
- New unified dialog to change denomination and exchange 
- Improve Lightning send

## [4.0.8] - 2023-06-12

### Changed
- Fix for un-initialized Jade wallets

## [4.0.7] - 2023-06-08

### Changed
- Bug fixes

## [4.0.6] - 2023-06-06

### Changed
- Bug fixes

## [4.0.5] - 2023-06-05

### Added
- Lightning support

### Changed
- Update gdk to 0.0.63
- UI improvements for lightning account

## [4.0.4] - 2023-05-04

### Changed
- Improves performance on login
- UI improvements on content loading
- Update gdk to 0.0.62

## [4.0.3] - 2023-04-28

### Added
- Add import of watch-only wallets through xpubs and descriptors from QR codes or files
- Allow import of Coldcard watch-only in generic json and electrum format

### Changed
- UI improvements for smaller screens

### Fixed
- Setup Pgp on multiple multisig networks
- Fix sweep transaction in Watch-Only mode
- Fix send button UI in watch-only mode

## [4.0.2] - 2023-04-20

### Fixed
- Enable emergency restore on invalid pin wallet
- Bug fixes

## [4.0.1] - 2023-04-18

### Changed
- Use swift package dependecies instead cocoapods
- Split workspace in multiple subprojects
- Update to gdk 0.0.61
- Bug fixes

## [4.0.0] - 2023-04-12

### Changed
- UI improvements
- Bug fixes

## [4.0.0-beta5] - 2023-04-05

### Added
- Add animations and improve user interface

### Changed
- Bug fixes

## [4.0.0-beta4] - 2023-03-27

### Changed
- Bug fixes
- Update to gdk 0.0.58 post2

## [4.0.0-beta3] - 2023-03-24

### Changed
- Bug fixes
- New hardware wallet experience with Jade and Ledger

## [4.0.0-beta2] - 2023-03-10

### Changed
- Bug fixes
- Update translations

## [4.0.0-beta1] - 2023-03-01

### Changed
- Network Unification
- Update GDK to 0.0.58
- Update translations

### Fixed
- Change data directory for app data storage

## [3.9.2] - 2023-02-07

### Added
- Customer satisfaction survey

## [3.9.0] - 2022-10-25

### Added
- Emergency recovery phrase restore

### Changed
- Update GDK to 0.0.57

## [3.8.9] - 2022-10-11

### Added
- New "About" section
- Give us your feedback utility

### Changed
- Announcements and alerts, improved navigation
- Improved performance of asset registry usage
- Updates GDK to version 0.0.56
- Improve testing with debug & adhoc release

### Fixed
- Improve tor bootstrapping support

## [3.8.8] - 2022-09-23

### Fixed
- Fix Watch-only connection and login
- Fix reloading transactions and subaccounts
- Fix transaction blockheight 

## [3.8.7] - 2022-09-06

### Added
- Enable OTP feature on Jade starting from version 0.1.37
- Enable Emergency Restore on Jade
- Prompt users for app review

### Changed
- Improved BIP39 wallets support
- Updated accounts naming

### Fixed
- Improved transactions reloading
- Improved error messages for watch-only setup
- Fixes for reconnection

## [3.8.6] - 2022-08-03

### Added
- Display firmware hash during Jade firmware update
- Login with BIP39 Passphrase

### Changed
- Display the receive address in transaction details
- Display the net amount without fees in transaction details

### Fixed
- Handle connection failure during wallet discovery

## [3.8.5] - 2022-07-15

### Added
- Support for login with multiple hardware wallets concurrently
- Support to set up watch-only credentials on Liquid multisig shield wallets
- Watch-only wallets: support to delete credentials
- Improved transaction review dialog for hardware wallets
- Faster Jade firmware upgrades
 
### Changed
- Improved login performance with hardware wallets
- Update GDK to 0.0.55
- Onboarding: automatic wallet naming

### Fixed
- Create 2of3 subaccount with Ledger
- Hardware wallets logout view hierarchy
- Improved error messages

## [3.8.4] - 2022-06-17

### Added
- Add Support ID on settings About for multisig wallet

### Changed
- Drop addresses in transaction list
- Update GDK to 0.0.54.post1
- Update translations

### Fixed

## [3.8.3] - 2022-06-10

### Added
- Help Green improve! If you agree, Green will collect limited usage data to optimize your experience
- SPV for multisig shield wallets

### Changed
- Uses a global Tor sessions

### Fixed
- Updates optional fields for Blockstream Jade over the signing process
- Minor bug fixes 

## [3.8.2] - 2022-05-18

### Added
- Singlesig Bitcoin wallets support for Ledger Nano X hardware devices
- Ad-hoc app distribution for internal testing

### Changed
- Improved CI for internal testing
- Improved receive screen layout
- Updated GDK to version 0.0.54
- Updated logic for liquid assets icons and metadata

### Fixed
- Removed tor unavailability warning
- Added watch-only setting for multisig shield wallets used with hardware devices
 
## [3.8.1] - 2022-04-27

### Added
- Archive accounts you no longer use
- Improve CI process for testing release

### Changed 
- Updates GDK to version 0.0.52
- Improves performance of navigation between accounts

### Fixed
- Fixes autologout for watch-only wallets
- Fixes bug when pasting 2FA codes while sending

## [3.8.0] - 2022-04-15

### Added
- Singlesig wallet support for Blockstream Jade hardware devices
- Tor connection support also for singlesig wallets
- 2of3 account creation on bitcoin multisig shield wallets

### Changed
- Select mnemonic length while restoring wallet
- Recovery phrase in settings can also be shown as QR code, for fast import on other devices
- Access app settings screen from hardware wallet connection screen
- Slide to send a transaction
- Update GDK to version 0.51
- Improved asset details screen

### Fixed
- Session autologout on background after timeout

## [3.7.9] - 2022-02-15

### Added
- Streamlined wallet navigation: switch between your wallets without needing to log out every time
- Romanian localization

### Changed
- Improved swifter Send flow, easier to use, easier to read
- Enabled Liquid testnet for Jade when in test mode
- Restoring an already available wallet is detected, preventing duplicates

## [3.7.8] - 2022-01-20

### Changed
- Update GDK to version 0.0.49
- Improve automatic wallet restore

## [3.7.7] - 2021-12-17

### Added
- Automatic wallet restore, Green will find any wallet associated with your recovery phrase
- Balances on account cards when switching between accounts
- Support for wallet creation with both 12 or 24 words recovery phrases
- Support for Ledger Nano X firmware 2.0.0

### Changed
- Improved transaction details layout
- Updated GDK to 0.0.48

### Fixed
- Assist Jade users with Bluetooth re-pairing after firmware 0.1.31+ upgrade

## [3.7.6] - 2021-11-10
### Added
- Support for send to bech32m P2TR address types, available 144 blocks after Taproot activation
- Support to connect to your personal electrum server, available in app settings for singlesig wallets 
- Support to validate transaction inclusion in a block (SPV), available in app settings for singlesig wallets 

### Changed
- Revamps receive view with new UI and button to verify addresses on hardware wallets
- Supports GDK 0.0.47

### Fixed
- Loading of trasactions in the home view
- URL with unblinding data for Liquid transactions
- Improves BLE scanning and error messages

## [3.7.5] - 2021-10-27

### Added
- Supports creating and restoring Singlesig wallets on Liquid
- Reset two factor authentication
- SPV header validation for transactions validation

### Changed
- Improves wallet restore flow
- Testnet networks must be enabled from App Settings to appear as create/restore options
- Testnet UI clarifies that funds have no value on these wallets
- Prompts to perform Jade OTA firmware upgrades via USB cable
- Shows a warning when operating on a testnet network
- Updates GDK to 0.0.46.post1

### Fixed
- Uses default minimum fees when estimates are not available
- UI on restore for iOS15
- Updates fastlane flags on debug mode

## [3.7.3] - 2021-09-30

### Changed
- Updates GDK to 0.0.45.post1

### Fixed
- Explicitly ignore expired certificate in Jade pinserver request

## [3.7.2] - 2021-09-28

### Added
- Support host unblinding for Blockstream Jade version 0.1.27 and higher

### Changed
- New wallet view with revamped UI
- Improves network reconnection behavior
- Updates and supports GDK version 0.0.45
- Updates translations

### Fixed
- Validation of addresses for 2of3 accounts using Blockstream Jade
- Disconnection at auto-logout timeout
- Amounts displayed when sweeping paper wallets

## [3.7.0] - 2021-09-08

### Added
- Support for creating and restoring Singlesig wallets on Bitcoin
- Support for Fastlane to streamline future beta releases

### Changed
- Improves hardware wallet integration
- Updates localizations
- Updates GDK to version 0.0.44

### Fixed
- Fixes UI settings for smaller screens

## [3.6.6] - 2021-08-17

### Added
- Anti-exfil signing protocol support for Blockstream Jade
- Automated tests for onboarding and transactions

### Changed
- Improves Wallet Settings UI
- Preloads icons of Liquid assets
- Improves support for Blockstream Jade hardware

### Fixed
- Title trimming on low resolution devices

## [3.6.3] - 2021-07-13

### Added
- Generates 12 words recovery phrases by default
- Support for creating and restoring Singlesig wallets on Bitcoin Testnet
- Adds account type label in Account Card
- Enhanced support for Blockstream Jade

### Changed
- Removes limit in maximum number of AMP accounts that can be added
- Updates GDK to 0.0.43

## [3.6.1] - 2021-06-18

### Fixed
- Crash on iOS 12
- Checkbox for system message approval
- Bug showing hardware wallets alert when using a software wallet

## [3.6.0] - 2021-06-07

### Added
- Improved UI for 2FA reset using new alert cards
- Users can now undo a 2FA dispute

### Changed
- Improved Blockstream Jade onboarding
- Improved Liquid asset registry loading, supporting refresh in case of failures
- Auto-advance after typing last digit of 2FA codes
- UI improvements for smaller screens
- Updated GDK

### Fixed
- URLs to view transactions on the explorer
