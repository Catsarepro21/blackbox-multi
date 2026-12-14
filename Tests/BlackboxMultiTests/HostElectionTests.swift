import XCTest
@testable import BlackboxMulti

final class HostElectionTests: XCTestCase {
    func testLexicographicalDeterminism() {
        XCTAssertTrue(HostElection.isLocalHost(localID: "AAAA", remoteID: "BBBB"))
        XCTAssertEqual(HostElection.role(localID: "AAAA", remoteID: "BBBB"), .alpha)

        XCTAssertFalse(HostElection.isLocalHost(localID: "BBBB", remoteID: "AAAA"))
        XCTAssertEqual(HostElection.role(localID: "BBBB", remoteID: "AAAA"), .beta)
    }

    func testLexicographicalOrderingAcrossDigitAndCaseRanges() {
        XCTAssertTrue(HostElection.isLocalHost(localID: "0000", remoteID: "AAAA"))
        XCTAssertEqual(HostElection.role(localID: "0000", remoteID: "AAAA"), .alpha)

        XCTAssertTrue(HostElection.isLocalHost(localID: "AAAA", remoteID: "aaaa"))
        XCTAssertEqual(HostElection.role(localID: "AAAA", remoteID: "aaaa"), .alpha)

        XCTAssertFalse(HostElection.isLocalHost(localID: "aaaa", remoteID: "AAAA"))
        XCTAssertEqual(HostElection.role(localID: "aaaa", remoteID: "AAAA"), .beta)
    }

    func testEqualIDsDoNotElectHost() {
        XCTAssertFalse(HostElection.isLocalHost(localID: "SAME-ID", remoteID: "SAME-ID"))
        XCTAssertEqual(HostElection.role(localID: "SAME-ID", remoteID: "SAME-ID"), .beta)
    }

    func testAntisymmetryAcrossRandomUUIDPairs() {
        for _ in 0..<200 {
            let idA = UUID().uuidString
            var idB = UUID().uuidString
            while idB == idA {
                idB = UUID().uuidString
            }

            let aIsHost = HostElection.isLocalHost(localID: idA, remoteID: idB)
            let bIsHost = HostElection.isLocalHost(localID: idB, remoteID: idA)
            XCTAssertNotEqual(aIsHost, bIsHost, "Exactly one peer must elect Host for pair (\(idA), \(idB))")

            let roleA = HostElection.role(localID: idA, remoteID: idB)
            let roleB = HostElection.role(localID: idB, remoteID: idA)
            XCTAssertNotEqual(roleA, roleB, "Peers must receive distinct roles for pair (\(idA), \(idB))")
            XCTAssertEqual(Set([roleA, roleB]), Set([PlayerRole.alpha, PlayerRole.beta]))
            XCTAssertEqual(roleA, aIsHost ? .alpha : .beta)
            XCTAssertEqual(roleB, bIsHost ? .alpha : .beta)
        }
    }
}
