/// SysEx over Universal MIDI Packets (MIDI 1.0 protocol, 64-bit "Data" messages, type 0x3).
/// CoreMIDI's non-deprecated APIs only carry UMP, so whole SysEx messages are split into
/// six-byte chunks on send and reassembled on receive.
enum UmpSysEx {
    private enum Status: UInt32 {
        case complete = 0
        case start = 1
        case middle = 2
        case end = 3
    }

    private static let dataMessageType: UInt32 = 0x3
    private static let bytesPerPacket = 6

    /// Splits one SysEx message into UMP words.
    /// - Parameter message: bytes from `F0` to `F7`; the framing bytes are optional.
    /// - Returns: two words per chunk, group 0.
    static func encode(_ message: [UInt8]) -> [UInt32] {
        var payload = message[...]
        if payload.first == 0xF0 { payload = payload.dropFirst() }
        if payload.last == 0xF7 { payload = payload.dropLast() }

        let chunkStarts = Array(stride(from: payload.startIndex, to: payload.endIndex, by: bytesPerPacket))
        guard !chunkStarts.isEmpty else { return packet(.complete, []) }
        return chunkStarts.enumerated().flatMap { index, start in
            let chunk = Array(payload[start..<min(start + bytesPerPacket, payload.endIndex)])
            let isFirst = index == 0
            let isLast = index == chunkStarts.count - 1
            let status: Status = isFirst && isLast ? .complete : isFirst ? .start : isLast ? .end : .middle
            return packet(status, chunk)
        }
    }

    private static func packet(_ status: Status, _ bytes: [UInt8]) -> [UInt32] {
        let padded = bytes + [UInt8](repeating: 0, count: bytesPerPacket - bytes.count)
        let word0 =
            dataMessageType << 28 | status.rawValue << 20 | UInt32(bytes.count) << 16
            | UInt32(padded[0]) << 8 | UInt32(padded[1])
        let word1 = padded[2...].reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
        return [word0, word1]
    }

    /// Rebuilds complete SysEx messages from a stream of UMP words.
    struct Assembler {
        private var buffer: [UInt8]?

        /// Consumes UMP words; non-SysEx messages are skipped.
        /// - Parameter words: whole UMP messages, as delivered in one CoreMIDI event packet.
        /// - Returns: every message completed by these words, framed `F0 … F7`.
        mutating func feed(_ words: [UInt32]) -> [[UInt8]] {
            var completed: [[UInt8]] = []
            var index = 0
            while index < words.count {
                let word0 = words[index]
                let size = UmpSysEx.wordCount(messageType: word0 >> 28)
                defer { index += size }
                guard word0 >> 28 == dataMessageType, index + 1 < words.count,
                    let status = Status(rawValue: (word0 >> 20) & 0xF)
                else { continue }

                let all =
                    [UInt8(truncatingIfNeeded: word0 >> 8), UInt8(truncatingIfNeeded: word0)]
                    + (0..<4).map { UInt8(truncatingIfNeeded: words[index + 1] >> (24 - 8 * $0)) }
                let bytes = all.prefix(min(Int((word0 >> 16) & 0xF), bytesPerPacket))

                if status == .complete || status == .start { buffer = [0xF0] }
                // A middle or end chunk without a start belongs to a message we joined late.
                guard buffer != nil else { continue }
                buffer?.append(contentsOf: bytes)
                if status == .complete || status == .end, let message = buffer {
                    completed.append(message + [0xF7])
                    buffer = nil
                }
            }
            return completed
        }
    }

    /// UMP message length in 32-bit words, by message type (UMP spec table 4).
    private static func wordCount(messageType: UInt32) -> Int {
        switch messageType {
        case 0x0, 0x1, 0x2, 0x6, 0x7: return 1
        case 0x3, 0x4, 0x8, 0x9, 0xA: return 2
        case 0xB, 0xC: return 3
        default: return 4
        }
    }
}
