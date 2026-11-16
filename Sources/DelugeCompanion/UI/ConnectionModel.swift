import CoreGraphics
import Foundation

/// Finds the Deluge at launch, checks that it answers a ping, then mirrors its OLED.
/// Drives the status line and the mirrored frame. Used from the main thread only.
final class ConnectionModel: ObservableObject {
    @Published private(set) var status = "Looking for Deluge…"
    /// The latest visible OLED area, nil until the first frame arrives.
    @Published private(set) var frame: CGImage?

    private var transport: MidiTransport?
    private var session: MirrorSession?
    private var pingTimeout: DispatchWorkItem?

    /// Connects to the first Deluge port and pings it; mirroring starts on the reply.
    func start() {
        guard let port = MidiTransport.delugePorts().first else {
            status = "Deluge not found. Connect it over USB."
            return
        }
        do {
            let transport = try MidiTransport()
            transport.onSysEx = { [weak self] message in self?.receive(message, from: port) }
            try transport.connect(port)
            try transport.send(Config.pingRequest)
            self.transport = transport
            status = "Pinging \(port.name)…"
            schedulePingTimeout(for: port)
        } catch {
            status = "MIDI error: \(error)"
        }
    }

    private func receive(_ message: [UInt8], from port: DelugePort) {
        if message == Config.pongReply {
            pingTimeout?.cancel()
            status = "Connected: \(port.name)"
            startMirror()
        } else {
            session?.receive(message)
        }
    }

    private func startMirror() {
        guard session == nil, let transport else { return }
        let session = MirrorSession { try transport.send($0) }
        session.onFrame = { [weak self] image in self?.frame = OledImage.make(OledPixels.visible(image)) }
        do {
            try session.start()
            self.session = session
        } catch {
            status = "MIDI error: \(error)"
        }
    }

    private func schedulePingTimeout(for port: DelugePort) {
        let timeout = DispatchWorkItem { [weak self] in
            self?.status = "\(port.name) did not answer the ping"
        }
        pingTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + Config.pingTimeoutSeconds, execute: timeout)
    }
}
