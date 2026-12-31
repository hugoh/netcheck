@testable import NetStatus
import Testing

struct GatewayTests {
    @Test func linkLocalRouterKeepsItsInterface() {
        #expect(
            Probe.routerAddress(["Router": "fe80::1", "PrimaryInterface": "en0"]) == "fe80::1%en0"
        )
        #expect(
            Probe.routerAddress(["Router": "fe80::1%en0", "PrimaryInterface": "en0"]) == "fe80::1%en0"
        )
    }

    @Test func routableRouterIsUnchanged() {
        #expect(
            Probe.routerAddress(["Router": "192.168.1.1", "PrimaryInterface": "en0"]) == "192.168.1.1"
        )
    }

    @Test func noRouterMeansNoGateway() {
        #expect(Probe.routerAddress(["PrimaryInterface": "utun4"]) == nil)
    }
}

@Suite(.live, .tags(.liveSystem), .timeLimit(.minutes(1)))
struct GatewayLiveTests {
    @Test func gatewaysAreAddressesWithIpv4First() {
        let gateways = Probe.defaultGatewayIps()
        #expect(gateways.allSatisfy { Probe.numericAddress($0) != nil })
        #expect(gateways.count <= 2)
        if gateways.count == 2 {
            #expect(gateways[1].contains(":"))
        }
    }
}
