import SwiftUI

struct PairingView: View {
    let engine: PuzzleEngine
    let close: () -> Void
    @State private var room = String(Int.random(in: 100000...999999))
    @State private var input = ""
    @State private var hosting = false
    @State private var attempted = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Button("‹  Levels") { engine.stopPairing(); close() }.frame(minHeight: 44)
                Text("Pair phones").font(.largeTitle.bold())
                if engine.connectionState == .idle {
                    if attempted { Text("Pairing ended. Check Local Network access on both phones and try again.") }
                    Text("One player creates a room. The other enters its six digits nearby.")
                    Button("Create room") {
                        room = String(Int.random(in: 100000...999999))
                        hosting = true
                        attempted = true
                        engine.startPairing(room: room, hosting: true)
                    }.buttonStyle(.borderedProminent).controlSize(.large)
                    Divider()
                    TextField("Room number", text: $input)
                        .textFieldStyle(.roundedBorder).keyboardType(.numberPad)
                        .onChange(of: input) { _, value in input = String(value.filter(\.isNumber).prefix(6)) }
                    Button("Join room") {
                        hosting = false
                        attempted = true
                        engine.startPairing(room: input, hosting: false)
                    }.buttonStyle(.bordered).controlSize(.large).disabled(input.count != 6)
                } else {
                    Text(hosting ? "ROOM NUMBER" : "YOUR PLAYER ID").font(.caption.bold()).tracking(2)
                    Text(hosting ? room : engine.peerLabel).font(.largeTitle.monospaced().bold())
                    if let id = engine.pendingInvite {
                        Text("Does your partner’s screen show \(id)?").font(.title3.bold())
                        HStack {
                            Button("Accept") { engine.respondToInvite(true) }.buttonStyle(.borderedProminent)
                            Button("Decline") { engine.respondToInvite(false) }.buttonStyle(.bordered)
                        }
                    } else {
                        ProgressView()
                        Text(hosting ? "Waiting for a player nearby…" : "Show your player ID to the host to confirm.")
                    }
                    Button("Cancel") { engine.stopPairing() }
                }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(24)
        }.scrollDismissesKeyboard(.interactively)
    }
}
