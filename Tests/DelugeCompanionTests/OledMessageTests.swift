import Foundation

// Fixtures: `oled_full_raw`, `oled_full_rle` and `oled_delta_forced` were recorded from the
// Deluge (fw 1.3.0, 2026-11-16) while its screen was animating, so they show different moments.
// `oled_full_rle_same` and `oled_delta_part_same` were packed from the raw frame's image with the
// firmware's own `pack_8to7_rle`, so they must decode to exactly that image.
func runOledMessageTests() {
    guard let raw = parse("oled_full_raw") else { return }
    check(raw.offset == 0 && raw.bytes.count == 768, "raw full frame decodes to 768 bytes")
    check(raw.bytes.contains { $0 != 0 }, "raw full frame has lit pixels")

    check(parse("oled_full_rle_same") == raw, "RLE full frame matches the raw frame byte for byte")

    if let delta = parse("oled_delta_part_same") {
        check(delta.offset == 80 && delta.bytes.count == 160, "delta covers blocks 10..<30")
        var image = [UInt8](repeating: 0, count: 768)
        delta.apply(to: &image)
        check(Array(image[80..<240]) == Array(raw.bytes[80..<240]), "delta applies at its offset")
        check(image[0..<80].allSatisfy { $0 == 0 }, "delta leaves bytes before it untouched")
        check(image[240...].allSatisfy { $0 == 0 }, "delta leaves bytes after it untouched")
    }

    for name in ["oled_full_rle", "oled_delta_forced"] {
        let update = parse(name)
        check(update?.offset == 0 && update?.bytes.count == 768, "\(name) decodes to a whole frame")
    }

    check(rejects(.notOledMessage, [0xF0, 0x7E, 0x7F, 0x06, 0x02, 0xF7]), "rejects non-OLED SysEx")
    check(rejects(.unknownMode(5), Config.sysexHeader + [0x02, 0x40, 0x05, 0x00, 0xF7]), "rejects mode 5")
    check(
        rejects(.outOfBounds, Config.sysexHeader + [0x02, 0x40, 0x02, 90, 10, 0x40, 0x00, 0xF7]),
        "rejects a delta past the framebuffer"
    )
    check(
        rejects(
            .wrongLength(expected: 8, actual: 3),
            Config.sysexHeader + [0x02, 0x40, 0x02, 0, 1, 70, 0x00, 0xF7]
        ),
        "rejects a delta shorter than its header says"
    )
}

private func parse(_ fixture: String) -> OledUpdate? {
    let path = "Tests/DelugeCompanionTests/Fixtures/\(fixture).syx"
    guard let data = FileManager.default.contents(atPath: path) else {
        check(false, "missing fixture \(path)")
        return nil
    }
    do {
        return try OledMessage.parse([UInt8](data))
    } catch {
        check(false, "\(fixture) failed to parse: \(error)")
        return nil
    }
}

private func rejects(_ expected: OledMessage.ParseError, _ message: [UInt8]) -> Bool {
    do {
        _ = try OledMessage.parse(message)
        return false
    } catch {
        return error as? OledMessage.ParseError == expected
    }
}
