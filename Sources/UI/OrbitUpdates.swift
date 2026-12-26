import SwiftUI
import UIKit

struct OrbitRelease: Decodable, Equatable {
    let version: String
    let buildVersion: String
    let downloadURL: URL

    static let base = "https://raw.githubusercontent.com/Catsarepro21/blackbox-multi/"
    static let source = base + "orbit-feed/source.json"
    static let bundle = "com.blackboxmulti.BlackboxMulti"

    private struct Feed: Decodable {
        struct App: Decodable {
            let bundleIdentifier: String
            let versions: [OrbitRelease]
        }
        let apps: [App]
    }

    static func newer(in data: Data, installed: Int) -> OrbitRelease? {
        guard data.count <= 65_536, installed > 0,
              let feed = try? JSONDecoder().decode(Feed.self, from: data),
              let app = feed.apps.first(where: { $0.bundleIdentifier == bundle }),
              let release = app.versions.first,
              let number = Int(release.buildVersion), number > installed,
              release.version == "1.1.\(number)" else { return nil }
        let url = release.downloadURL
        let hash = url.deletingLastPathComponent().lastPathComponent
        guard hash.count == 40, hash.allSatisfy({ $0.isHexDigit }),
              url.absoluteString == base + hash + "/Orbit.ipa" else { return nil }
        return release
    }
}

struct OrbitUpdates: View {
    @Environment(\.scenePhase) private var phase
    @AppStorage("orbit.checked") private var lastCheck = 0.0
    @AppStorage("orbit.release") private var cached = Data()
    @State private var showing = false
    private var installed: Int {
        Int(Bundle.main.object(forInfoDictionaryKey: "OrbitBuild") as? String ?? "") ?? 0
    }

    var body: some View {
        Group {
            if let release = OrbitRelease.newer(in: cached, installed: installed) {
                Button { showing = true } label: {
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundStyle(Color.mint).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Orbit update available")
                .confirmationDialog("Orbit \(release.version)", isPresented: $showing, titleVisibility: .visible) {
                    Button("Download IPA") { UIApplication.shared.open(release.downloadURL) }
                    Button("Copy LiveContainer source") { UIPasteboard.general.string = OrbitRelease.source }
                    Button("Later", role: .cancel) {}
                } message: {
                    Text("In LiveContainer, refresh Orbit under Sources and install over the existing app.")
                }
            } else {
                Color.clear.frame(width: 0, height: 0).accessibilityHidden(true)
            }
        }
        .task(id: phase) {
            guard phase == .active, installed > 0, let url = URL(string: OrbitRelease.source) else { return }
            let now = Date().timeIntervalSince1970
            guard now < lastCheck || now - lastCheck >= 21_600 else { return }
            lastCheck = now
            do {
                var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
                request.httpShouldHandleCookies = false
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                      http.url == url, OrbitRelease.newer(in: data, installed: installed) != nil else { return }
                cached = data
            } catch {
                // Retry on a later visit, never block gameplay or present an offline alert.
                lastCheck = now - 20_700
            }
        }
    }
}
