func runConnectionStateTests() {
    let port = DelugePort(name: "Deluge Port 1", source: 1, destination: 2)

    check(ConnectionState.connected(port).isConnected, "connected is connected")
    check(!ConnectionState.pinging(port).isConnected, "pinging is not connected yet")
    check(ConnectionState.silent(port).port == port, "silent keeps its port")
    check(ConnectionState.notFound.port == nil, "not found has no port")
    check(ConnectionState.connected(port).label == "Deluge Port 1", "connected label is the port name")
    check(ConnectionState.notFound.label.contains("Connect it over USB"), "not found tells what to do")

    var meter = FrameRateMeter()
    check(meter.rate(at: 10) == 0, "no updates reads 0")
    for time in [9.1, 9.5, 9.9, 10.0] { meter.record(at: time) }
    check(meter.rate(at: 10.0) == 4, "counts updates within the last second")
    check(meter.rate(at: 10.6) == 2, "drops updates older than a second")
    meter.reset()
    check(meter.rate(at: 10.6) == 0, "reset clears the count")
}
