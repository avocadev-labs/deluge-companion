/// Where the app is in finding, checking and mirroring the Deluge.
enum ConnectionState: Equatable {
    case searching
    case notFound
    case pinging(DelugePort)
    case connected(DelugePort)
    /// The port exists but did not answer the ping.
    case silent(DelugePort)
    case failed(String)

    /// The port in use, if any.
    var port: DelugePort? {
        switch self {
        case .pinging(let port), .connected(let port), .silent(let port): return port
        case .searching, .notFound, .failed: return nil
        }
    }

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }

    /// One line for the window and the status badge.
    var label: String {
        switch self {
        case .searching: return "Looking for Deluge…"
        case .notFound: return "Deluge not found. Connect it over USB."
        case .pinging(let port): return "Pinging \(port.name)…"
        case .connected(let port): return port.name
        case .silent(let port): return "\(port.name) did not answer the ping"
        case .failed(let reason): return "MIDI error: \(reason)"
        }
    }
}
