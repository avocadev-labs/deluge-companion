import Foundation

/// Keeps a framebuffer in sync with the Deluge's OLED through the firmware's delta stream.
/// The firmware streams for 2 s after each request, so a timer renews the request.
/// Used from the main thread only.
final class MirrorSession {
    /// The current 128×48 framebuffer: 6 pages of 128 bytes, bit 0 = top row of a page.
    private(set) var image = [UInt8](repeating: 0, count: Config.oledFramebufferBytes)
    /// Called after each update has been applied.
    var onFrame: (([UInt8]) -> Void)?

    private let send: ([UInt8]) throws -> Void
    private var keepAliveTimer: Timer?

    /// - Parameter send: delivers one SysEx message to the Deluge.
    init(send: @escaping ([UInt8]) throws -> Void) {
        self.send = send
    }

    deinit {
        keepAliveTimer?.invalidate()
    }

    /// Requests a full image, then keeps the delta stream alive until `stop()`.
    func start() throws {
        try send(Config.oledStreamForceRequest)
        keepAliveTimer?.invalidate()
        keepAliveTimer = Timer.scheduledTimer(withTimeInterval: Config.oledKeepAliveSeconds, repeats: true) {
            [weak self] _ in self?.keepAlive()
        }
    }

    /// Stops renewing the stream; the Deluge stops sending within 2 s.
    func stop() {
        keepAliveTimer?.invalidate()
        keepAliveTimer = nil
    }

    /// Renews the stream; changed screen regions follow as delta messages.
    func keepAlive() {
        try? send(Config.oledStreamRequest)
    }

    /// Applies an incoming SysEx message if it is an OLED update; ignores anything else.
    /// - Returns: whether the framebuffer changed.
    @discardableResult
    func receive(_ message: [UInt8]) -> Bool {
        guard let update = try? OledMessage.parse(message) else { return false }
        update.apply(to: &image)
        onFrame?(image)
        return true
    }
}
