import Foundation

extension Probe {
    /// The default gateway's IP addresses, IPv4 first. Empty when offline or
    /// when the default route is a tunnel, which has no gateway.
    public static func defaultGatewayIps() -> [String] {
        guard let store = SCStore.make("netcheck-gateway") else { return [] }
        return ["IPv4", "IPv6"].compactMap { family in
            SCStore.dictionary(store, "State:/Network/Global/\(family)").flatMap(routerAddress)
        }
    }

    /// A link-local address is only reachable with its interface attached.
    static func routerAddress(_ global: [String: Any]) -> String? {
        guard let router = SCStore.string(global, "Router") else { return nil }
        guard router.hasPrefix("fe80:"), !router.contains("%"),
              let interface = SCStore.string(global, "PrimaryInterface")
        else { return router }
        return "\(router)%\(interface)"
    }
}
