@testable import NetCheckApp
import NetStatus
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
