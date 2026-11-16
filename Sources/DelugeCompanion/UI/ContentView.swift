import SwiftUI

/// Root view: the mirrored OLED once frames arrive, the connection status until then.
struct ContentView: View {
    @ObservedObject var connection: ConnectionModel

    var body: some View {
        ZStack {
            Color.black
            if let frame = connection.frame {
                OledView(frame: frame)
            } else {
                Text(connection.status)
                    .font(.system(.title3, design: .monospaced))
                    .foregroundStyle(Color.white)
            }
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
