import Foundation
import core

import greenaddress
import UIKit

enum Redeposit2faType {
    case single
    case multi
}

class SendAmountViewModelLegacy {

    var createTx: CreateTx
    var subaccount: Account? { createTx.subaccount }
    var assetId: String { createTx.assetId ?? subaccount?.gdkNetwork.getFeeAsset() ?? "btc" }
    var wm: WalletManager? { WalletManager.current }
    var network: NetworkId? { subaccount?.networkId }
    var networkBackend: NetworkBackend? {
        if let subaccount {
            return try? wm?.networkBackend(subaccount.networkId)
        }
        return nil
    }
    var accountBackend: AccountBackend? {
        if let subaccount {
            return wm?.accountBackendOrNil(subaccount)
        }
        return nil
    }
    var selectedUtxos: [UnspentOutput]? { createTx.selectedUtxos }
    var denominationType: DenominationType = .BTC
    var transaction: Transaction?
    var transactionPriority: TransactionPriority = .Medium
    var isFiat = false

    var feeEstimator: FeeEstimator?
    var validateTask: Task<Transaction?, Error>?

    var redeposit2faType: Redeposit2faType? {
        if createTx.txType != .redepositExpiredUtxos {
            return nil
        }
        if let addressees = transaction?.addressees {
            return addressees.count > 1 ? .multi : .single
        }
        return nil
    }

    var error: String? {
        if createTx.txType == .transaction {
            if !sendAll && (createTx.satoshi ?? 0 == 0) {
                return nil
            }
        }
        if let error = transaction?.error, !error.isEmpty {
            return error
        }
        return nil
    }

    var sendAll: Bool {
        get { createTx.sendAll }
        set { createTx.sendAll = newValue }
    }

    var amountEditable: Bool {
        if createTx.isLightning {
            return createTx.anyAmounts ?? false
        } else if createTx.txType == .redepositExpiredUtxos {
            return true
        } else if createTx.bip21 {
            return false
        } else {
            return createTx.txType == .transaction
        }
    }

    var sendAllEnabled: Bool {
        if createTx.isLightning {
            return false
        } else if createTx.bip21 {
            return false
        } else {
            return createTx.txType == .transaction
        }
    }

    init(createTx: CreateTx, transaction: Transaction? = nil) {
        self.createTx = createTx
        self.transaction = transaction
        self.denominationType = wm?.settings?.denomination ?? .BTC
        let session = (accountBackend as? GdkAccountBackend)?.session
        if let session {
            self.feeEstimator = FeeEstimator(session: session)
        }
        if transaction?.previousTransaction != nil {
            transactionPriority = .Custom
        }
    }

    var walletBalance: Balance? {
        guard let wm, let subaccount else { return nil }
        if let satoshi = try? subaccount.assets(wm)[assetId] {
            return Balance.fromSatoshi(satoshi, assetId: assetId)
        }
        return nil
    }

    var amount: Balance? {
        guard let satoshi = createTx.satoshi else { return nil }
        return Balance.fromSatoshi(satoshi, assetId: assetId)
    }
    var subamount: Balance? {
        return Balance.fromSatoshi(createTx.satoshi ?? 0, assetId: assetId)
    }

    var amountSendAll: Balance? {
        let feeAsset = network?.gdkNetwork.getFeeAsset()
        let assetId = createTx.assetId ?? feeAsset ?? "btc"
        guard let amount = transaction?.amounts[assetId] else {
            return nil
        }
        var satoshi = abs(amount)
        // sum fee on amount for base asset
        if feeAsset == assetId && createTx.sendAll {
            satoshi -= Int64(transaction?.fee ?? 0)
        }
        return Balance.fromSatoshi(satoshi, assetId: assetId)
    }

    var denomination: String? {
        Balance.fromSatoshi(Int64(0), assetId: assetId)?.toValue(denominationType).1
    }

    var fiatCurrency: String? {
        Balance.fromSatoshi(Int64(0), assetId: assetId)?.toFiat().1
    }

    var maxDecimals: Int {
        if isFiat { return 2 }
        if AssetInfo.baseIds.contains(assetId) {
            return Int(denominationType.digits)
        }
        return Int(assetInfo?.precision ?? 8)
    }

    var assetImage: UIImage? {
        if createTx.isLightning {
            return UIImage(named: "ic_lightning_btc")
        }
        return wm?.image(for: assetId)
    }

    var assetInfo: AssetInfo? {
        var asset = wm?.info(for: assetId)
        if asset?.assetId == network?.gdkNetwork.getFeeAsset() {
            asset?.ticker = denomination
        }
       return asset
    }
    var hasPrice: Bool {
        let fiat = Balance.fromSatoshi(Int64(0), assetId: assetId)?.toFiat().0
        if (fiat ?? "").isEmpty {
            return false
        }
        return true
    }
    func loadFees() async {
        await feeEstimator?.refreshFeeEstimates()
    }
    var feeRate: UInt64? {
        if transactionPriority == .Custom {
            return createTx.feeRate
        } else {
            return feeEstimator?.feeRate(at: transactionPriority)
        }
    }
    var feeRateText: String? { feeRateWithUnit(feeRate ?? 0) }
    func feeRateWithUnit(_ value: UInt64) -> String {
        let feePerByte = Double(value) / 1000.0
        return String(format: "%.2f sats / vbyte", feePerByte)
    }

    var feeTimeText: String? {
        if transactionPriority == .Custom {
            return ""
        } else {
            return transactionPriority.time(isLiquid: createTx.isLiquid)
        }
    }

    var fee: Balance? {
        let feeAsset = network?.gdkNetwork.getFeeAsset()
        if let fee = transaction?.fee {
            return Balance.fromSatoshi(fee, assetId: feeAsset ?? "btc")
        }
        return nil
    }

    var totalWithoutFee: Balance? {
        let feeAsset = network?.gdkNetwork.getFeeAsset()
        let assetId = createTx.assetId ?? feeAsset ?? "btc"
        var amount = transaction?.amounts[assetId]
        if createTx.txType == .redepositExpiredUtxos {
            amount = createTx.addressee.satoshi ?? 0
        }
        guard let amount = amount else { return nil }
        return Balance.fromSatoshi(abs(amount), assetId: assetId)
    }

    var total: Balance? {
        let feeAsset = network?.gdkNetwork.getFeeAsset()
        var satoshi = totalWithoutFee?.satoshi ?? 0
        if createTx.txType == .redepositExpiredUtxos {
            satoshi = createTx.addressee.satoshi ?? 0
        }
        if feeAsset == assetId {
            satoshi += Int64(transaction?.fee ?? 0)
        }
        return Balance.fromSatoshi(satoshi, assetId: assetId)
    }

    var walletBalanceDenomText: String? { walletBalance?.toText(denominationType) }
    var walletBalanceFiatText: String? { walletBalance?.toFiatText() }
    var amountDenomText: String? { amount?.toValue(denominationType, locale: false).0 }
    var amountFiatText: String? { amount?.toFiat(locale: false).0 }
    var subamountDenomText: String? { subamount?.toValue(denominationType).0 }
    var subamountFiatText: String? { subamount?.toFiat().0 }
    var amountSendAllDenomText: String? { amountSendAll?.toValue(denominationType).0 }
    var amountSendAllFiatText: String? { amountSendAll?.toFiatText() }
    var totalDenomText: String? { total?.toText(denominationType) }
    var totalFiatText: String? { total?.toFiatText() }
    var feeDenomText: String? { fee?.toText(denominationType) }
    var feeFiatText: String? { fee?.toFiatText() == nil ? nil : "≈ \(fee?.toFiatText() ?? "")" }
    var totalWithoutFeeDenom: String? { totalWithoutFee?.toValue(denominationType).0 }
    var totalWithoutFeeFiat: String? { totalWithoutFee?.toFiat().0 }
    var totalWithoutFeeDenomUnformatted: String? { totalWithoutFee?.toValue(denominationType, locale: false).0 }
    var totalWithoutFeeFiatUnformatted: String? { totalWithoutFee?.toFiat(locale: false).0 }
    var totalWithoutFeeDenomText: String? { totalWithoutFee?.toText(denominationType) }
    var totalWithoutFeeFiatText: String? { totalWithoutFee?.toFiatText() }

    var walletBalanceText: String? { isFiat ? walletBalanceFiatText : walletBalanceDenomText }

    private var fallbackAmountBalance: Balance? {
        if let selected = createTx.selectedUtxos, !selected.isEmpty {
            let satoshi = selected.compactMap { $0.satoshi }.reduce(0, +)
            return Balance.fromSatoshi(satoshi, assetId: assetId)
        }
        return walletBalance
    }

    private func getSendAllAmountText(isFiat: Bool, unformatted: Bool) -> String? {
        let computedText = isFiat ? 
            (unformatted ? totalWithoutFeeFiatUnformatted : totalWithoutFeeFiat) : 
            (unformatted ? totalWithoutFeeDenomUnformatted : totalWithoutFeeDenom)
            
        if let text = computedText, !text.isEmpty {
            return text
        }

        let fallback = fallbackAmountBalance
        return isFiat ? fallback?.toFiat(locale: !unformatted).0 : fallback?.toValue(denominationType, locale: !unformatted).0
    }

    var amountText: String? {
        let isSendAll = createTx.txType == .sweep || (sendAll && createTx.txType != .redepositExpiredUtxos)
        if isSendAll {
            return getSendAllAmountText(isFiat: isFiat, unformatted: true)
        }
        return isFiat ? amountFiatText : amountDenomText
    }
    
    var subamountText: String? {
        let isSendAll = createTx.txType == .sweep || (sendAll && createTx.txType != .redepositExpiredUtxos)
        if isSendAll {
            let text = getSendAllAmountText(isFiat: !isFiat, unformatted: false) ?? ""
            return !isFiat ? "≈ \(text) \(fiatCurrency ?? "")" : "\(text) \(denomination ?? "")"
        }
        return isFiat ? "\(subamountDenomText ?? "") \(denomination ?? "")" : "≈ \(subamountFiatText ?? "") \(fiatCurrency ?? "")"
    }
    var conversionText: String? {
        return isFiat ? "\(totalDenomText ?? "")" : "\(totalFiatText ?? "")"
    }
    var totalText: String? { isFiat ? totalFiatText : totalDenomText }
    var feeText: String? { isFiat ? feeFiatText : feeDenomText }
    var feeConvertText: String? { !isFiat ? feeFiatText : feeDenomText }
    var totalWithoutFeeText: String? { isFiat ? totalWithoutFeeFiatText : totalWithoutFeeDenomText }

    func dialogInputDenominationViewModel() -> DialogInputDenominationViewModel? {
        let list: [DenominationType] = [ .BTC, .MilliBTC, .MicroBTC, .Bits, .Sats]
        let selected = denominationType // session?.settings?.denomination ?? .BTC
        let defaultNetwork: NetworkId = (wm?.prominentSession?.gdkNetwork.mainnet ?? true) ? .electrumMainnet : .electrumTestnet
        let network: NetworkId = subaccount?.networkId ?? defaultNetwork
        return DialogInputDenominationViewModel(
            denomination: selected,
            denominations: list,
            network: network,
            isFiat: isFiat,
            balance: sendAll || createTx.privateKey != nil ? totalWithoutFee : amount)
    }

    func dialogLiquidAssetToFiatViewModel() -> DialogLiquidAssetToFiatViewModel {
        return DialogLiquidAssetToFiatViewModel(
            assetName: assetInfo?.ticker ?? "",
            assetAmountTxt: amount?.satoshi == 0 ? "" : amountDenomText ?? "",
            fiatAmountTxt: amount?.satoshi == 0 ? "" : amountFiatText ?? "",
            isFiat: isFiat)
    }
    func sendDialogFeeViewModel() -> SendDialogFeeViewModel? {
        SendDialogFeeViewModel(
            transaction: transaction,
            feeEstimator: feeEstimator,
            denominationType: denominationType,
            subaccount: subaccount)
    }

    @MainActor func sendSendTxConfirmViewModel() -> SendTxConfirmViewModel? {
        guard let transaction, let subaccount else {
            return nil
        }
        return SendTxConfirmViewModel(
            transaction: transaction,
            subaccount: subaccount,
            denominationType: denominationType,
            isFiat: isFiat,
            txType: createTx.txType,
            unsignedPsbt: nil,
            signedPsbt: nil
        )
    }

    func validate() -> Task<Transaction?, Error>? {
        validateTask?.cancel()
        validateTask = Task {
            do {
                if let tx = try await validateTransaction() {
                    self.transaction = tx
                    return tx
                } else {
                    self.transaction = nil
                    return nil
                }
            } catch {
                self.transaction = nil
                throw error
            }
        }
        return validateTask
    }

    private func validateTransaction() async throws -> Transaction? {
        var tx = Transaction(self.transaction?.details ?? [:], accountId: subaccount?.id)
        if Task.isCancelled { return nil }
        if let feeRate = createTx.feeRate {
            tx.feeRate = feeRate
        } else if let feeRate = feeRate {
            tx.feeRate = feeRate
        }
        switch createTx.txType {
        case .transaction, .psbt, .lwkSwap:
            if createTx.sendAll && createTx.satoshi == nil {
                createTx.satoshi = 0
            } else if !createTx.sendAll && (createTx.satoshi == nil || createTx.satoshi == 0) {
                return tx
            }
            // Multisig require assetId = nil for bitcoin transaction
            if let networkId = network, networkId.multisig && networkId.bitcoin {
                createTx.addressee.assetId = nil
            }
            tx.addressees = [createTx.addressee]
        case .sweep:
            tx.sessionSubaccount = subaccount?.pointer ?? 0
            tx.privateKey = createTx.privateKey
            if tx.addressees.isEmpty {
                var address = try await accountBackend?.getReceiveAddress()
                address?.isGreedy = true
                address?.satoshi = 0
                var addressee = address.toDict()
                let btc = tx.networkIdInjected?.gdkNetwork.getFeeAsset()
                addressee?["id_asset"] = btc
                tx.details["addressees"] = [addressee]
            }
            if tx.utxos?.isEmpty ?? true {
                do {
                    let session = (accountBackend as? GdkAccountBackend)?.session
                    let unspent = try await session?.getUnspentOutputsForPrivateKey(
                        UnspentOutputsForPrivateKeyParams(
                            privateKey: tx.privateKey ?? "",
                            password: nil
                        )
                    )
                    tx.utxos = unspent ?? [:]
                } catch {
                    tx.error = error.description()
                    return tx
                }
            }
        case .bumpFee:
            tx.sessionSubaccount = subaccount?.pointer ?? 0
            tx.previousTransaction = createTx.previousTransaction
        case .bolt11:
            tx.addressees = [createTx.addressee]
            tx.anyAmouts = createTx.anyAmounts ?? false
        case .lnurl:
            tx.addressees = [createTx.addressee]
            tx.anyAmouts = createTx.anyAmounts ?? false
        case .redepositExpiredUtxos:
            let session = (accountBackend as? GdkAccountBackend)?.session
            let feeRate = createTx.feeRate ?? feeRate
            let guParams = GetUnspentOutputsParams(subaccount: subaccount?.pointer ?? 0, numConfs: 1)
            let res = try await session?.getUtxos(guParams)
            let crtParams = CreateRedepositTransactionParams(utxos: res?.unspentOutputs ?? [:], feeRate: feeRate, feeSubaccount: subaccount?.pointer ?? 0, expiredAt: nil, expiresIn: nil)
            var created = try await session?.createRedepositTransaction(params: crtParams)
            created?.accountId = subaccount?.id
            if let addr = created?.addressees.first {
                createTx.addressee = addr
            }
            if let error = tx.error {
                throw TransactionError.invalid(localizedDescription: error)
            }
            return created
        }
        if [TxType.transaction, TxType.bumpFee].contains(where: {$0 == createTx.txType }) {
            let session = (accountBackend as? GdkAccountBackend)?.session

            if let selected = createTx.selectedUtxos, !selected.isEmpty {
                var utxosDict: [String: [Any]] = [:]
                let defaultAssetId = createTx.assetId ?? session?.gdkNetwork.getFeeAsset() ?? "btc"
                for utxo in selected {
                    guard let dict = try? utxo.asDictionary() else { continue }
                    let asset = utxo.assetId ?? defaultAssetId
                    utxosDict[asset, default: []].append(dict)
                }
                tx.utxos = utxosDict
            } else {
                tx.utxos = nil
                let unspent = try await session?.getUnspentOutputs(GetUnspentOutputsParams(subaccount: subaccount?.pointer ?? 0, numConfs: 0))
                tx.utxos = unspent ?? [:]
            }
        }
        self.transaction = tx
        if Task.isCancelled { return nil }
        tx.amounts = [:]
        do {
            var created = try await accountBackend?.createTransaction(params: tx)
            created?.accountId = subaccount?.id
            return created
        } catch {
            tx.error = error.description()
            return tx
        }
    }

    func getExpiredUtxos() async throws -> [String: [[String: Any]]] {
        let blockHeight = networkBackend?.block?.height
        let params = GetUnspentOutputsParams(subaccount: subaccount?.pointer ?? 0, numConfs: 1, expiredAt: UInt64(blockHeight ?? 0))
        let session = (accountBackend as? GdkAccountBackend)?.session
        return try await session?.getUnspentOutputs(params) ?? [:]
    }

    func getAssetIcons() -> [UIImage] {
        transaction?.addressees.compactMap { $0.assetId }.compactMap { self.wm?.image(for: $0) } ?? []
    }

    var showFeesInTotals: Bool {
        if createTx.isLiquid {
            return feeEstimator?.feeRate(at: .High) ?? 0 > network?.gdkNetwork.defaultFee ?? 0
        }
        return true
    }
}
