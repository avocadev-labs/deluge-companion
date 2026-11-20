import SwiftUI

/// Root view: the mirrored OLED once frames arrive, the connection status until then,
/// and the status badge on top.
struct ContentView: View {
    @ObservedObject var connection: ConnectionModel

    var body: some View {
        ZStack {
            Color.black
            if let frame = connection.frame {
                OledView(frame: frame)
            } else {
                Text(connection.state.label)
                    .font(.system(.title3, design: .monospaced))
                    .foregroundStyle(Color.white)
            }
        }
        .overlay(alignment: .topTrailing) {
            StatusBadge(state: connection.state, updatesPerSecond: connection.updatesPerSecond)
                .padding(6)
        }
    }
}

/// The OLED image scaled up with hard pixel edges, keeping its aspect ratio.
struct OledView: View {
    let frame: CGImage

    var body: some View {
        Image(decorative: frame, scale: 1)
            .interpolation(.none)
            .resizable()
            .aspectRatio(contentMode: .fit)
    }
}

/// Green dot with port and update rate while mirroring; red with the reason otherwise.
struct StatusBadge: View {
    let state: ConnectionState
    let updatesPerSecond: Int

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(state.isConnected ? Color.green : Color.red)
                .frame(width: 7, height: 7)
            Text(state.isConnected ? "\(state.label) · \(updatesPerSecond)/s" : "Disconnected")
        }
        .font(.system(size: 10, design: .monospaced))
        .foregroundStyle(Color.white.opacity(0.8))
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(Color.white.opacity(0.08), in: Capsule())
    }
}
