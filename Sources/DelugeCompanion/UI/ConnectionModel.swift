import CoreGraphics
import Foundation

/// Finds the Deluge, checks that it answers a ping, mirrors its OLED, and follows USB
/// plug/unplug. Drives the window and the status badge. Used from the main thread only.
final class ConnectionModel: ObservableObject {
    @Published private(set) var state = ConnectionState.searching
    /// The latest visible OLED area, nil while not mirroring.
    @Published private(set) var frame: CGImage?
    /// OLED updates in the last second.
    @Published private(set) var updatesPerSecond = 0

    private var transport: MidiTransport?
    private var session: MirrorSession?
    private var pingTimeout: DispatchWorkItem?
    private var meter = FrameRateMeter()
    private var meterTimer: Timer?

    /// Creates the MIDI client, then connects to the first Deluge port now and after every
    /// USB change.
    func start() {
        do {
            let transport = try MidiTransport()
            transport.onSysEx = { [weak self] message in self?.receive(message) }
            transport.onSetupChanged = { [weak self] in self?.refresh() }
            self.transport = transport
        } catch {
            state = .failed("\(error)")
            return
        }
        meterTimer = Timer.scheduledTimer(withTimeInterval: Config.frameRateWindowSeconds, repeats: true) {
            [weak self] _ in self?.updateRate()
        }
        refresh()
    }

    /// Keeps the current port while it is still plugged in; otherwise starts over.
    private func refresh() {
        let ports = MidiTransport.delugePorts()
        if let current = state.port, ports.contains(current) { return }
        disconnect()
        guard let port = ports.first else {
            state = .notFound
            return
        }
        connect(port)
    }

    private func connect(_ port: DelugePort) {
        guard let transport else { return }
        do {
            try transport.connect(port)
            try transport.send(Config.pingRequest)
            state = .pinging(port)
            schedulePingTimeout(for: port)
        } catch {
            state = .failed("\(error)")
        }
    }

    private func disconnect() {
        pingTimeout?.cancel()
        session?.stop()
        session = nil
        transport?.disconnect()
        frame = nil
        meter.reset()
        updatesPerSecond = 0
    }

    private func receive(_ message: [UInt8]) {
        if message == Config.pongReply, case .pinging(let port) = state {
            pingTimeout?.cancel()
            state = .connected(port)
            startMirror()
        } else if session?.receive(message) == true {
            meter.record(at: ProcessInfo.processInfo.systemUptime)
        }
    }

    private func startMirror() {
        guard let transport else { return }
        let session = MirrorSession { try transport.send($0) }
        session.onFrame = { [weak self] image in self?.frame = OledImage.make(OledPixels.visible(image)) }
        do {
            try session.start()
            self.session = session
        } catch {
            state = .failed("\(error)")
        }
    }

    private func schedulePingTimeout(for port: DelugePort) {
        let timeout = DispatchWorkItem { [weak self] in self?.state = .silent(port) }
        pingTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + Config.pingTimeoutSeconds, execute: timeout)
    }

    private func updateRate() {
        updatesPerSecond = meter.rate(at: ProcessInfo.processInfo.systemUptime)
    }
}
