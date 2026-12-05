func runSevenBitTests() {
    // High bit 0 restores the first byte's top bit; a short group yields fewer bytes.
    check(SevenBit.unpack([0x01, 0x7F, 0x01]) == [0xFF, 0x01], "7-bit unpack restores high bits")
    check(SevenBit.unpack([]) == [], "7-bit unpack of nothing is empty")

    // Dense run of 2 (header 0..3) with the second byte's high bit set.
    check((try? SevenBit.unpackRLE([0x02, 0x11, 0x22])) == [0x11, 0xA2], "RLE dense run of 2")
    // Dense run of 5 (header 28 + high bits).
    check(
        (try? SevenBit.unpackRLE([28, 1, 2, 3, 4, 5])) == [1, 2, 3, 4, 5],
        "RLE dense run of 5"
    )
    // Short repeat: 64 + (3 << 1) + high bit → three 0x80 bytes.
    check((try? SevenBit.unpackRLE([71, 0x00])) == [0x80, 0x80, 0x80], "RLE short repeat")
    // Long repeat: run 31 + extension 10 = 41 bytes.
    check(
        (try? SevenBit.unpackRLE([126, 10, 0x55])) == [UInt8](repeating: 0x55, count: 41),
        "RLE long repeat uses the extension byte"
    )

    check(throwsError(.badToken(60)) { try SevenBit.unpackRLE([60, 0, 0, 0, 0, 0]) }, "RLE rejects 60...63")
    check(throwsError(.truncated) { try SevenBit.unpackRLE([28, 1, 2]) }, "RLE rejects a cut dense run")
    check(throwsError(.truncated) { try SevenBit.unpackRLE([126, 10]) }, "RLE rejects a cut long repeat")
}

private func throwsError(_ expected: SevenBit.DecodeError, _ body: () throws -> [UInt8]) -> Bool {
    do {
        _ = try body()
        return false
    } catch {
        return error as? SevenBit.DecodeError == expected
    }
}
