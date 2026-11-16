/// Protocol and display constants shared by Core and UI.
enum Config {
    /// Deluge SysEx prefix: F0 + Synthstrom manufacturer ID (00 21 7B) + device byte 01.
    static let sysexHeader: [UInt8] = [0xF0, 0x00, 0x21, 0x7B, 0x01]

    static let oledWidth = 128
    static let oledHeight = 48
    /// The framebuffer is 48 rows tall but the physical panel shows only the bottom 43.
    static let oledHiddenTopRows = 5

    static var oledVisibleRows: Int { oledHeight - oledHiddenTopRows }
    /// One bit per pixel, packed in 8-row pages.
    static var oledFramebufferBytes: Int { oledWidth * oledHeight / 8 }
}
