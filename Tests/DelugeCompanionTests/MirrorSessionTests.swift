import Foundation

func runMirrorSessionTests() {
    var sent: [[UInt8]] = []
    let session = MirrorSession { sent.append($0) }
    var frames = 0
    session.onFrame = { _ in frames += 1 }

    try? session.start()
    session.stop()
    check(sent == [Config.oledStreamForceRequest], "start asks for a forced full delta")
    session.keepAlive()
    check(sent.last == Config.oledStreamRequest, "keep-alive renews the stream without forcing")

    check(session.image.allSatisfy { $0 == 0 }, "framebuffer starts dark")
    check(!session.receive(Config.pongReply), "non-OLED SysEx is ignored")

    guard let raw = fixture("oled_full_raw"), let delta = fixture("oled_delta_part_same") else { return }
    check(session.receive(delta), "a delta is applied")
    check(session.image[0..<80].allSatisfy { $0 == 0 }, "a delta changes only its own range")
    check(session.receive(raw), "a full frame is applied")
    check(session.image == (try? OledMessage.parse(raw))?.bytes, "full frame replaces the framebuffer")
    check(frames == 2, "each applied update reports one frame")

    // A full frame followed by a delta for the same image leaves the framebuffer unchanged.
    let before = session.image
    session.receive(delta)
    check(session.image == before, "a delta of identical content is idempotent")
}

func fixture(_ name: String) -> [UInt8]? {
    let path = "Tests/DelugeCompanionTests/Fixtures/\(name).syx"
    guard let data = FileManager.default.contents(atPath: path) else {
        check(false, "missing fixture \(path)")
        return nil
    }
    return [UInt8](data)
}
