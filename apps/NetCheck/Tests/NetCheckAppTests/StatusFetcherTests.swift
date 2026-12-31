@testable import NetCheckApp
@testable import NetStatus
import Testing

@MainActor
struct StatusFetcherTests {
    @Test func pollDoesNotCancelACheckInProgress() async throws {
        var checks = 0
        let fetcher = StatusFetcher(
            collect: { _ in
                checks += 1
                return AsyncStream { _ in }
            },
            healthyInterval: .milliseconds(10)
        )
        try await Task.sleep(for: .milliseconds(200))
        #expect(checks == 1)
        #expect(fetcher.isChecking)
        fetcher.toggleAutoRefresh()
    }

    @Test func burstOfPathChangesRunsAtMostTwoChecks() async throws {
        var checks = 0
        let (changes, continuation) = NetworkChangeMonitor.makeChangeStream()
        let fetcher = StatusFetcher(
            collect: { _ in
                checks += 1
                return AsyncStream { $0.finish() }
            },
            pathChanges: { changes }
        )
        try await Task.sleep(for: .milliseconds(50))
        let startupChecks = checks
        #expect(startupChecks == 1)
        for _ in 0 ..< 5 {
            continuation.yield()
            try await Task.sleep(for: .milliseconds(20))
        }
        try await Task.sleep(for: .seconds(1))
        #expect((1 ... 2).contains(checks - startupChecks))
        fetcher.toggleAutoRefresh()
    }

    @Test func pollRunsAgainOnceACheckIsDone() async throws {
        var checks = 0
        let fetcher = StatusFetcher(
            collect: { _ in
                checks += 1
                return AsyncStream { $0.finish() }
            },
            healthyInterval: .milliseconds(10)
        )
        try await Task.sleep(for: .milliseconds(200))
        #expect(checks > 1)
        fetcher.toggleAutoRefresh()
    }
}
