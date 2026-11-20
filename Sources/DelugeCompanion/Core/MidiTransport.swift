import CoreMIDI
import Foundation

/// One Deluge USB MIDI port: the source and destination that share a display name.
struct DelugePort: Equatable {
    let name: String
    let source: MIDIEndpointRef
    let destination: MIDIEndpointRef
}

enum MidiTransportError: Error, Equatable {
    case coreMIDI(OSStatus)
    case notConnected
}

/// Sends and receives whole SysEx messages on one Deluge port through CoreMIDI.
final class MidiTransport {
    /// Called on the main queue with each complete SysEx message, framed `F0 … F7`.
    var onSysEx: (([UInt8]) -> Void)?
    /// Called on the main queue when MIDI devices appear, disappear or change.
    var onSetupChanged: (() -> Void)?

    private var client = MIDIClientRef()
    private var inputPort = MIDIPortRef()
    private var outputPort = MIDIPortRef()
    private var connected: DelugePort?
    private var assembler = UmpSysEx.Assembler()

    /// Creates the CoreMIDI client and ports.
    /// - Throws: `MidiTransportError.coreMIDI` when CoreMIDI refuses (e.g. no MIDI server).
    init() throws {
        try check(
            MIDIClientCreateWithBlock("DelugeCompanion" as CFString, &client) { [weak self] notification in
                guard notification.pointee.messageID == .msgSetupChanged else { return }
                DispatchQueue.main.async { self?.onSetupChanged?() }
            }
        )
        try check(MIDIOutputPortCreate(client, "out" as CFString, &outputPort))
        try check(
            MIDIInputPortCreateWithProtocol(client, "in" as CFString, ._1_0, &inputPort) {
                [weak self] list, _ in
                let words = Self.words(in: list)
                DispatchQueue.main.async { self?.receive(words) }
            }
        )
    }

    deinit {
        MIDIClientDispose(client)
    }

    /// Lists the Deluge ports currently visible to CoreMIDI, in CoreMIDI order.
    /// - Returns: ports whose name starts with `Config.delugePortNamePrefix` and that have
    ///   both a source and a destination.
    static func delugePorts() -> [DelugePort] {
        let sources = (0..<MIDIGetNumberOfSources()).map(MIDIGetSource)
        let destinations = (0..<MIDIGetNumberOfDestinations()).map(MIDIGetDestination)
        return sources.compactMap { source in
            let name = displayName(source)
            guard name.hasPrefix(Config.delugePortNamePrefix),
                let destination = destinations.first(where: { displayName($0) == name })
            else { return nil }
            return DelugePort(name: name, source: source, destination: destination)
        }
    }

    /// Listens to a port's source and sends to its destination, replacing any earlier port.
    /// - Parameter port: one of `delugePorts()`.
    func connect(_ port: DelugePort) throws {
        disconnect()
        try check(MIDIPortConnectSource(inputPort, port.source, nil))
        connected = port
    }

    /// Stops listening to the connected port; sending fails until the next `connect`.
    func disconnect() {
        if let previous = connected { MIDIPortDisconnectSource(inputPort, previous.source) }
        connected = nil
        assembler = UmpSysEx.Assembler()
    }

    /// Sends one SysEx message to the connected port.
    /// - Parameter message: bytes from `F0` to `F7`.
    func send(_ message: [UInt8]) throws {
        guard let port = connected else { throw MidiTransportError.notConnected }
        let words = UmpSysEx.encode(message)
        let byteCount = MemoryLayout<MIDIEventList>.size + words.count * MemoryLayout<UInt32>.size
        let storage = UnsafeMutableRawPointer.allocate(
            byteCount: byteCount, alignment: MemoryLayout<MIDIEventList>.alignment)
        defer { storage.deallocate() }
        let list = storage.bindMemory(to: MIDIEventList.self, capacity: 1)
        var packet = MIDIEventListInit(list, ._1_0)
        for start in stride(from: 0, to: words.count, by: 2) {
            packet = words.withUnsafeBufferPointer {
                MIDIEventListAdd(list, byteCount, packet, 0, 2, $0.baseAddress! + start)
            }
        }
        try check(MIDISendEventList(outputPort, port.destination, list))
    }

    private func receive(_ words: [[UInt32]]) {
        for packetWords in words {
            for message in assembler.feed(packetWords) { onSysEx?(message) }
        }
    }

    /// Reads each packet's words through its pointer: packets are variable-length and may hold
    /// more than the 64 words of the `words` tuple, so copying the struct would drop the tail.
    private static func words(in list: UnsafePointer<MIDIEventList>) -> [[UInt32]] {
        let wordsOffset = MemoryLayout<MIDIEventPacket>.offset(of: \MIDIEventPacket.words)!
        return list.unsafeSequence().map { packet in
            let start = UnsafeRawPointer(packet).advanced(by: wordsOffset).assumingMemoryBound(
                to: UInt32.self)
            return Array(UnsafeBufferPointer(start: start, count: Int(packet.pointee.wordCount)))
        }
    }

    private static func displayName(_ endpoint: MIDIEndpointRef) -> String {
        var name: Unmanaged<CFString>?
        guard MIDIObjectGetStringProperty(endpoint, kMIDIPropertyDisplayName, &name) == noErr,
            let value = name?.takeRetainedValue()
        else { return "" }
        return value as String
    }
}

private func check(_ status: OSStatus) throws {
    guard status == noErr else { throw MidiTransportError.coreMIDI(status) }
}
