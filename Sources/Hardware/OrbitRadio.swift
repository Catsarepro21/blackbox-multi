import Foundation
import CryptoKit
import CoreBluetooth
import MultipeerConnectivity

// Dynamic GATT reads carry only the introduction and MCSession connection data.
// Each page fits a typical iPhone ATT read. Smaller MTUs use the same page at an offset.
struct OrbitPages {
    static let width = 128
    static let limit = 128
    private var next = 0
    private var total = 0
    private var buffer = Data()

    static func split(_ bytes: Data) -> [Data] {
        guard !bytes.isEmpty, bytes.count <= width * limit else { return [] }
        let count = (bytes.count + width - 1) / width
        return (0..<count).map { i in
            Data([UInt8(i), UInt8(count)]) + bytes.dropFirst(i * width).prefix(width)
        }
    }

    enum Result: Equatable { case waiting, more, complete(Data), invalid }
    mutating func accept(_ page: Data) -> Result {
        if page == Data([0]), next == 0 { return .waiting }
        guard (3...Self.width + 2).contains(page.count) else { return .invalid }
        let index = Int(page[page.startIndex])
        let count = Int(page[page.startIndex + 1])
        guard index == next, index < count, count <= Self.limit,
              next == 0 || total == count,
              index == count - 1 || page.count == Self.width + 2 else { return .invalid }
        total = count
        next += 1
        buffer.append(contentsOf: page.dropFirst(2))
        return next == count ? .complete(buffer) : .more
    }
}

struct OrbitIntroduction: Codable {
    let nonce: UUID
    let identity: Data
    let publicKey: Data

    func peer(excluding local: MCPeerID) -> MCPeerID? {
        guard let peer = try? NSKeyedUnarchiver.unarchivedObject(ofClass: MCPeerID.self, from: identity),
              UUID(uuidString: peer.displayName) != nil, peer.displayName != local.displayName else { return nil }
        return peer
    }
}

struct OrbitTicket: Codable {
    let sender: UUID
    let recipient: UUID
    let connection: Data

    func valid(from other: UUID, to local: UUID) -> Bool {
        sender == other && recipient == local && sender != recipient && !connection.isEmpty
    }
}

// Both phones advertise and read. No device names, sensor data or game messages
// are published. The service UUID is specific to this version of the handshake.
@MainActor
final class OrbitRadio: NSObject {
    private let serviceID = CBUUID(string: "5D610FE0-683F-4808-AB98-987393B3E5BF")
    private let helloID = CBUUID(string: "5D610FE1-683F-4808-AB98-987393B3E5BF")
    private let ticketID = CBUUID(string: "5D610FE2-683F-4808-AB98-987393B3E5BF")
    private let nonce = UUID()
    private let key = Curve25519.KeyAgreement.PrivateKey()
    private var ticketKey: SymmetricKey?
    private let session: MCSession
    private var scanner: CBCentralManager?
    private var publisher: CBPeripheralManager?
    private var seen: [UUID: (CBPeripheral, TimeInterval)] = [:]
    private var target: CBPeripheral?
    private var scanTask: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    private var introductions = [Data]()
    private var tickets = [Data]()
    private var readers = [UUID: [CBUUID: Int]]()
    private var incoming = OrbitPages()
    private var other: OrbitIntroduction?
    private var peer: MCPeerID?
    private var remoteData: Data?
    private var handedOff = false
    private var settledSince: TimeInterval?

    var detected: (() -> Void)?
    var ready: ((MCPeerID, Data) -> Void)?
    var retry: (() -> Void)?
    var failed: ((String) -> Void)?

    init(session: MCSession) { self.session = session; super.init() }

    func start() {
        guard let archive = try? NSKeyedArchiver.archivedData(withRootObject: session.myPeerID, requiringSecureCoding: true),
              let hello = try? JSONEncoder().encode(OrbitIntroduction(nonce: nonce, identity: archive, publicKey: key.publicKey.rawRepresentation)) else {
            failed?("Orbit could not prepare nearby discovery. Reopen Together.")
            return
        }
        introductions = OrbitPages.split(hello)
        scanner = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false])
        publisher = CBPeripheralManager(delegate: self, queue: .main, options: [CBPeripheralManagerOptionShowPowerAlertKey: false])
    }

    func stop() {
        scanTask?.cancel()
        pollTask?.cancel()
        scanner?.delegate = nil
        target?.delegate = nil
        if scanner?.state == .poweredOn {
            scanner?.stopScan()
            if let target { scanner?.cancelPeripheralConnection(target) }
        }
        publisher?.delegate = nil
        if publisher?.state == .poweredOn {
            publisher?.stopAdvertising()
            publisher?.removeAllServices()
        }
        scanner = nil
        publisher = nil
        target = nil
        seen.removeAll()
        readers.removeAll()
        detected = nil
        ready = nil
        retry = nil
        failed = nil
    }

    private func check(_ state: CBManagerState) -> Bool {
        switch state {
        case .poweredOn: return true
        case .unauthorized: failed?("Allow Bluetooth for Orbit or LiveContainer in Privacy & Security, then tap Together.")
        case .poweredOff: failed?("Turn on Bluetooth on both phones, then tap Together.")
        case .unsupported: failed?("This device cannot use Bluetooth discovery.")
        case .resetting: retry?()
        default: break
        }
        return false
    }

    private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        seen = seen.filter { now - $0.value.1 < 4 }
        guard target == nil else { return }
        guard seen.count == 1, let device = seen.values.first?.0 else {
            settledSince = nil
            return
        }
        if settledSince == nil { settledSince = now }
        guard now - (settledSince ?? now) >= 1.5 else { return }
        target = device
        device.delegate = self
        detected?()
        scanner?.connect(device)
    }

    private func readTicket() {
        guard let device = target, let field = device.services?.first(where: { $0.uuid == serviceID })?
            .characteristics?.first(where: { $0.uuid == ticketID }) else { retry?(); return }
        device.readValue(for: field)
    }

    // Ephemeral keys protect the connection details from passive BLE readers.
    // The automated match does not authenticate the other player's identity.
    nonisolated static func ticketSecret(_ key: Curve25519.KeyAgreement.PrivateKey, remote: Data) throws -> SymmetricKey {
        let publicKey = try Curve25519.KeyAgreement.PublicKey(rawRepresentation: remote)
        let shared = try key.sharedSecretFromKeyAgreement(with: publicKey)
        return shared.hkdfDerivedSymmetricKey(using: SHA256.self, salt: Data("OrbitBLE1".utf8),
                                              sharedInfo: Data("MCSession".utf8), outputByteCount: 32)
    }

    private func receiveHello(_ bytes: Data) {
        guard let hello = try? JSONDecoder().decode(OrbitIntroduction.self, from: bytes),
              hello.nonce != nonce, let remote = hello.peer(excluding: session.myPeerID) else { retry?(); return }
        guard let shared = try? Self.ticketSecret(key, remote: hello.publicKey) else { retry?(); return }
        ticketKey = shared
        other = hello
        peer = remote
        session.nearbyConnectionData(forPeer: remote) { [weak self] data, _ in
            Task { @MainActor [weak self] in
                guard let self, self.target != nil else { return }
                guard let data, !data.isEmpty,
                      let encoded = try? JSONEncoder().encode(OrbitTicket(sender: self.nonce, recipient: hello.nonce, connection: data)),
                      let sealed = try? ChaChaPoly.seal(encoded, using: shared)
                else { self.retry?(); return }
                self.tickets = OrbitPages.split(sealed.combined)
                guard !self.tickets.isEmpty else { self.retry?(); return }
                self.finishIfReady()
            }
        }
        readTicket()
    }

    private func finishIfReady() {
        guard !handedOff, let peer, let remoteData, !tickets.isEmpty else { return }
        handedOff = true
        scanTask?.cancel()
        scanner?.stopScan()
        publisher?.stopAdvertising()
        ready?(peer, remoteData)
    }
}

extension OrbitRadio: @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central === scanner, check(central.state) else { return }
        central.scanForPeripherals(withServices: [serviceID], options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
        scanTask?.cancel()
        scanTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
                self?.tick()
            }
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard central === scanner, !handedOff else { return }
        if let target, target.identifier != peripheral.identifier { retry?(); return }
        if seen[peripheral.identifier] == nil { settledSince = nil }
        seen[peripheral.identifier] = (peripheral, ProcessInfo.processInfo.systemUptime)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard peripheral === target else { return }
        peripheral.discoverServices([serviceID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        if peripheral === target { retry?() }
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        if peripheral === target && !handedOff { retry?() }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard peripheral === target else { return }
        guard error == nil, let service = peripheral.services?.first(where: { $0.uuid == serviceID })
        else { retry?(); return }
        peripheral.discoverCharacteristics([helloID, ticketID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard peripheral === target else { return }
        guard error == nil, let hello = service.characteristics?.first(where: { $0.uuid == helloID })
        else { retry?(); return }
        peripheral.readValue(for: hello)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral === target, !handedOff else { return }
        guard error == nil, let data = characteristic.value else { retry?(); return }
        switch incoming.accept(data) {
        case .invalid: retry?()
        case .waiting:
            pollTask = Task { @MainActor [weak self] in
                do { try await Task.sleep(for: .milliseconds(180)) } catch { return }
                self?.readTicket()
            }
        case .more: peripheral.readValue(for: characteristic)
        case .complete(let bytes):
            incoming = OrbitPages()
            if characteristic.uuid == helloID { receiveHello(bytes); return }
            guard let other, let ticketKey,
                  let sealed = try? ChaChaPoly.SealedBox(combined: bytes),
                  let plain = try? ChaChaPoly.open(sealed, using: ticketKey),
                  let ticket = try? JSONDecoder().decode(OrbitTicket.self, from: plain),
                  ticket.valid(from: other.nonce, to: nonce) else { retry?(); return }
            remoteData = ticket.connection
            finishIfReady()
        }
    }
}

extension OrbitRadio: @preconcurrency CBPeripheralManagerDelegate {
    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        guard peripheral === publisher, check(peripheral.state) else { return }
        let service = CBMutableService(type: serviceID, primary: true)
        service.characteristics = [helloID, ticketID].map {
            CBMutableCharacteristic(type: $0, properties: .read, value: nil, permissions: .readable)
        }
        peripheral.add(service)
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didAdd service: CBService, error: Error?) {
        guard peripheral === publisher else { return }
        guard error == nil else { failed?("Bluetooth discovery could not start. Tap Together to retry."); return }
        peripheral.startAdvertising([CBAdvertisementDataServiceUUIDsKey: [serviceID]])
    }

    func peripheralManagerDidStartAdvertising(_ peripheral: CBPeripheralManager, error: Error?) {
        if peripheral === publisher && error != nil { failed?("Bluetooth advertising failed. Tap Together to retry.") }
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveRead request: CBATTRequest) {
        let field = request.characteristic.uuid
        let id = request.central.identifier
        guard peripheral === publisher, field == helloID || field == ticketID,
              readers[id] != nil || readers.count < 8 else {
            peripheral.respond(to: request, withResult: .readNotPermitted)
            return
        }
        let frames = field == helloID ? introductions : tickets
        var page = readers[id]?[field] ?? -1
        if request.offset == 0 && !frames.isEmpty { page = (page + 1) % frames.count }
        let bytes = page < 0 ? Data([0]) : frames[page]
        guard request.offset <= bytes.count else { peripheral.respond(to: request, withResult: .invalidOffset); return }
        readers[id, default: [:]][field] = page
        request.value = Data(bytes.dropFirst(request.offset))
        peripheral.respond(to: request, withResult: .success)
    }
}
