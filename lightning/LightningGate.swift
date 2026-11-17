// Gates Lightning activation on Greenlight's capacity answer for the wallet's node, before the node is registered.
import Foundation

public enum LightningGateError: Error, Sendable {
    case atCapacity
    case availabilityUnknown

    public var title: String {
        switch self {
        case .atCapacity:
            return "Lightning Is at Capacity"
        case .availabilityUnknown:
            return "Couldn’t Enable Lightning"
        }
    }

    public var message: String {
        switch self {
        case .atCapacity:
            return "We are rolling out Lightning access as capacity becomes available. Please try again soon."
        case .availabilityUnknown:
            return "We are unable to enable Lightning on your wallet at this time. Please try again soon."
        }
    }
}

enum LightningAvailableNodeIdStore {
    private static let keyPrefix = "lightning_available_node_id"

    static func get(walletId: String) -> String? {
        UserDefaults.standard.string(forKey: key(walletId: walletId))
    }

    static func set(walletId: String, nodeId: String) {
        UserDefaults.standard.set(nodeId, forKey: key(walletId: walletId))
    }

    private static func key(walletId: String) -> String {
        "\(keyPrefix)_\(walletId)"
    }
}

public enum GateLightningActivation {
    // Returns the derived node id so the caller can check it against the node Greenlight registers
    public static func invoke(walletId: String, isEphemeral: Bool, mnemonic: String) throws -> String {
        guard let nodeId = try? GreenlightSdk.nodeId(mnemonic: mnemonic) else {
            throw LightningGateError.availabilityUnknown
        }
        let nodeIdHex = nodeId.toHex()

        if !isEphemeral,
           let cached = LightningAvailableNodeIdStore.get(walletId: walletId),
           cached.caseInsensitiveCompare(nodeIdHex) == .orderedSame {
            return nodeIdHex
        }
        let res = try? GreenlightSdk.isLightningAvailable(nodeId: nodeId)
        switch res {
        case true:
            if !isEphemeral {
                LightningAvailableNodeIdStore.set(walletId: walletId, nodeId: nodeIdHex)
            }
        case false:
            throw LightningGateError.atCapacity
        case nil:
            throw LightningGateError.availabilityUnknown
        }
        return nodeIdHex
    }
}
