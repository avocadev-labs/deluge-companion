/// A decoded OLED message: new bytes for one range of the 768-byte framebuffer.
struct OledUpdate: Equatable {
    /// Byte offset into the framebuffer.
    let offset: Int
    let bytes: [UInt8]

    /// Copies the update into a framebuffer.
    /// - Parameter image: a framebuffer of `Config.oledFramebufferBytes` bytes.
    func apply(to image: inout [UInt8]) {
        image.replaceSubrange(offset..<(offset + bytes.count), with: bytes)
    }
}

/// Parser for the firmware's OLED message `F0 00 21 7B 01 02 40 <mode> … F7`
/// (`sendOLEDData` / `sendOLEDDataDelta` in the fork's `src/deluge/hid/hid_sysex.cpp`).
enum OledMessage {
    enum ParseError: Error, Equatable {
        case notOledMessage
        case unknownMode(UInt8)
        case decode(SevenBit.DecodeError)
        /// The decoded size does not match what the header promises.
        case wrongLength(expected: Int, actual: Int)
        case outOfBounds
    }

    private enum Mode: UInt8 {
        case fullRaw = 0
        case fullRLE = 1
        case delta = 2
    }

    private static let prefix = Config.sysexHeader + [Config.displayCommand, Config.oledMessageID]

    /// Parses one complete SysEx message.
    /// - Parameter message: the bytes from `F0` to `F7` inclusive.
    /// - Returns: the framebuffer range it updates (the whole image for full frames).
    /// - Throws: `ParseError` for anything that is not a well-formed OLED message.
    static func parse(_ message: [UInt8]) throws -> OledUpdate {
        guard message.count > prefix.count + 2, message.starts(with: prefix), message.last == 0xF7
        else { throw ParseError.notOledMessage }
        let modeByte = message[prefix.count]
        guard let mode = Mode(rawValue: modeByte) else { throw ParseError.unknownMode(modeByte) }
        let body = message[(prefix.count + 1)..<(message.count - 1)]

        switch mode {
        case .fullRaw, .fullRLE:
            // The first body byte is a reserved delta start, always 0 for full frames.
            let data = body.dropFirst()
            let bytes = try mode == .fullRaw ? SevenBit.unpack(data) : decodeRLE(data)
            try expect(bytes.count, Config.oledFramebufferBytes)
            return OledUpdate(offset: 0, bytes: bytes)
        case .delta:
            guard body.count >= 2 else { throw ParseError.notOledMessage }
            let start = Int(body[body.startIndex]) * Config.oledDeltaBlockBytes
            let length = Int(body[body.startIndex + 1]) * Config.oledDeltaBlockBytes
            guard start + length <= Config.oledFramebufferBytes else { throw ParseError.outOfBounds }
            let bytes = try decodeRLE(body.dropFirst(2))
            try expect(bytes.count, length)
            return OledUpdate(offset: start, bytes: bytes)
        }
    }

    private static func decodeRLE(_ data: ArraySlice<UInt8>) throws -> [UInt8] {
        do {
            return try SevenBit.unpackRLE(data)
        } catch let error as SevenBit.DecodeError {
            throw ParseError.decode(error)
        }
    }

    private static func expect(_ actual: Int, _ expected: Int) throws {
        guard actual == expected else { throw ParseError.wrongLength(expected: expected, actual: actual) }
    }
}
