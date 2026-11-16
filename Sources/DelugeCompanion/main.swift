// `@main` does not work without a nib when compiling with plain swiftc, so the app boots here.
import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
