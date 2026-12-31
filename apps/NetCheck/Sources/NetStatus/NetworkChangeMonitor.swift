import Foundation
import Network

/// Emits an event whenever the OS network path changes — interface
/// up/down, address/gateway reconfiguration, a VPN connecting or dropping —
/// via `NWPathMonitor`. Silent changes it can't see (a captive-portal
/// sign-in on an unchanged association, a resolver swap) are caught by the
/// caller's periodic full re-check.
public final class NetworkChangeMonitor: Sendable {
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "net.larve.netcheck.pathmonitor")

    public init() {}

    /// Yields on path changes; changes that arrive while the consumer is busy
    /// collapse into one. The first path the monitor reports after start is
    /// suppressed — it's the initial state, not a change — so a consumer that
    /// already ran one check at startup doesn't immediately run a second.
    public func changes() -> AsyncStream<Void> {
        let (changes, continuation) = Self.makeChangeStream()
        let sentInitial = OnceFlag()
        monitor.pathUpdateHandler = { _ in
            if sentInitial.claim() {
                return
            }
            continuation.yield()
        }
        monitor.start(queue: queue)
        continuation.onTermination = { [monitor] _ in monitor.cancel() }
        return changes
    }

    static func makeChangeStream() -> (AsyncStream<Void>, AsyncStream<Void>.Continuation) {
        AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
    }
}
