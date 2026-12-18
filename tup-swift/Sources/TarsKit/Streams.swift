import Foundation

public protocol TarsSerializable {
    init()
    func writeTo(_ os: TarsOutputStream) throws
    mutating func readFrom(_ input: TarsInputStream) throws
}

public enum TarsError: Error {
    case missing(UInt8), truncated, overflow, invalidType(UInt8), invalidLength, invalidUTF8
}

private enum Kind: UInt8 {
    case byte, short, int, long, float, double, string1, string4
    case zero = 12, binary = 13
}

public final class TarsOutputStream {
    public private(set) var data = Data()
    public init() {}

    private func head(_ kind: Kind, _ tag: UInt8) {
        data.append((min(tag, 15) << 4) | kind.rawValue)
        if tag >= 15 { data.append(tag) }
    }

    private func put<T: FixedWidthInteger>(_ n: T) {
        withUnsafeBytes(of: n.bigEndian) { data.append(contentsOf: $0) }
    }

    public func write<T: FixedWidthInteger>(_ value: T, tag: UInt8) throws {
        guard let n = Int64(exactly: value) else { throw TarsError.overflow }
        if n == 0 { head(.zero, tag) }
        else if let v = Int8(exactly: n) { head(.byte, tag); put(v) }
        else if let v = Int16(exactly: n) { head(.short, tag); put(v) }
        else if let v = Int32(exactly: n) { head(.int, tag); put(v) }
        else { head(.long, tag); put(n) }
    }

    public func write(_ value: Bool, tag: UInt8) throws {
        try write(value ? 1 : 0, tag: tag)
    }

    public func write(_ value: Float, tag: UInt8) throws {
        head(.float, tag)
        put(value.bitPattern)
    }

    public func write(_ value: Double, tag: UInt8) throws {
        head(.double, tag)
        put(value.bitPattern)
    }

    public func write(_ value: String, tag: UInt8) throws {
        let bytes = value.utf8
        if let n = UInt8(exactly: bytes.count) {
            head(.string1, tag)
            put(n)
        } else {
            guard let n = Int32(exactly: bytes.count) else { throw TarsError.invalidLength }
            head(.string4, tag)
            put(n)
        }
        data.append(contentsOf: bytes)
    }

    public func write(_ value: Data, tag: UInt8) throws {
        guard let n = Int32(exactly: value.count) else { throw TarsError.invalidLength }
        head(.binary, tag)
        head(.byte, 0)
        try write(n, tag: 0)
        data.append(value)
    }
}

// A stream reads fields in ascending tag order. Preserve the next field when
// an optional tag is absent, and skip unknown fields of supported wire types.
public final class TarsInputStream {
    private let bytes: Data
    private var offset: Int

    public init(_ data: Data) {
        bytes = data
        offset = data.startIndex
    }

    private func take(_ count: Int) throws -> Data {
        guard count >= 0 else { throw TarsError.invalidLength }
        guard count <= bytes.endIndex - offset else { throw TarsError.truncated }
        defer { offset += count }
        return bytes[offset..<(offset + count)]
    }

    private func number<T: FixedWidthInteger>(_ type: T.Type) throws -> T {
        try take(MemoryLayout<T>.size).reduce(T.zero) { ($0 << 8) | T(truncatingIfNeeded: $1) }
    }

    private func header() throws -> (UInt8, Kind) {
        let h = try number(UInt8.self)
        guard let kind = Kind(rawValue: h & 15) else { throw TarsError.invalidType(h & 15) }
        let tag = h >> 4
        return (tag == 15 ? try number(UInt8.self) : tag, kind)
    }

    private func integer(_ kind: Kind) throws -> Int64 {
        switch kind {
        case .zero: return 0
        case .byte: return Int64(try number(Int8.self))
        case .short: return Int64(try number(Int16.self))
        case .int: return Int64(try number(Int32.self))
        case .long: return try number(Int64.self)
        default: throw TarsError.invalidType(kind.rawValue)
        }
    }

    private func payload(_ kind: Kind) throws -> Any {
        switch kind {
        case .float: return Float(bitPattern: try number(UInt32.self))
        case .double: return Double(bitPattern: try number(UInt64.self))
        case .string1, .string4:
            let n = kind == .string1 ? Int(try number(UInt8.self)) : Int(try number(Int32.self))
            guard let s = String(data: try take(n), encoding: .utf8) else { throw TarsError.invalidUTF8 }
            return s
        case .binary:
            guard try header() == (0, .byte) else { throw TarsError.invalidType(kind.rawValue) }
            let (tag, size) = try header()
            guard tag == 0, let n = Int32(exactly: try integer(size)) else { throw TarsError.invalidLength }
            return try take(Int(n))
        default: return try integer(kind)
        }
    }

    public func readOptional<T>(tag: UInt8) throws -> T? {
        while offset < bytes.endIndex {
            let start = offset
            let (actual, kind) = try header()
            if actual > tag { offset = start; return nil }
            let value = try payload(kind)
            if actual < tag { continue }
            if let n = value as? Int64 {
                if T.self == Bool.self { return (n != 0) as? T }
                if let type = T.self as? any FixedWidthInteger.Type {
                    guard let result = type.init(exactly: n) as? T else { throw TarsError.overflow }
                    return result
                }
                if kind == .zero && T.self == Float.self { return Float.zero as? T }
                if kind == .zero && T.self == Double.self { return Double.zero as? T }
            }
            guard let result = value as? T else { throw TarsError.invalidType(kind.rawValue) }
            return result
        }
        return nil
    }

    public func read<T>(tag: UInt8) throws -> T {
        guard let value: T = try readOptional(tag: tag) else { throw TarsError.missing(tag) }
        return value
    }
}
