import XCTest
import CryptoKit
import MultipeerConnectivity
@testable import BlackboxMulti

final class OrbitRadioTests: XCTestCase {
    func testBluetoothPages() {
        for size in [1, 128, 129, 4096, 16384] {
            let data = Data((0..<size).map { UInt8(truncatingIfNeeded: $0) })
            let pages = OrbitPages.split(data)
            var reader = OrbitPages()
            XCTAssertEqual(reader.accept(Data([0])), .waiting)
            for page in pages.dropLast() { XCTAssertEqual(reader.accept(page), .more) }
            XCTAssertEqual(reader.accept(pages.last ?? Data()), .complete(data))
        }
        XCTAssertTrue(OrbitPages.split(Data(count: 16385)).isEmpty)
    }

    func testRejectMissingAndReorderedPages() {
        let pages = OrbitPages.split(Data(count: 300))
        var reader = OrbitPages()
        XCTAssertEqual(reader.accept(Data([0,2,1])), .invalid)
        XCTAssertEqual(reader.accept(pages[1]), .invalid)
        XCTAssertEqual(reader.accept(pages[0]), .more)
        XCTAssertEqual(reader.accept(pages[0]), .invalid)
        XCTAssertEqual(reader.accept(Data([0])), .invalid)
        XCTAssertEqual(reader.accept(pages[2]), .invalid)
    }

    func testPeerRoundTrip() throws {
        let me = MCPeerID(displayName: UUID().uuidString)
        let peer = MCPeerID(displayName: UUID().uuidString)
        let hello = OrbitIntroduction(nonce: UUID(), identity: try NSKeyedArchiver.archivedData(
            withRootObject: peer, requiringSecureCoding: true), publicKey: Data())
        let other = try JSONDecoder().decode(OrbitIntroduction.self, from: JSONEncoder().encode(hello))
        XCTAssertEqual(other.peer(excluding: me), peer)
        XCTAssertNil(other.peer(excluding: peer))
    }

    func testReciprocalSessionTickets() throws {
        let a = Curve25519.KeyAgreement.PrivateKey()
        let b = Curve25519.KeyAgreement.PrivateKey()
        let keyA = try OrbitRadio.ticketSecret(a, remote: b.publicKey.rawRepresentation)
        let keyB = try OrbitRadio.ticketSecret(b, remote: a.publicKey.rawRepresentation)
        let ticket = OrbitTicket(sender: UUID(), recipient: UUID(), connection: Data(count: 2400))
        let box = try ChaChaPoly.seal(JSONEncoder().encode(ticket), using: keyA)
        let received = try JSONDecoder().decode(OrbitTicket.self, from: ChaChaPoly.open(box, using: keyB))
        XCTAssertTrue(received.valid(from: ticket.sender, to: ticket.recipient))
        XCTAssertFalse(received.valid(from: ticket.sender, to: UUID()))
        XCTAssertFalse(received.valid(from: ticket.recipient, to: ticket.sender))
    }
}
