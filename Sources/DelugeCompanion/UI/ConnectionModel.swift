import Foundation

/// Finds the Deluge at launch and checks that it answers a ping; drives the status line.
/// Used from the main thread only.
final class ConnectionModel: ObservableObject {
    @Published private(set) var status = "Looking for Deluge…"

    private var transport: MidiTransport?
    private var pingTimeout: DispatchWorkItem?

    /// Connects to the first Deluge port and pings it.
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
        guard message == Config.pongReply else { return }
        pingTimeout?.cancel()
        status = "Connected: \(port.name)"
    }

    private func schedulePingTimeout(for port: DelugePort) {
        let timeout = DispatchWorkItem { [weak self] in
            self?.status = "\(port.name) did not answer the ping"
        }
        pingTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + Config.pingTimeoutSeconds, execute: timeout)
    }
}
