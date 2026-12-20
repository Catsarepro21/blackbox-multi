import Foundation

/// Deterministic two-player host election based on lexicographical peer ID comparison.
enum HostElection: Sendable {
    static func isLocalHost(localID: String, remoteID: String) -> Bool {
        localID < remoteID
    }

    static func role(localID: String, remoteID: String) -> PlayerRole {
        isLocalHost(localID: localID, remoteID: remoteID) ? .alpha : .beta
    }

    static func match(localID: String, remoteID: String, candidates: [String]) -> PlayerRole? {
        guard !localID.isEmpty, !remoteID.isEmpty, localID != remoteID,
              candidates == [remoteID] else { return nil }
        return role(localID: localID, remoteID: remoteID)
    }
}
