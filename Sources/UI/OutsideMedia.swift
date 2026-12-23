import SwiftUI
import PhotosUI
import CoreImage
import UniformTypeIdentifiers
import ImageIO

struct StarLetter: FileDocument {
    static let readableContentTypes: [UTType] = [.plainText]
    let data: Data
    init(round: UUID) { data = Data(("✧  ◇  ✧\n" + round.uuidString).utf8) }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents:data)
    }
}

struct LetterView: View {
    let engine: PuzzleEngine
    @State private var save = false
    @State private var open = false
    var body: some View {
        let round = engine.roundID
        let letter = StarLetter(round:round)
        VStack(spacing:32) {
            Button { save = true } label: {
                Image(systemName:"folder.badge.plus").font(.system(size:40,weight:.thin))
            }.accessibilityLabel("Save letter")
            Image(systemName:engine.outside.seen ? "arrow.down" : "ellipsis")
            Button { open = true } label: {
                Image(systemName:engine.outside.wrong ? "envelope.badge" : "envelope.open")
                    .font(.system(size:80,weight:.ultraLight))
            }.accessibilityLabel("Open letter")
        }
        .fileExporter(isPresented:$save,document:letter,contentType:.plainText,defaultFilename:"Orbit-\(round.uuidString.prefix(4))") { result in
            guard engine.roundID == round else { return }
            if case .success = result { engine.outside.seen = true }
        }
        .fileImporter(isPresented:$open,allowedContentTypes:[.plainText]) { result in
            guard engine.roundID == round, let url = try? result.get() else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            guard let file = try? FileHandle(forReadingFrom:url) else { engine.outside.wrong = true; return }
            defer { try? file.close() }
            let matches = (try? file.read(upToCount:letter.data.count+1)) == letter.data
            engine.outside.done = matches
            engine.outside.wrong = !matches
        }
    }
}

enum PrintReader {
    static func stamp(_ round: UUID) -> UIImage? {
        guard let filter = CIFilter(name:"CIQRCodeGenerator") else { return nil }
        filter.setValue(Data(round.uuidString.utf8),forKey:"inputMessage")
        guard let image = filter.outputImage, let cg = CIContext().createCGImage(image,from:image.extent) else { return nil }
        return UIImage(cgImage:cg)
    }

    static func accepts(_ data: Data, id: String, round: UUID, step: Int) -> Bool {
        guard let source = CGImageSourceCreateWithData(data as CFData,nil) else { return false }
        let opts: [CFString:Any] = [kCGImageSourceCreateThumbnailFromImageAlways:true,
                                   kCGImageSourceCreateThumbnailWithTransform:true,
                                   kCGImageSourceThumbnailMaxPixelSize:id == "shutter" ? 1600 : 96]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source,0,opts as CFDictionary) else { return false }
        if id == "shutter" {
            let reader = CIDetector(ofType:CIDetectorTypeQRCode,context:nil,options:[CIDetectorAccuracy:CIDetectorAccuracyHigh])
            let codes = reader?.features(in:CIImage(cgImage:image)) as? [CIQRCodeFeature]
            return codes?.contains { $0.messageString == round.uuidString } == true
        }
        let side = 64
        var pixels = [UInt8](repeating:0,count:side*side*4)
        let drawn = pixels.withUnsafeMutableBytes { bytes -> Bool in
            guard let ctx = CGContext(data:bytes.baseAddress,width:side,height:side,bitsPerComponent:8,
                bytesPerRow:side*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.draw(image,in:CGRect(x:0,y:0,width:side,height:side))
            return true
        }
        guard drawn else { return false }
        var dark = 0, white = 0, red = 0, blue = 0
        for i in stride(from:0,to:pixels.count,by:4) {
            let r = Int(pixels[i]), g = Int(pixels[i+1]), b = Int(pixels[i+2])
            if max(r,g,b)<60 { dark += 1 }
            if min(r,g,b)>200 { white += 1 }
            if r > max(g,b)+35 { red += 1 }
            if b > max(g,r)+35 { blue += 1 }
        }
        if id == "solo-contrast" { return dark > 40 && white > 40 }
        return step == 0 ? red > max(400,blue) : blue > max(400,red)
    }
}

struct PrintView: View {
    let engine: PuzzleEngine
    let id: String
    @State private var item: PhotosPickerItem?
    @State private var stamp: UIImage?
    @State private var busy = false
    var body: some View {
        let round = engine.roundID
        let step = engine.outside.step
        VStack(spacing:30) {
            if id == "shutter" {
                if let stamp {
                    Image(uiImage:stamp).interpolation(.none).resizable().frame(width:164,height:164)
                        .padding(18).background(Color.white)
                }
            } else if id == "spectrum" {
                HStack(spacing:-14) {
                    Circle().fill(Color.red.opacity(step == 0 ? 1 : 0.25))
                    Circle().fill(Color.blue.opacity(step == 1 ? 1 : 0.25))
                }.frame(width:190,height:106)
            } else {
                Circle().fill(Color.white).frame(width:148,height:148)
                    .overlay { Circle().fill(Color.black).offset(x:48) }
                    .overlay { Circle().stroke(Color.white) }
            }
            if id == "shutter" {
                HStack(spacing:10) {
                    Image(systemName:engine.outside.seen ? "checkmark.circle.fill" : "camera.viewfinder")
                    Image(systemName:"arrow.down")
                }.font(.title3)
            }
            PhotosPicker(selection:$item,matching:.images) {
                Image(systemName:engine.outside.wrong ? "arrow.counterclockwise" : "photo")
                    .font(.system(size:32,weight:.light)).frame(width:64,height:56)
            }
            .accessibilityLabel("Choose picture")
            .disabled(busy || (id == "shutter" && !engine.outside.seen))
            if busy { ProgressView() }
        }
        .task(id:round) { if id == "shutter" { stamp = PrintReader.stamp(round) } }
        .task(id:item) {
            guard let item else { return }
            busy = true
            defer { busy = false; self.item = nil }
            guard let data = try? await item.loadTransferable(type:Data.self) else { engine.outside.wrong = true; return }
            let valid = await Task.detached(priority:.userInitiated) {
                PrintReader.accepts(data,id:id,round:round,step:step)
            }.value
            guard !Task.isCancelled, engine.roundID == round, engine.activePuzzleID == id else { return }
            engine.outside.wrong = !valid
            if valid {
                if id == "spectrum" && step == 0 { engine.outside.step = 1 }
                else { engine.outside.done = true }
            }
        }
    }
}
