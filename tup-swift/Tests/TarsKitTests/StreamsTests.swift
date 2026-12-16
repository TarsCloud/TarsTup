import XCTest
import TarsKit

final class StreamsTests: XCTestCase {
    func testMissingAndUnknownTags() throws {
        let stream = TarsInputStream(Data([0x06, 1, 65, 0x2c, 0xf0, 255, 127]))
        let missing: Int32? = try stream.readOptional(tag: 1)
        XCTAssertNil(missing)
        XCTAssertEqual(try stream.read(tag: 2) as Int32, 0)
        XCTAssertEqual(try stream.read(tag: 255) as Int64, 127)
        XCTAssertThrowsError(try stream.read(tag: 255) as Int32)
    }

    func testInvalidInput() {
        for bytes: [UInt8] in [[0xf0], [2, 0]] {
            XCTAssertThrowsError(try TarsInputStream(Data(bytes)).readOptional(tag: 0) as Int32?)
        }
        for bytes: [UInt8] in [[13, 0, 0, 2, 1], [13, 1, 12]] {
            XCTAssertThrowsError(try TarsInputStream(Data(bytes)).readOptional(tag: 0) as Data?)
        }
        for bytes: [UInt8] in [[6, 2, 65], [6, 1, 255], [7, 255, 255, 255, 255]] {
            XCTAssertThrowsError(try TarsInputStream(Data(bytes)).readOptional(tag: 0) as String?)
        }
        XCTAssertThrowsError(try TarsInputStream(Data([0, 255])).read(tag: 0) as UInt8)
        XCTAssertThrowsError(try TarsInputStream(Data([1, 1, 0])).read(tag: 0) as UInt8)
        XCTAssertThrowsError(try TarsOutputStream().write(UInt64.max, tag: 0))
    }

    func testLengthsAndBits() throws {
        let os = TarsOutputStream()
        let short = String(repeating: "a", count: 255)
        let long = String(repeating: "é", count: 128)
        try os.write(short, tag: 0)
        try os.write(long, tag: 1)
        try os.write(Data(), tag: 2)
        try os.write(Float(bitPattern: 0x80000000), tag: 3)
        XCTAssertEqual(Array(os.data.prefix(2)), [6, 255])
        XCTAssertEqual(Array(os.data[257..<262]), [0x17, 0, 0, 1, 0])
        let stream = TarsInputStream(os.data)
        XCTAssertEqual(try stream.read(tag: 0), short)
        XCTAssertEqual(try stream.read(tag: 1), long)
        XCTAssertEqual(try stream.read(tag: 2), Data())
        XCTAssertEqual((try stream.read(tag: 3) as Float).bitPattern, 0x80000000)
    }
}
