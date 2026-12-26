import SwiftUI
import UniformTypeIdentifiers

/// The exported object is an actual, readable puzzle. The UUID never leaves
/// the device in the new format. It seeds the same seal until a solve or reset.
struct StarLetter: FileDocument, Sendable {
    static let readableContentTypes: [UTType] = [.plainText]
    static let marks = ["○","△","◇","☆"]
    static let names = ["Circle","Triangle","Diamond","Star"]
    static let pickerTypes: [UTType] = [.data]
    static let limit = 512
    let code: [Int]
    let stamp: String
    var filename: String { "Orbit-\(stamp).txt" }
    var line: String { code.map { Self.marks[$0] }.joined(separator:"   ") }
    var data: Data { Data("ORBIT   /   \(stamp)\n\n\(line)\n".utf8) }

    init(round: UUID) {
        stamp = String(round.uuidString.prefix(6))
        let bytes = round.uuid
        var marks = [0,1,2,3]
        for (i,b) in [bytes.3,bytes.4,bytes.5].enumerated() {
            marks.swapAt(i,i+Int(b)%(4-i))
        }
        code = marks + [marks[Int(bytes.6)%3]]
    }

    init(configuration: ReadConfiguration) throws {
        guard let raw = configuration.file.regularFileContents,
              let parsed = Self.parse(raw) else { throw CocoaError(.fileReadCorruptFile) }
        self = parsed
    }

    private init(stamp: String, code: [Int]) {
        self.stamp = stamp
        self.code = code
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents:data)
    }

    private static func normalized(_ raw: Data) -> String? {
        guard raw.count <= limit, var s = String(data:raw,encoding:.utf8) else { return nil }
        if s.hasPrefix("\u{feff}") { s.removeFirst() }
        return s.replacingOccurrences(of:"\r\n",with:"\n").trimmingCharacters(in:.newlines)
    }

    static func parse(_ raw: Data) -> StarLetter? {
        guard let text = normalized(raw) else { return nil }
        let parts = text.components(separatedBy:"\n\n")
        let prefix = "ORBIT   /   "
        guard parts.count == 2, parts[0].hasPrefix(prefix) else { return nil }
        let stamp = String(parts[0].dropFirst(prefix.count))
        let items = parts[1].components(separatedBy:"   ")
        let code = items.compactMap { marks.firstIndex(of:$0) }
        guard stamp.count == 6, stamp.allSatisfy({ $0.isHexDigit }),
              items.count == 5, code.count == 5 else { return nil }
        return StarLetter(stamp:stamp,code:code)
    }

    enum Receipt: Equatable { case matched, different, unreadable }

    func check(_ raw: Data) -> Receipt {
        if let parsed = Self.parse(raw) {
            return parsed.stamp == stamp && parsed.code == code ? .matched : .different
        }
        // Pre-update files only contained this signature and a transient
        // round ID. That ID was never saved, so recognize the exact legacy shape.
        let legacy = "✧  ◇  ✧\n"
        guard let text = Self.normalized(raw), text.hasPrefix(legacy) else { return .different }
        let tail = String(text.dropFirst(legacy.count))
        return tail.count == 36 && UUID(uuidString:tail) != nil ? .matched : .different
    }

    /// File providers can hand us a generic data type or an extensionless URL.
    /// Coordinate the explicitly selected file, only reading a bounded prefix.
    func read(_ url: URL) -> Receipt {
        guard url.isFileURL else { return .unreadable }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        var outcome = Receipt.unreadable
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt:url,options:[],error:&error) { local in
            guard let info = try? local.resourceValues(forKeys:[.isRegularFileKey,.fileSizeKey]),
                  info.isRegularFile == true else { return }
            if let bytes = info.fileSize, bytes > Self.limit { outcome = .different; return }
            guard let handle = try? FileHandle(forReadingFrom:local) else { return }
            defer { try? handle.close() }
            guard let bytes = try? handle.read(upToCount:Self.limit+1) else { return }
            outcome = check(bytes)
        }
        return error == nil ? outcome : .unreadable
    }
}

struct SealInput {
    private(set) var sequence: [Int] = []
    mutating func enter(_ mark: Int, letter: StarLetter) -> Bool? {
        guard StarLetter.marks.indices.contains(mark) else { return nil }
        if sequence.count == letter.code.count { sequence.removeAll(keepingCapacity:true) }
        sequence.append(mark)
        guard sequence.count == letter.code.count else { return nil }
        return sequence == letter.code
    }
}

struct LetterView: View {
    let engine: PuzzleEngine
    var previewOpen = false
    @State private var save = false
    @State private var open = false
    @State private var reading = false
    @GestureState private var peeking = false
    @State private var busy = false
    @State private var input = SealInput()
    @State private var notice: String?
    @Environment(\.accessibilityReduceMotion) private var reduced
    private var letter: StarLetter { engine.letter }
    private var revealed: Bool { previewOpen || reading || peeking }
    private var color: Color { OrbitPalette.solarAmber }

    var body: some View {
        let round = engine.roundID
        let ticket = letter
        VStack(spacing:16) {
            envelope
            answer
            HStack(spacing:32) {
                Button { save = true } label: {
                    Image(systemName:engine.outside.seen ? "checkmark.circle" : "square.and.arrow.down")
                        .frame(width:54,height:52)
                }.accessibilityLabel("Save letter to Files")
                Button { open = true } label: {
                    Image(systemName:"folder").frame(width:54,height:52)
                }.accessibilityLabel("Select saved letter")
            }
            .font(.system(size:23,weight:.light))
            .disabled(busy)
            .overlay { if busy { ProgressView() } }
            if let notice {
                Text(notice).font(.footnote).foregroundStyle(.white.opacity(0.86))
                    .multilineTextAlignment(.center).padding(.horizontal,18)
            }
        }
        .fileExporter(isPresented:$save,document:ticket,contentType:.plainText,defaultFilename:ticket.filename) { result in
            guard active(round) else { return }
            switch result {
            case .success:
                notice = nil
                engine.outside.seen = true
                engine.markAlignment()
            case .failure(let error): failed(error)
            }
        }
        .fileImporter(isPresented:$open,allowedContentTypes:StarLetter.pickerTypes) { result in
            guard active(round) else { return }
            switch result {
            case .failure(let error): failed(error)
            case .success(let url):
                busy = true
                Task { @MainActor in
                    let result = await Task.detached(priority:.userInitiated) { ticket.read(url) }.value
                    guard active(round) else { return }
                    busy = false
                    switch result {
                    case .matched:
                        notice = nil
                        engine.outside.done = true
                    case .different:
                        notice = "Try \(ticket.filename) or hold the seal."
                    case .unreadable:
                        notice = "Couldn’t read that file. Hold the seal to peek."
                    }
                }
            }
        }
    }

    private func active(_ round: UUID) -> Bool {
        engine.roundID == round && engine.activePuzzleID == "fold" && !engine.isSolved && !engine.outside.done
    }

    private func failed(_ error: Error) {
        guard (error as NSError).code != NSUserCancelledError else { return }
        notice = "Files unavailable. Hold the seal to peek."
    }

    private var envelope: some View {
        ZStack(alignment:.bottom) {
            RoundedRectangle(cornerRadius:9)
                .fill(Color(white:0.08))
                .overlay(RoundedRectangle(cornerRadius:9).stroke(color.opacity(0.7)))
                .frame(width:202,height:115)
                .overlay(alignment:.top) {
                    Text(letter.line).font(.system(size:23,weight:.medium))
                        .foregroundStyle(.white).padding(.top,15)
                }
                .offset(y:revealed ? -77 : -9)
                .accessibilityHidden(true)
            Canvas { ctx,size in
                let d = Ink(ctx:ctx,color:color).at(size.width/2,size.height/2)
                d.box(0,0,222,132,12,.black,1)
                d.box(0,0,222,132,12,color,0.07)
                d.line([-104,61,-30,-3,30,-3,104,61],color.opacity(0.5))
                d.line([-106,-61,0,14,106,-61],color,1.6,fill:0.09)
                d.light(0,9,21)
                d.oval(0,9,26,26,.white.opacity(0.65))
                d.line([-7,10,0,3,7,10],.black,2.4)
                d.line([-7,16,0,9,7,16],.black,2.4)
            }.frame(width:228,height:140)
        }
        .frame(height:220,alignment:.bottom)
        .contentShape(Rectangle())
        .animation(reduced ? nil : .spring(response:0.35,dampingFraction:0.8),value:revealed)
        .gesture(DragGesture(minimumDistance:12)
            .updating($peeking) { value,shown,_ in shown = value.translation.height < -18 })
        .simultaneousGesture(
            LongPressGesture(minimumDuration:0.42).onEnded { _ in
                reading.toggle()
                notice = nil
                engine.markAlignment()
            }.exclusively(before:TapGesture().onEnded {
                if reading { reading = false } else if !busy { open = true }
            })
        )
        .accessibilityElement(children:.ignore)
        .accessibilityLabel("Wax seal")
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(revealed ? letter.code.map { StarLetter.names[$0] }.joined(separator:", ") : "Closed")
        .accessibilityAction { reading.toggle() }
        .accessibilityHint("Read the shapes, then enter them in order")
    }

    private var answer: some View {
        VStack(spacing:8) {
            HStack(spacing:9) {
                ForEach(0..<5,id:\.self) { i in
                    let typed = i<input.sequence.count
                    Text(typed ? StarLetter.marks[input.sequence[i]] : "·")
                        .font(.system(size:20)).frame(width:23,height:28)
                        .foregroundStyle(engine.outside.wrong ? Color.orange : .white)
                }
            }
            HStack(spacing:6) {
                ForEach(0..<4,id:\.self) { i in
                    Button {
                        guard !engine.outside.done && !engine.isSolved else { return }
                        notice = nil
                        reading = false
                        let match = input.enter(i,letter:letter)
                        engine.outside.wrong = match == false
                        if match == true { engine.outside.done = true }
                        if match == nil { engine.markAlignment() }
                    } label: {
                        Text(StarLetter.marks[i]).font(.system(size:27))
                            .frame(width:51,height:52).contentShape(Rectangle())
                    }.accessibilityLabel(StarLetter.names[i])
                }
            }
        }
    }
}
