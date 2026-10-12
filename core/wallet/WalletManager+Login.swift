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
        fullRestore: Bool,
        creation: Bool,
        resolvedParentXpub: String?,
        reconnect: Bool = false)
    async throws -> LoginUserResult? {
        if reconnect, backend is GdkNetworkBackend, backend.isConnected {
            try await backend.disconnect()
        }
        try await backend
            .connect(params: createConnectionParams(network: backend.network))
        if let backend = backend as? GdkNetworkBackend {
            // Disable gdk login on multisig on new wallet
            if creation && backend.network.multisig {
                return nil
            }
            logger.info("Connecting to gdk backend \(backend.network.network)")
            return try await backend.login(
                credentials: credentials,
                device: device,
                fullRestore: fullRestore,
                creation: creation,
                prominentNetworkId: prominentNetworkId
            )
        } else if let backend = backend as? GlNetworkBackend, let lightningCredentials {
            logger.info("Connecting to gl backend \(backend.network.network)")
            guard let parentXpub = resolvedParentXpub else {
                return nil
            }
            return try await backend.login(
                credentials: lightningCredentials,
                restore: fullRestore || lightningRestoreOnly,
                parentXpub: parentXpub)
        } else if let backend = backend as? LwkNetworkBackend {
            logger.info("Connecting to lwk backend \(backend.network.network)")
            // disable watchonly for lwk
            if credentials.isWatchonly {
                return nil
            }
            return try await backend.login(
                credentials: credentials
            )
        }
        return nil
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

    public func login(
        credentials: Credentials,
        lightningCredentials: Credentials?,
        boltzCredentials: Credentials?,
        device: HWDevice?,
        fullRestore: Bool,
        creation: Bool,
        parentXpub: String? = nil,
        hwProtocol: HWProtocol? = nil,
        reconnect: Bool = false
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
            if let hwProtocol {
                self.hwProtocol = hwProtocol
            }
            return try await self.loginLocked(
                credentials: credentials,
                lightningCredentials: lightningCredentials,
                // Hardware reconnect must preserve the active or in-flight Boltz session.
                boltzCredentials: reconnect ? nil : boltzCredentials,
                device: device,
                fullRestore: fullRestore,
                creation: creation,
                parentXpub: parentXpub,
                reconnect: reconnect
            )
        }
    }

    private func loginLocked(
        credentials: Credentials,
        lightningCredentials: Credentials?,
        boltzCredentials: Credentials?,
        device: HWDevice?,
        fullRestore: Bool,
        creation: Bool,
        parentXpub: String?,
        reconnect: Bool
    ) async throws -> LoginUserResult? {
        isEphemeral = !(credentials.bip39Passphrase ?? "").isEmpty
        let lightningRestoreOnly = isEphemeral
        hwDevice = device
        let resolvedParentXpub = try await resolveParentXpub(
            credentials: credentials,
            parentXpub: parentXpub
        )
        $networkErrors.withLock { $0.removeAll() }
        let outcomes: [(NetworkId, Result<LoginUserResult?, Error>)] = await withTaskGroup(
            of: (NetworkId, Result<LoginUserResult?, Error>).self
        ) { group in
            for (networkId, backend) in networkBackends {
                group.addTask(priority: .high) {
                    do {
                        let res = try await self.loginNetworkBackend(
                            backend: backend,
                            credentials: credentials,
                            lightningCredentials: lightningCredentials,
                            lightningRestoreOnly: lightningRestoreOnly,
                            device: device,
                            fullRestore: fullRestore,
                            creation: creation,
                            resolvedParentXpub: resolvedParentXpub,
                            reconnect: reconnect)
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
}
