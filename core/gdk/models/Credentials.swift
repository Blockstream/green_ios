import Foundation

public struct Credentials: Codable {
    public enum CodingKeys: String, CodingKey {
        case mnemonic
        case bip39Passphrase = "bip39_passphrase"
        case pin
        case pinData = "pin_data"
        case username
        case password
        case coreDescriptors = "core_descriptors"
        case slip132ExtendedPubkeys = "slip132_extended_pubkeys"
        case masterXpub = "master_xpub"
    }
    public let mnemonic: String?
    public var bip39Passphrase: String?
    public let pin: String?
    public let pinData: PinData?
    public let username: String?
    public var password: String?
    public let coreDescriptors: [String]?
    public let slip132ExtendedPubkeys: [String]?
    public let masterXpub: String?

    public init(mnemonic: String? = nil,
                bip39Passphrase: String? = nil,
                pin: String? = nil,
                pinData: PinData? = nil,
                username: String? = nil,
                password: String? = nil,
                coreDescriptors: [String]? = nil,
                slip132ExtendedPubkeys: [String]? = nil,
                masterXpub: String? = nil) {
        self.mnemonic = mnemonic
        self.bip39Passphrase = bip39Passphrase
        self.pin = pin
        self.pinData = pinData
        self.username = username
        self.password = password
        self.coreDescriptors = coreDescriptors
        self.slip132ExtendedPubkeys = slip132ExtendedPubkeys
        self.masterXpub = masterXpub
    }

    public static func watchonlyMultisig(username: String, password: String) -> Credentials {
        return Credentials(username: username, password: password)
    }

    public static func watchonlySinglesig(coreDescriptors: [String]? = nil, slip132ExtendedPubkeys: [String]? = nil) -> Credentials {
        return Credentials(coreDescriptors: coreDescriptors, slip132ExtendedPubkeys: slip132ExtendedPubkeys)
    }

    public func replacingCoreDescriptors(_ descriptors: [String]) -> Credentials {
        // Update coreDescriptors if they are existing
        guard let coreDescriptors = coreDescriptors,
                !coreDescriptors.isEmpty && !descriptors.isEmpty else {
            return self
        }
        var updated = Set<String>(coreDescriptors + descriptors)
        if Set<String>(coreDescriptors) == updated {
            return self
        }
        return Credentials(
            mnemonic: mnemonic,
            bip39Passphrase: bip39Passphrase,
            pin: pin,
            pinData: pinData,
            username: username,
            password: password,
            coreDescriptors: Array(updated),
            slip132ExtendedPubkeys: slip132ExtendedPubkeys,
            masterXpub: masterXpub
        )
    }

    public var isWatchonly: Bool {
        return isMultisigWatchonly || isSinglesigWatchonly
    }
    public var isMultisigWatchonly: Bool {
        return !username.isNilOrEmpty
    }
    public var isSinglesigWatchonly: Bool {
        return !coreDescriptors.isNilOrEmpty || !slip132ExtendedPubkeys.isNilOrEmpty
    }
    public var isHardware: Bool {
        return !masterXpub.isNilOrEmpty
    }
}
