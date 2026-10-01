import Foundation
import CoreBluetooth
import AsyncBluetooth
import SwiftCBOR
import Combine
import os

public class BleJadeConnection: HWConnectionProtocol {

    public var peripheral: Peripheral
    public weak var centralManager: CentralManager?

    public static let SERVICE_UUID = UUID(uuidString: "6e400001-b5a3-f393-e0a9-e50e24dcca9e")!
    public let WRITE_CHARACTERISTIC_UUID = UUID(uuidString: "6e400002-b5a3-f393-e0a9-e50e24dcca9e")!
    public let CLIENT_CHARACTERISTIC_CONFIG = UUID(uuidString: "6e400003-b5a3-f393-e0a9-e50e24dcca9e")!
    private static let MAX_OUTPUT_MSG_SIZE = 5 * 1024

    /// One GATT exchange at a time. The next request starts only after the previous response is done.
    private let exchanges = SerialTasks<Void>()
    /// Complete CBOR frames reassembled from notifications, delivered to the in-flight read.
    private let responses = AsyncQueue<Data>()
    private var mtu = 128
    private var centralCancellables = Set<AnyCancellable>()
    private var characteristicCancellables = Set<AnyCancellable>()
    private let closedState = OSAllocatedUnfairLock(initialState: true)
    private var closed: Bool {
        get { closedState.withLock { $0 } }
        set { closedState.withLock { $0 = newValue } }
    }

    public init(peripheral: Peripheral, centralManager: CentralManager?) {
        self.peripheral = peripheral
        self.centralManager = centralManager
        self.listening()
    }

    public func listening() {
        centralManager?.eventPublisher
            .sink { [weak self] event in
                guard let self else { return }
                switch event {
                case .didUpdateState(let state):
                    print("HW didUpdateState: \(state)")
                    guard state == .poweredOff else {
                        return
                    }
                    DispatchQueue.main.async { [self] in
                        self.close()
                    }
                case .didDisconnectPeripheral(let peripheral, _, _):
                    print("HW didDisconnectPeripheral")
                    guard peripheral.identifier == self.peripheral.identifier else {
                        return
                    }
                    DispatchQueue.main.async { [self] in
                        self.close()
                    }
                default:
                    break
                }
            }
            .store(in: &centralCancellables)
    }

    public func close() {
        let firstClose = closedState.withLockUnchecked { isClosed -> Bool in
            if isClosed { return false }
            isClosed = true
            return true
        }
        guard firstClose else { return }
        let peripheral = self.peripheral
        let centralManager = self.centralManager
        Task.detached {
            await peripheral.cancelAllOperations()
            try? await centralManager?.cancelPeripheralConnection(peripheral)
        }
        responses.finish()
        characteristicCancellables.forEach { $0.cancel() }
        characteristicCancellables.removeAll()
    }

    public func open() async throws {
        do {
            try await exchanges.run {
                if self.closed {
                    try await self.openLocked()
                }
            }
        } catch {
            close()
            throw error
        }
    }

    private func openLocked() async throws {
        closed = false
        responses.reset()
        try await centralManager?.connect(peripheral)
        if closed {
            throw HWError.Disconnected("")
        }
        mtu = peripheral.maximumWriteValueLength(for: .withResponse)
        print ("MTU \(mtu)")
        try await peripheral.setNotifyValue(false, forCharacteristicWithUUID: CLIENT_CHARACTERISTIC_CONFIG, ofServiceWithUUID: BleJadeConnection.SERVICE_UUID)
        try await peripheral.discoverServices(nil)
        for service in peripheral.discoveredServices ?? [] {
            try await peripheral.discoverCharacteristics(nil, for: service)
            service.discoveredCharacteristics!.forEach {
                print("\($0.uuid) \($0.properties) \($0.isNotifying)")
            }
        }
        try await setNotifyValue()
        var buffer = Data()
        var failed = false
        peripheral.characteristicValueUpdatedPublisher
            .filter { $0.characteristic.uuid.uuidString == self.CLIENT_CHARACTERISTIC_CONFIG.uuidString }
            .sink(receiveValue: { [weak self] event in
                guard let self, !failed else { return }
                let chunk = event.value ?? Data()
                if chunk.count > Self.MAX_OUTPUT_MSG_SIZE || buffer.count > Self.MAX_OUTPUT_MSG_SIZE - chunk.count {
                    buffer = Data()
                    failed = true
                    self.close()
                    return
                }
                buffer.append(chunk)
                let decode = try? CBOR.decode([UInt8](buffer), options: CBOROptions(maximumDepth: 1024))
                if decode != nil {
                    self.responses.enqueue(buffer)
                    buffer = Data()
                }
            }).store(in: &characteristicCancellables)
    }

    func setNotifyValue() async throws {
        var attempts = 0
        repeat {
            do {
                try await peripheral.setNotifyValue(true, forCharacteristicWithUUID: CLIENT_CHARACTERISTIC_CONFIG, ofServiceWithUUID: BleJadeConnection.SERVICE_UUID)
                return
            } catch {
                attempts += 1
                try await Task.sleep(nanoseconds: 3 * 1_000_000_000)
                if closed {
                    throw HWError.Disconnected("")
                }
            }
        } while (attempts < 3)
        throw HWError.Abort("Failure on bluetooth device initialization")
    }

    /// Shares the exchange queue. `exchange` dequeues directly so it does not take that queue twice.
    public func read() async throws -> Data? {
        do {
            return try await exchanges.run {
                try await self.responses.dequeue()
            }
        } catch {
            close()
            throw error
        }
    }

    public func write(_ data: Data) async throws {
        do {
            try await exchanges.run {
                try await self.writeLocked(data)
            }
        } catch {
            close()
            throw error
        }
    }

    /// Runs on `exchanges`. `exchange` calls this instead of `write` so it does not take that queue twice.
    private func writeLocked(_ data: Data) async throws {
        if closed {
            throw HWError.Disconnected("")
        }
        let chunks = data.chunked(into: 128)
        for chunk in chunks {
            if closed {
                throw HWError.Disconnected("")
            }
            try await peripheral.writeValue(chunk, forCharacteristicWithUUID: WRITE_CHARACTERISTIC_UUID, ofServiceWithUUID: BleJadeConnection.SERVICE_UUID, type: .withResponse)
        }
    }

    public func exchange(_ data: Data) async throws -> Data {
        do {
            return try await exchanges.run {
                if self.closed {
                    throw HWError.Disconnected("")
                }
#if DEBUG
                print("HW => \(data.hex)")
#endif
                try await self.writeLocked(data)
                guard let result = try await self.responses.dequeue() else {
                    throw HWError.Disconnected("")
                }
#if DEBUG
                print("HW <= \(result.hex)")
#endif
                return result
            }
        } catch {
            close()
            throw error
        }
    }

    deinit {
        close()
        centralCancellables.forEach { $0.cancel() }
        centralCancellables.removeAll()
    }
}
