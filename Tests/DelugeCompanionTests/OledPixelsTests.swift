func runOledPixelsTests() {
    let width = Config.oledWidth
    var image = [UInt8](repeating: 0, count: Config.oledFramebufferBytes)
    image[0] = 1 << 4  // row 4: hidden
    image[1] = 1 << 5  // row 5: first visible row, column 1
    image[5 * width + 127] = 1 << 7  // row 47: last row, last column

    let pixels = OledPixels.visible(image)
    check(pixels.count == width * Config.oledVisibleRows, "visible area is 128 × 43")
    check(pixels[0] == 0, "hidden row 4 is not shown")
    check(pixels[1] == 255, "row 5 becomes the first visible row")
    check(pixels[pixels.count - 1] == 255, "row 47 column 127 is the last pixel")
    check(pixels.filter { $0 != 0 }.count == 2, "nothing else lights up")

    if let raw = fixture("oled_full_raw"), let update = try? OledMessage.parse(raw) {
        check(OledPixels.visible(update.bytes).contains(255), "the recorded screen has visible pixels")
    }
}
