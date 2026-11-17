import greenaddress
import hw

extension WalletManager {

    func resolveParentXpub(
        credentials: Credentials,
        parentXpub: String?
    ) async throws -> String? {
        if credentials.isWatchonly {
            return parentXpub
        }
        return try await getWalletIdentifier(credentials: credentials)?.xpubHashId
    }

    func getWalletIdentifier(credentials: Credentials, networkId: NetworkId) throws -> WalletIdentifier? {
        return try prominentSession?
            .getWalletIdentifier(
                gdkNetwork: networkId.gdkNetwork.network,
                credentials: credentials
            )
    }

    public func loginNetworkBackend(
        backend: NetworkBackend,
        credentials: Credentials,
        lightningCredentials: Credentials?,
        lightningRestoreOnly: Bool = false,
        device: HWDevice?,
        hwProtocol: HWProtocol? = nil,
        fullRestore: Bool,
        creation: Bool,
        resolvedParentXpub: String?,
        reconnect: Bool = false,
        recoveryCredentials: Credentials? = nil)
    async throws -> LoginUserResult? {
        do {
            // Disconnect if a reconnect is required on connected gdk backend
            if reconnect && backend.isConnected && backend is GdkNetworkBackend {
                try await backend.disconnect()
            }
            // Ensure backend is connected
            try await backend.connect(params: createConnectionParams(network: backend.network))

            switch backend {
            case let backend as GdkNetworkBackend:
                if creation && backend.network.multisig {
                    return nil
                }
                let result = try await backend.login(
                    credentials: credentials,
                    device: device,
                    hwProtocol: hwProtocol,
                    fullRestore: fullRestore,
                    creation: creation,
                    prominentNetworkId: prominentNetworkId
                )
                if reconnect && (result == nil || !backend.isLoggedIn || backend.isWatchOnly) {
                    throw LoginError.failed()
                }
                return result

            case let backend as GlNetworkBackend:
                guard let lightningCredentials, let resolvedParentXpub else {
                    return nil
                }
                logger.info("Connecting to gl backend \(backend.network.network)")
                return try await backend.login(
                    credentials: lightningCredentials,
                    restore: fullRestore || lightningRestoreOnly,
                    parentXpub: resolvedParentXpub,
                    gate: fullRestore || lightningRestoreOnly)
            case let backend as LwkNetworkBackend:
                logger.info("Connecting to lwk backend \(backend.network.network)")
                // disable watchonly for lwk
                if credentials.isWatchonly {
                    return nil
                }
                return try await backend.login(
                    credentials: credentials
                )
            default:
                return nil
            }
        } catch {
            // Only backends that were watch-only receive recovery credentials.
            if reconnect, let backend = backend as? GdkNetworkBackend, let recoveryCredentials {
                do {
                    try await restoreWatchonlySession(
                        backend: backend,
                        credentials: recoveryCredentials
                    )
                } catch let recoveryError {
                    let reason = recoveryError.localizedDescription
                    logger.error("Watch-only recovery failed on \(backend.network.network): \(reason, privacy: .public)")
                }
            }
            // Restored watch-only access is never hardware login success.
            throw error
        }
    }

    private func restoreWatchonlySession(
        backend: GdkNetworkBackend,
        credentials: Credentials
    ) async throws {
        try await backend.disconnect()
        backend.hwProtocol = nil
        try await backend.connect(params: createConnectionParams(network: backend.network))
        let restored = try await backend.login(
            credentials: credentials,
            device: nil,
            hwProtocol: nil,
            fullRestore: false,
            creation: false,
            prominentNetworkId: prominentNetworkId
        )
        guard restored != nil, backend.isLoggedIn, backend.isWatchOnly else {
            throw LoginError.failed()
        }
        _ = try await backend.getAccounts(refresh: false)
        try await backend.loadSettings()
    }

    public func loginLwkBoltz(boltzCredentials: Credentials, xpubHashId: String) {
        let backend = lwkBoltzBackend
        $deferredLwkLoginTask.withLock { task in
            task?.cancel()
            task = Task(priority: .high) { [weak backend] in
                _ = try await backend?.loginUser(boltzCredentials, xpubHashId: xpubHashId)
            }
        }
    }

    // swiftlint:disable:next function_parameter_count
    public func login(
        credentials: Credentials,
        lightningCredentials: Credentials?,
        boltzCredentials: Credentials?,
        device: HWDevice?,
        fullRestore: Bool,
        creation: Bool,
        parentXpub: String? = nil,
        hwProtocol: HWProtocol? = nil,
        reconnect: Bool = false,
        recoveryCredentials: Credentials? = nil
    ) async throws -> LoginUserResult? {
        try await lifecycleTasks.run {
            if reconnect {
                guard !self.networkBackends.isEmpty else {
                    throw GaError.GenericError("No wallet session")
                }
                guard device != nil, hwProtocol != nil else {
                    throw GaError.GenericError("Hardware device required for reconnect")
                }
            }
            return try await self.loginLocked(
                credentials: credentials,
                lightningCredentials: lightningCredentials,
                // Hardware reconnect must preserve the active or in-flight Boltz session.
                boltzCredentials: reconnect ? nil : boltzCredentials,
                device: device,
                hwProtocol: hwProtocol,
                fullRestore: fullRestore,
                creation: creation,
                parentXpub: parentXpub,
                reconnect: reconnect,
                recoveryCredentials: recoveryCredentials
            )
        }
    }

    // swiftlint:disable:next function_parameter_count
    private func loginLocked(
        credentials: Credentials,
        lightningCredentials: Credentials?,
        boltzCredentials: Credentials?,
        device: HWDevice?,
        hwProtocol: HWProtocol?,
        fullRestore: Bool,
        creation: Bool,
        parentXpub: String?,
        reconnect: Bool,
        recoveryCredentials: Credentials?
    ) async throws -> LoginUserResult? {
        if !reconnect {
            isEphemeral = !(credentials.bip39Passphrase ?? "").isEmpty
        }
        let lightningRestoreOnly = isEphemeral
        let resolvedParentXpub = try await resolveParentXpub(
            credentials: credentials,
            parentXpub: parentXpub
        )
        $networkErrors.withLock { $0.removeAll() }
        let outcomes: [(NetworkId, Result<LoginUserResult?, Error>)] = await withTaskGroup(
            of: (NetworkId, Result<LoginUserResult?, Error>).self
        ) { group in
            for (networkId, backend) in networkBackends where !reconnect || backend is GdkNetworkBackend {
                group.addTask(priority: .high) {
                    do {
                        let res = try await self.loginNetworkBackend(
                            backend: backend,
                            credentials: credentials,
                            lightningCredentials: lightningCredentials,
                            lightningRestoreOnly: lightningRestoreOnly,
                            device: device,
                            hwProtocol: hwProtocol,
                            fullRestore: fullRestore,
                            creation: creation,
                            resolvedParentXpub: resolvedParentXpub,
                            reconnect: reconnect,
                            recoveryCredentials: reconnect && backend.isLoggedIn &&
                                (backend as? GdkNetworkBackend)?.isWatchOnly == true ? recoveryCredentials : nil)
                        return (networkId, .success(res))
                    } catch {
                        // An existing passphrase Lightning node is optional and discovered best-effort.
                        if lightningRestoreOnly && backend is GlNetworkBackend {
                            logger.info("Greenlight restore-only discovery failed: \(error.localizedDescription, privacy: .public)")
                            return (networkId, .success(nil))
                        }
                        return (networkId, .failure(error))
                    }
                }
            }
            return await group.reduce(into: []) { $0.append($1) }
        }
        var loginUserDatas: [NetworkId: LoginUserResult?] = [:]
        for (networkId, outcome) in outcomes {
            switch outcome {
            case .success(let res):   loginUserDatas[networkId] = res
            case .failure(let error):
                $networkErrors.withLock { $0[networkId] = error }
            }
        }
        let prominentResult = loginUserDatas[prominentNetworkId] ?? nil
        // Other networks must not hide a failed primary-network login.
        guard prominentResult != nil, prominentNetworkBackend?.isLoggedIn == true else {
            throw networkErrors[prominentNetworkId] ?? LoginError.failed()
        }
        let loggedBackends = networkBackends.filter { $0.value.isLoggedIn }
        logger.info("WM sessions: \(loggedBackends.count)")
        let accounts = try await updateAccounts()
        logger.info("WM subaccounts: \(accounts.count)")
        if let boltzCredentials, let gdkResult = prominentResult {
            loginLwkBoltz(boltzCredentials: boltzCredentials, xpubHashId: gdkResult.xpubHashId)
        }
        try? await self.syncSettings(restore: fullRestore)
        return prominentResult
    }

    /// Merge visible account descriptors into the saved Jade watch-only credentials.
    public func reconcileJadeWatchonlyCredentials(for wallet: Wallet) async throws {
        guard wallet.isJade, wallet.hasWoCredentials else { return }
        let method = AuthenticationTypeHandler.AuthType.AuthKeyWoCredentials
        let credentials = try AuthenticationTypeHandler.getCredentials(
            method: method,
            for: wallet.keychain
        )
        let updatedDescriptors = try await getAccounts()
            .filter { !$0.hidden }
            .compactMap { $0.coreDescriptors }
            .reduce(into: [String](), { $0 += $1 })

        let updatedCredentials = credentials.replacingCoreDescriptors(updatedDescriptors)
        guard credentials.isSinglesigWatchonly && credentials.coreDescriptors != nil && credentials.coreDescriptors != updatedCredentials.coreDescriptors else {
            return
        }
        do {
            try AuthenticationTypeHandler.setCredentials(
                method: method,
                credentials: updatedCredentials,
                for: wallet.keychain
            )
        } catch {
            logger.error("Failed to update watch-only credentials: \(String(describing: error), privacy: .public)")
            throw error
        }
    }
}
