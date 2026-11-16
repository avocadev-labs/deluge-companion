import SwiftUI

/// Placeholder root view until the OLED mirror lands: shows the connection status.
struct ContentView: View {
    @ObservedObject var connection: ConnectionModel

    var body: some View {
        Text(connection.status)
            .font(.system(.title3, design: .monospaced))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
            .foregroundStyle(Color.white)
    }
}
