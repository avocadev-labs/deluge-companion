import SwiftUI

/// Placeholder root view until the OLED mirror lands.
struct ContentView: View {
    var body: some View {
        Text("Waiting for Deluge…")
            .font(.system(.title3, design: .monospaced))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
            .foregroundStyle(Color.white)
    }
}
