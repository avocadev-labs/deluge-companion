func runUmpSysExTests() {
    // Payload lengths around the six-byte chunk boundary, plus a real-sized OLED frame.
    for length in [0, 1, 6, 7, 12, 13, 300] {
        let message = [0xF0] + (0..<length).map { UInt8($0 % 128) } + [0xF7]
        var assembler = UmpSysEx.Assembler()
        let words = UmpSysEx.encode(message)
        check(words.count == 2 * max(1, (length + 5) / 6), "\(length) payload bytes → expected packet count")
        check(assembler.feed(words) == [message], "\(length) payload bytes round-trip")
    }

    check(
        UmpSysEx.encode(Config.pingRequest) == [0x3006_0021, 0x7B01_0000],
        "ping encodes as one complete packet of six bytes"
    )

    // A message split across CoreMIDI event packets.
    let long = Config.sysexHeader + [UInt8](repeating: 0x55, count: 20) + [0xF7]
    let words = UmpSysEx.encode(long)
    var assembler = UmpSysEx.Assembler()
    check(assembler.feed(Array(words[..<4])).isEmpty, "a partial message completes nothing")
    check(assembler.feed(Array(words[4...])) == [long], "the rest completes the message")

    // Channel voice (type 0x2, one word) interleaved with SysEx is skipped.
    var mixed = UmpSysEx.Assembler()
    let noteOn: UInt32 = 0x2090_3C64
    check(mixed.feed([noteOn] + UmpSysEx.encode(Config.pongReply)) == [Config.pongReply], "skips non-SysEx")

    // Joining mid-message: chunks before the next start are dropped.
    var late = UmpSysEx.Assembler()
    check(late.feed(Array(words[2...])).isEmpty, "a message joined late is dropped")
    check(
        late.feed(UmpSysEx.encode(Config.pongReply)) == [Config.pongReply], "the next message still arrives")
}
