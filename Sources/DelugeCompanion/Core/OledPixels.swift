/// Converts the OLED framebuffer to the pixels the physical panel shows.
enum OledPixels {
    /// One byte per visible pixel, row-major, 0 = off and 255 = on.
    /// - Parameter image: the 768-byte framebuffer (pages of 8 rows, bit 0 = top row).
    /// - Returns: `Config.oledWidth × Config.oledVisibleRows` bytes; the hidden top rows are dropped.
    static func visible(_ image: [UInt8]) -> [UInt8] {
        (Config.oledHiddenTopRows..<Config.oledHeight).flatMap { row -> [UInt8] in
            let page = (row / 8) * Config.oledWidth
            let mask = UInt8(1) << (row % 8)
            return (0..<Config.oledWidth).map { column in image[page + column] & mask == 0 ? 0 : 255 }
        }
    }
}
