/// Decoders for the Deluge's 7-bit SysEx packings, ported from the firmware fork's
/// `src/deluge/util/pack.c` (`unpack_7bit_to_8bit`, `unpack_7to8_rle`).
enum SevenBit {
    enum DecodeError: Error, Equatable {
        /// A dense-run header byte in 60...63, which the encoder never produces.
        case badToken(UInt8)
        /// The data ends inside a token.
        case truncated
    }

    /// Unpacks groups of one high-bit byte followed by up to seven 7-bit bytes.
    /// - Parameter packed: the packed payload, without SysEx framing.
    /// - Returns: the 8-bit bytes; a short final group yields fewer than seven bytes.
    static func unpack(_ packed: ArraySlice<UInt8>) -> [UInt8] {
        var out: [UInt8] = []
        out.reserveCapacity(packed.count * 7 / 8)
        var index = packed.startIndex
        while index < packed.endIndex {
            let highBits = packed[index]
            let groupEnd = min(index + 8, packed.endIndex)
            for (bit, byte) in packed[(index + 1)..<groupEnd].enumerated() {
                out.append(byte | ((highBits >> bit) & 1 == 1 ? 0x80 : 0))
            }
            index = groupEnd
        }
        return out
    }

    /// Unpacks the run-length format: dense runs of 2–5 literal bytes and repeated runs.
    /// - Parameter packed: the packed payload, without SysEx framing.
    /// - Returns: the 8-bit bytes.
    /// - Throws: `DecodeError` when a token is malformed or cut short.
    static func unpackRLE(_ packed: ArraySlice<UInt8>) throws -> [UInt8] {
        var out: [UInt8] = []
        var index = packed.startIndex
        // Like the C decoder: a lone trailing byte cannot start a token and is ignored.
        while index + 1 < packed.endIndex {
            let first = packed[index]
            index += 1
            if first < 64 {
                let (size, offset) = try denseRun(first)
                guard index + size <= packed.endIndex else { throw DecodeError.truncated }
                let highBits = first - offset
                for (bit, byte) in packed[index..<(index + size)].enumerated() {
                    out.append(byte | ((highBits >> bit) & 1 == 1 ? 0x80 : 0))
                }
                index += size
            } else {
                let token = Int(first - 64)
                var runLength = token >> 1
                if runLength == 31 {
                    guard index < packed.endIndex else { throw DecodeError.truncated }
                    runLength += Int(packed[index])
                    index += 1
                }
                guard index < packed.endIndex else { throw DecodeError.truncated }
                let value = packed[index] | (token & 1 == 1 ? 0x80 : 0)
                index += 1
                out.append(contentsOf: repeatElement(value, count: runLength))
            }
        }
        return out
    }

    /// Size and header offset of a dense run, from its header byte.
    private static func denseRun(_ first: UInt8) throws -> (size: Int, offset: UInt8) {
        switch first {
        case 0..<4: return (2, 0)
        case 4..<12: return (3, 4)
        case 12..<28: return (4, 12)
        case 28..<60: return (5, 28)
        default: throw DecodeError.badToken(first)
        }
    }
}
