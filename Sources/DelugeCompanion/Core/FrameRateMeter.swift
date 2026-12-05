/// Counts OLED updates over a sliding window. The Deluge sends updates only when the screen
/// changes, so a still screen reads 0.
struct FrameRateMeter {
    private var times: [Double] = []

    /// - Parameter time: when an update arrived, in seconds on any monotonic clock.
    mutating func record(at time: Double) {
        times.append(time)
    }

    /// Updates within the last `Config.frameRateWindowSeconds`, forgetting older ones.
    /// - Parameter now: the current time on the same clock as `record(at:)`.
    mutating func rate(at now: Double) -> Int {
        times.removeAll { $0 <= now - Config.frameRateWindowSeconds }
        return times.count
    }

    mutating func reset() {
        times.removeAll()
    }
}
