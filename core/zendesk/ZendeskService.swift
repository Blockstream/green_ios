import Foundation
import greenaddress

/// Collects application context and consented diagnostics for the REST client.
/// UI callers supply the message and sharing choices; this service fills the
/// version, analytics, wallet and support fields used by the legacy integration.
@MainActor
public final class ZendeskService {
    public static let shared = ZendeskService()

    private let sdk: ZendeskSdk = .shared
    private var isSubmitting = false

    public func createNewTicketUrl(req: ZendeskRequest) -> URL? {
        guard var components = URLComponents(string: "https://help.blockstream.com/hc/en-us/requests/new") else {
            return nil
        }
        // Use the same field mapping and request snapshot as REST submission.
        components.queryItems = ZendeskTicket(req, tokens: []).customFields.map { field in
            URLQueryItem(name: "tf_\(field.id)", value: field.value)
        }
        return components.url
    }

    public func makeRequest(
        email: String = "",
        message: String = "",
        type: ZendeskRequestType = .incident,
        screenName: String? = nil,
        error: String? = nil,
        network: NetworkId? = nil,
        shareSettings: Bool = false,
        timestamp: TimeInterval = Date().timeIntervalSince1970,
        shareLogs: Bool = false
    ) -> ZendeskRequest {
        // Snapshot everything before awaiting, so switching wallets during log
        // export cannot mix fields from two different wallets in one request.
        let manager = WalletManager.current
        let wallet = WalletsStorage.shared.current
        let metadata = metadata(
            error: error,
            lightningSession: manager?.lightningSession,
            timestamp: timestamp
        )
        let nodeId = manager?.lightningSession?.nodeState()?.id
        return ZendeskRequest(
            email: email,
            message: message,
            appVersion: Bundle.main.versionNumber,
            osVersion: osVersion(),
            metadata: metadata,
            analyticsId: AnalyticsManager.shared.analyticsUUID,
            supportId: Self.supportId(manager: manager, nodeId: nodeId),
            type: type,
            screenName: screenName,
            hardware: wallet.flatMap(Self.hardware),
            accountType: Self.accountType(network),
            shareLogs: shareLogs,
            shareSettings: shareSettings)

    }

    public func submitNewTicket(
        req: ZendeskRequest
    ) async throws -> ZendeskSubmission {
        guard !req.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !req.message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ZendeskError.invalidInput
        }
        guard !isSubmitting else { throw ZendeskError.submissionInProgress }
        guard AppSettings.shared.gdkSettings?.tor != true else {
            throw ZendeskError.torEnabled
        }
        isSubmitting = true
        do {
            try Task.checkCancellation()
            let date = Date()
            var logs: [ZendeskUploadFile] = []
            if req.shareLogs {
                logs = try await Self.exportLogs(date: date)
            }
            try Task.checkCancellation()
            guard AppSettings.shared.gdkSettings?.tor != true else {
                throw ZendeskError.torEnabled
            }
            let submission = try await sdk.submitNewTicket(req: req, logs: logs)
            isSubmitting = false
            return submission
        } catch {
            isSubmitting = false
            throw error
        }
    }

    public func copyLogs() -> String {
        let sections = LoggerCategory.allCases.map { category in
            let body = logger.export(category: category).joined(separator: "\n")
            return "======= \(category) logs =======\n\(body)"
        }
        return sections.joined(separator: "\n\n")
    }

    private nonisolated static func exportLogs(date: Date) async throws -> [ZendeskUploadFile] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd-MM-yyyy_HH-mm-ss"
        let prefix = formatter.string(from: date)
        return try LoggerCategory.allCases.compactMap { category in
            try Task.checkCancellation()
            let text = logger.export(category: category).joined(separator: "\n")
            guard !text.isEmpty else { return nil }
            return ZendeskUploadFile(filename: "\(prefix)_\(category.rawValue).log", text: text)
        }
    }

    public static func supportId(manager: WalletManager?, nodeId: String?) -> String {
        // Include both chains: activeLiquidBackends alone cannot supply the
        // Bitcoin receiving ID used by the legacy SupportManager format.
        let backends = (manager?.activeBitcoinBackends ?? []) + (manager?.activeLiquidBackends ?? [])
        let multisig = backends.filter { !$0.network.electrum && !$0.network.lightning }
        var ids: [String] = []
        if let receivingId = multisig.first(where: { !$0.network.liquid })?.accounts.first?.receivingId {
            ids.append("bitcoin:\(receivingId)")
        }
        if let receivingId = multisig.first(where: { $0.network.liquid })?.accounts.first?.receivingId {
            ids.append("liquidnetwork:\(receivingId)")
        }
        if let nodeId { ids.append("lightning:\(nodeId)") }
        return ids.joined(separator: ",")
    }

    private static func hardware(_ wallet: Wallet) -> String? {
        if wallet.isLedger {
            return "ledger_nano_x"
        } else if wallet.isJade {
            switch wallet.boardType {
            case .v1, .v1_1: return "jade_classic"
            case .v2: return "jade_plus"
            case .v2c: return "jade_core"
            default: return "jade"
            }
        }
        return nil
    }

    private static func accountType(_ network: NetworkId?) -> String? {
        guard let network else { return nil }
        if network.lightning { return "lightning__green_" }
        return network.singlesig ? "singlesig__green_" : "multisig_shield__green_"
    }

    private func metadata(
        error: String?,
        lightningSession: LightningSessionManager?,
        timestamp: TimeInterval
    ) -> String {
        let nodeId = lightningSession?.nodeState()?.id
        var metadata = "\(error ?? "")\r\nTimestamp: \(Int(timestamp))\r\n"
        if let nodeId {
            metadata += "Lightning node id: \(nodeId)\r\n"
            metadata += "Lightning logged: \(lightningSession?.logged ?? false)\r\n"
        }

        return metadata
    }

    private func osVersion() -> String {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        return "\(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"
    }
}
