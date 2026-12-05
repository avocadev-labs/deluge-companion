// Plain-executable test runner (XCTest needs Xcode). Add checks with `check(...)`.
// build.sh runs it from the repo root, so fixtures load by repo-relative path.
import Foundation

var failures = 0
var checks = 0

func check(_ condition: Bool, _ message: String, line: Int = #line) {
    checks += 1
    if !condition {
        failures += 1
        print("FAIL line \(line): \(message)")
    }
}

check(Config.oledFramebufferBytes == 768, "OLED framebuffer is 768 bytes")
check(Config.oledVisibleRows == 43, "43 OLED rows are visible")
check(Config.sysexHeader.first == 0xF0, "SysEx header starts with F0")

runSevenBitTests()
runOledMessageTests()
runUmpSysExTests()
runMirrorSessionTests()
runOledPixelsTests()
runConnectionStateTests()

if failures > 0 {
    print("\(failures) of \(checks) checks FAILED")
    exit(1)
}
print("\(checks) checks passed")
