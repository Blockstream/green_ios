import Foundation
import CoreBluetooth
import AsyncBluetooth
import SwiftCBOR
import Combine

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
    private var closed = true

    public init(peripheral: Peripheral, centralManager: CentralManager?) {
        self.peripheral = peripheral
        self.centralManager = centralManager
        self.listening()
    }

    public func listening() {
        centralManager?.eventPublisher
            .sink {
                switch $0 {
                case .didUpdateState(let state):
                    guard state == .poweredOff else {
                        return
                    }
                    Task { try await self.close() }
                case .didDisconnectPeripheral(let peripheral, let isReconnecting, let error):
                    print("Disconnected to \(error?.localizedDescription)")
                    self.closed = true
                    Task { try await self.close() }
                default:
                    break
                }
            }
            .store(in: &centralCancellables)
    }

    public func open() async throws {
        try await exchanges.run {
            try await self.openLocked()
        }
    }

    /// Runs on `exchanges` so `reset()` cannot overlap an in-flight write. Must not call `exchange`/`read`/`write`.
    private func openLocked() async throws {
        responses.reset()
        closed = false
        try await centralManager?.connect(peripheral)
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
        characteristicCancellables.forEach { $0.cancel() }
        characteristicCancellables.removeAll()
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
                    self.failOversizedFrame()
                    return
                }
                buffer.append(chunk)
                let decode = try? CBOR.decode([UInt8](buffer), options: CBOROptions(maximumDepth: 1024))
                if decode != nil {
                    self.responses.enqueue(buffer)
                    buffer = Data()
                }
            }).store(in: &characteristicCancellables)
        if closed {
            characteristicCancellables.forEach { $0.cancel() }
            characteristicCancellables.removeAll()
            throw HWError.Disconnected("")
        }
    }

    /// Drops a partial frame that can never be a valid Jade message and closes the link.
    private func failOversizedFrame() {
        closed = true
        responses.finish()
        Task { try? await self.close() }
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
            }
        } while (attempts < 3)
        throw HWError.Abort("Failure on bluetooth device initialization")
    }

    /// Shares the exchange queue. `exchange` dequeues directly so it does not take that queue twice.
    public func read() async throws -> Data? {
        try await exchanges.run {
            try await self.responses.dequeue()
        }
    }

    public func write(_ data: Data) async throws {
        let chunks = data.chunked(into: 128)
        for chunk in chunks {
            try await peripheral.writeValue(chunk, forCharacteristicWithUUID: WRITE_CHARACTERISTIC_UUID, ofServiceWithUUID: BleJadeConnection.SERVICE_UUID, type: .withResponse)
        }
    }

    public func exchange(_ data: Data) async throws -> Data {
        try await exchanges.run {
            if self.closed {
                throw HWError.Disconnected("")
            }
#if DEBUG
            print(">= \(data.hex)")
#endif
            try await self.write(data)
            guard let result = try await self.responses.dequeue() else {
                throw HWError.Disconnected("")
            }
#if DEBUG
            print("<= \(result.hex)")
#endif
            return result
        }
    }

    /// `finish()` is outside `exchanges` so an in-flight `dequeue` can unblock instead of deadlocking.
    public func close() async throws {
        closed = true
        responses.finish()
        await peripheral.cancelAllOperations()
        await centralManager?.cancelAllOperations()
        try? await centralManager?.cancelPeripheralConnection(peripheral)
        characteristicCancellables.forEach { $0.cancel() }
        characteristicCancellables.removeAll()
    }

    deinit {
        centralCancellables.forEach { $0.cancel() }
    }
}
