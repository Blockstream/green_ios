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

public enum GateLightningActivation {
    // Returns the derived node id so the caller can check it against the node Greenlight registers
    public static func invoke(mnemonic: String) throws -> String {
        guard let nodeId = try? GreenlightSdk.nodeId(mnemonic: mnemonic) else {
            throw LightningGateError.availabilityUnknown
        }
        switch try? GreenlightSdk.isLightningAvailable(nodeId: nodeId) {
        case true:
            return nodeId.toHex()
        case false:
            throw LightningGateError.atCapacity
        case nil:
            throw LightningGateError.availabilityUnknown
        }
    }
}
