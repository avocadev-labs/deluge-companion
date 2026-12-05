/// Protocol and display constants shared by Core and UI.
enum Config {
    /// Deluge SysEx prefix: F0 + Synthstrom manufacturer ID (00 21 7B) + device byte 01.
    static let sysexHeader: [UInt8] = [0xF0, 0x00, 0x21, 0x7B, 0x01]
    /// CoreMIDI names the Deluge's ports "Deluge Port 1" to "Deluge Port 3".
    static let delugePortNamePrefix = "Deluge"
    static let pingRequest = sysexHeader + [0x00, 0x00, 0xF7]
    static let pongReply = sysexHeader + [0x7F, 0x00, 0xF7]
    /// How long to wait for a pong before calling the port silent.
    static let pingTimeoutSeconds = 1.0
    /// The status badge counts OLED updates over this window.
    static let frameRateWindowSeconds = 1.0
    /// Command byte after the header for display requests and replies.
    static let displayCommand: UInt8 = 0x02
    /// Reply ID for OLED framebuffer messages.
    static let oledMessageID: UInt8 = 0x40
    /// Starts the OLED delta stream with the whole screen as the first delta.
    static let oledStreamForceRequest = sysexHeader + [displayCommand, 0x00, 0x03, 0xF7]
    /// Renews the delta stream; the firmware stops sending 2 s after the last request.
    static let oledStreamRequest = sysexHeader + [displayCommand, 0x00, 0x02, 0xF7]
    static let oledKeepAliveSeconds = 1.0
    /// Delta messages address the framebuffer in blocks of this many bytes.
    static let oledDeltaBlockBytes = 8

    static let oledWidth = 128
    static let oledHeight = 48
    /// The framebuffer is 48 rows tall but the physical panel shows only the bottom 43.
    static let oledHiddenTopRows = 5

    static var oledVisibleRows: Int { oledHeight - oledHiddenTopRows }
    /// One bit per pixel, packed in 8-row pages.
    static var oledFramebufferBytes: Int { oledWidth * oledHeight / 8 }
}
