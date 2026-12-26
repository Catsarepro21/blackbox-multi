import SwiftUI

struct Observatory: View {
    let engine: PuzzleEngine
    @Environment(\.dismiss) private var dismiss
    @AppStorage("orbit.autoCues") private var cues = true
    @AppStorage("orbit.sound") private var sound = true
    @AppStorage("orbit.haptics") private var haptics = true
    @State private var preview = false
    @State private var reset = false
    @State private var help = false
    @State private var finale = false
    private var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if engine.skyMemory.trail.last == "silhouette" {
                        PetalSeal(count:engine.skyMemory.petals,tint:OrbitPalette.solarAmber)
                    }
                    Button {
                        if engine.canOpenZenith {
                            if engine.exploringTogether { engine.stopPairing() }
                            finale = true
                        }
                    } label: {
                        VStack(spacing: 10) {
                            seal.frame(width: 144, height: 144)
                            Text("ZENITH").font(.caption.bold()).tracking(4)
                            if !engine.canOpenZenith {
                                Label("\(engine.knownSolveCount) / \(Zenith.unlockCount)", systemImage: "lock")
                                    .font(.caption.monospacedDigit())
                            } else {
                                Label(engine.zenithComplete ? "Replay" : "Enter", systemImage: "play.fill")
                                    .font(.subheadline)
                            }
                        }.foregroundStyle(OrbitPalette.solarAmber)
                    }
                    .disabled(!engine.canOpenZenith)
                    .accessibilityHint("Solve any 18 stars to unlock the finale")
                    HStack(spacing: 15) {
                        ledger(false, name: "Solo", tint: OrbitPalette.celestialCyan)
                        ledger(true, name: "Together", tint: OrbitPalette.lunarViolet)
                    }
                    if engine.solveStreak >= 2 {
                        Label("Session streak: \(engine.solveStreak) stars", systemImage: "flame.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(OrbitPalette.solarAmber)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(OrbitPalette.solarAmber.opacity(0.12), in: Capsule())
                    }
                    VStack(spacing: 15) {
                        Toggle(isOn: $cues) { Label("Automatic clues", systemImage: "sparkle") }
                        Toggle(isOn: $sound) { Label("Solve sound", systemImage: "speaker.wave.2") }
                        if sound {
                            Button { engine.previewSolveTone() } label: {
                                Label("Preview harmonic chime", systemImage: "music.note")
                                    .font(.subheadline)
                                    .foregroundStyle(OrbitPalette.celestialCyan)
                                    .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        Toggle(isOn: $haptics) { Label("Haptics", systemImage: "waveform") }
                        if haptics {
                            DisclosureGroup("Preview sensor taps", isExpanded:$preview) {
                                ForEach(CoverCue.allCases,id:\.rawValue) { cue in
                                    Button { engine.previewCover(cue) } label: {
                                        Label(cue.rawValue,systemImage:cue.symbol)
                                            .frame(maxWidth:.infinity,minHeight:44,alignment:.leading)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .tint(OrbitPalette.auroraMint)
                    .padding(18).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    HStack(spacing: 18) {
                        Button {
                            if engine.exploringTogether { engine.stopPairing() }
                            dismiss()
                            engine.resetOnboarding()
                        } label: {
                            Label("Welcome Tour", systemImage:"hand.wave")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(OrbitPalette.solarAmber)
                                .frame(minHeight:44)
                        }
                        Button {
                            engine.beginFirstLight(replay:true)
                        } label: {
                            Label("Replay First Light", systemImage:"sparkles")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(OrbitPalette.celestialCyan)
                                .frame(minHeight:44)
                        }
                    }
                    HStack(spacing:0) {
                        ForEach(OutsidePuzzle.discoveries,id:\.id) { star in
                            Button {
                                if engine.exploringTogether { engine.stopPairing() }
                                engine.enterPuzzle(star.id)
                            } label: {
                                Image(systemName:star.glyph)
                                    .foregroundStyle(engine.solvedIDs.contains(star.id) ? OrbitPalette.solarAmber : Orbit.tint(star))
                                    .frame(width:44,height:44)
                            }.accessibilityLabel(star.levelTitle)
                        }
                    }
                    Button("Reset progress", role: .destructive) { reset = true }
                        .font(.footnote).padding(6)
                    Text("Orbit \(build)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }.padding(.horizontal, 22).padding(.bottom, 28)
            }
            .background(Color.black)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { help = true } label: { Image(systemName: "questionmark.circle") }.accessibilityLabel("How to play")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }.accessibilityLabel("Close")
                }
            }
            .alert("Reset all progress?", isPresented: $reset) {
                Button("Reset progress", role: .destructive) {
                    engine.resetSolvedProgress()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: { Text("All stars, gold rings and Zenith progress on this phone will be cleared.") }
            .alert("Orbit", isPresented: $help) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Move your phone or change a setting. Tap ? for a visual clue, then tap again for the solution. Pinch inward to leave.\n\nTap the dots to find an open star. Gold rings mark complete trios. Solve any 18 stars to reach Zenith.\n\nFor two phones, choose the double orbit on both. Pause audio before volume puzzles.")
            }
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: $finale) { ZenithView(engine: engine) }
        .onAppear { engine.skyMemory.observatory = true }
        .onChange(of: engine.activePuzzleID) { _, id in if id != nil { dismiss() } }
    }

    private func ledger(_ duo: Bool, name: String, tint: Color) -> some View {
        let ids = Orbit.levels(duo).map(\.id)
        let count = engine.solvedIDs.intersection(ids).count
        return VStack(spacing: 10) {
            Label(name, systemImage: duo ? "person.2" : "person")
                .font(.headline).foregroundStyle(tint).minimumScaleFactor(0.8)
            Text("\(count) / \(ids.count)").monospacedDigit()
            ProgressView(value: Double(count), total: Double(ids.count)).tint(tint)
        }
        .padding(15).background(tint.opacity(0.085), in: RoundedRectangle(cornerRadius: 21, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(count) of \(ids.count)")
    }

    private var seal: some View {
        let fraction = min(1, Double(engine.knownSolveCount) / Double(Zenith.unlockCount))
        return Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = size.width * 0.43
            for i in 0..<18 {
                let a = CGFloat(i) * .pi / 9 - .pi / 2
                let p = CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
                let lit = Double(i) < fraction * 18
                OrbitDraw.celestialBody(&ctx, center: p, radius: lit ? 3 : 2,
                                         color: lit ? OrbitPalette.solarAmber : .gray.opacity(0.45))
            }
            for i in 0..<(engine.zenithComplete ? 9 : 3) {
                var layer = ctx
                layer.translateBy(x: c.x, y: c.y)
                layer.rotate(by: .degrees(Double(i)*40))
                let ellipse = Path(ellipseIn: CGRect(x:-r*0.8,y:-r*0.35,width:r*1.6,height:r*0.7))
                layer.stroke(ellipse, with: .color(OrbitPalette.ordered[i%6].opacity(0.7)), lineWidth: 1)
            }
            OrbitDraw.celestialBody(&ctx, center: c, radius: 6 + 10 * fraction, color: OrbitPalette.solarAmber)
        }
    }
}
