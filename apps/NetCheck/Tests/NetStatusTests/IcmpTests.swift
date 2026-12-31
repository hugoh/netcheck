import Foundation
@testable import NetStatus
import Testing

struct IcmpTests {
    @Test func unparsableTargetIsUnreachable() async {
        let result = await Probe.ping("not-an-ip")
        #expect(!result.reachable)
        #expect(result.rttMs == nil)
    }

    @Test func mapsEchoRttToReachable() async {
        let result = await Probe.ping("192.0.2.1", echo: { _ in 0.05 })
        #expect(result.reachable)
        #expect(result.rttMs == 50)
    }

    @Test func mapsNilEchoToUnreachable() async {
        let result = await Probe.ping("192.0.2.1", echo: { _ in nil })
        #expect(!result.reachable)
        #expect(result.rttMs == nil)
    }

    @Test func parsesAddressesWithAndWithoutAnInterface() {
        #expect(Probe.numericAddress("1.1.1.1") != nil)
        #expect(Probe.numericAddress("2606:4700:4700::1111") != nil)
        #expect(Probe.numericAddress("fe80::1%lo0") != nil)
        #expect(Probe.numericAddress("example.com") == nil)
        #expect(Probe.isIpAddress("1.1.1.1"))
        #expect(!Probe.isIpAddress("localhost"))
    }

    private static func reply(identifier: UInt16, sequence: UInt16) -> [UInt8] {
        [0, 0, 0, 0, UInt8(identifier >> 8), UInt8(identifier & 0xFF), UInt8(sequence >> 8), UInt8(sequence & 0xFF)]
    }

    @Test func acceptsOnlyTheReplyToItsOwnRequest() {
        #expect(Probe.isEchoReply(Self.reply(identifier: 7, sequence: 9), identifier: 7, sequence: 9, isV6: false))
    }

    @Test func ignoresRepliesToOtherProcessesPings() {
        #expect(!Probe.isEchoReply(Self.reply(identifier: 1, sequence: 0), identifier: 7, sequence: 9, isV6: false))
        #expect(!Probe.isEchoReply(Self.reply(identifier: 1, sequence: 9), identifier: 7, sequence: 9, isV6: false))
        #expect(!Probe.isEchoReply(Self.reply(identifier: 7, sequence: 0), identifier: 7, sequence: 9, isV6: false))
    }
}

@Suite(.live, .tags(.network), .timeLimit(.minutes(1)))
struct IcmpLiveTests {
    @Test func pingsLoopback() async {
        let result = await Probe.ping("127.0.0.1")
        #expect(result.reachable)
        #expect(result.rttMs != nil)
        #expect((result.rttMs ?? 0) >= 0)
    }

    @Test func pingsLinkLocalAddressOnItsInterface() async {
        #expect(await Probe.ping("fe80::1%lo0").reachable)
    }

    @Test func pingsLoopbackV6() async {
        let result = await Probe.ping("::1")
        #expect(result.reachable)
        #expect(result.rttMs != nil)
    }
}
