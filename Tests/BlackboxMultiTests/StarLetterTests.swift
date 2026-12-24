import XCTest
import UniformTypeIdentifiers
@testable import BlackboxMulti

final class StarLetterTests: XCTestCase {
    func testCanSelectPlainTextAndGenericFilesAndReadWithoutExtension() throws {
        XCTAssertTrue(StarLetter.pickerTypes.contains { UTType.plainText.conforms(to:$0) })
        XCTAssertTrue(StarLetter.pickerTypes.contains(.data))
        let letter = StarLetter(round:UUID())
        XCTAssertTrue(letter.filename.hasSuffix(".txt"))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        defer { try? FileManager.default.removeItem(at:directory) }
        let local = directory.appendingPathComponent("renamed")
        try letter.data.write(to:local)
        XCTAssertEqual(letter.read(local),.matched)
        try Data(repeating:0,count:StarLetter.limit+1).write(to:local)
        XCTAssertEqual(letter.read(local),.different)
        try FileManager.default.removeItem(at:local)
        XCTAssertEqual(letter.read(local),.unreadable)
    }

    func testLetterFormatsAndWrongFiles() {
        let id = UUID()
        let letter = StarLetter(round:id)
        XCTAssertEqual(StarLetter.parse(letter.data)?.code,letter.code)
        let crlf = String(decoding:letter.data,as:UTF8.self).replacingOccurrences(of:"\n",with:"\r\n")
        XCTAssertEqual(letter.check(Data(("\u{feff}"+crlf).utf8)),.matched)
        XCTAssertEqual(letter.check(Data(("✧  ◇  ✧\n"+id.uuidString).utf8)),.matched)
        XCTAssertEqual(letter.check(Data("✧  ◇  ✧\nnot a letter".utf8)),.different)
        XCTAssertEqual(letter.check(Data("other".utf8)),.different)
        XCTAssertEqual(letter.check(letter.data + Data([0xFF])),.different)
    }

    func testSealCanRetryAfterWrongSequenceWithoutOpeningFiles() {
        var input = SealInput()
        let letter = StarLetter(round:UUID())
        XCTAssertEqual(Set(letter.code),Set(0..<4))
        XCTAssertNil(input.enter(4,letter:letter))
        for _ in 0..<4 { XCTAssertNil(input.enter(0,letter:letter)) }
        XCTAssertEqual(input.enter(0,letter:letter),false)
        for mark in letter.code.dropLast() { XCTAssertNil(input.enter(mark,letter:letter)) }
        XCTAssertEqual(input.enter(letter.code[4],letter:letter),true)
    }

    @MainActor func testFileSurvivesReentryAndRestartUntilSolvedOrReset() throws {
        let name = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName:name))
        defer { defaults.removePersistentDomain(forName:name) }
        let first = try XCTUnwrap(UUID(uuidString:"11111111-1111-1111-1111-111111111111"))
        let second = try XCTUnwrap(UUID(uuidString:"22222222-2222-2222-2222-222222222222"))
        let engine = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        engine.enterPuzzle("fold",round:first)
        let saved = engine.letter.data
        engine.exitPuzzle()
        engine.enterPuzzle("fold",round:second)
        XCTAssertEqual(engine.letter.check(saved),.matched)
        engine.exitPuzzle()
        let resumed = PuzzleEngine(userDefaults:defaults,startHardwareLoop:false)
        resumed.enterPuzzle("fold",round:second)
        XCTAssertEqual(resumed.letter.check(saved),.matched)
        resumed.outside.done = true
        resumed.tick(deltaTime:0.1)
        XCTAssertTrue(resumed.solvedIDs.contains("fold"))
        resumed.exitPuzzle()
        resumed.enterPuzzle("fold",round:second)
        XCTAssertEqual(resumed.letter.check(saved),.different)
        resumed.resetSolvedProgress()
        resumed.enterPuzzle("fold",round:first)
        XCTAssertEqual(resumed.letter.data,saved)
    }
}
