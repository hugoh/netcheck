@testable import NetStatus
import Testing

struct NetworkChangeMonitorTests {
    @Test func burstOfUnreadChangesCollapsesIntoOne() async {
        let (changes, continuation) = NetworkChangeMonitor.makeChangeStream()
        for _ in 0 ..< 5 {
            continuation.yield()
        }
        continuation.finish()

        var seen = 0
        for await _ in changes {
            seen += 1
        }
        #expect(seen == 1)
    }
}
