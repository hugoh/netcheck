import Darwin
import Foundation
import SystemConfiguration

public extension Probe {
    /// Every active network service's DNS configuration, each scoped to its
    /// own interface, then the merged configuration macOS uses systemwide as
    /// the unscoped resolver. A from-scratch `SCDynamicStore` derivation, not
    /// a reproduction of `scutil --dns` (no mDNS/private-SPI entries).
    static func listResolvers() -> [Resolver] {
        guard let store = SCStore.make("netcheck-dns") else { return [] }

        let services = Set(
            SCStore.keys(store, matching: "(Setup|State):/Network/Service/[^/]+/DNS")
                .map { $0.split(separator: "/")[3] }
        ).sorted()

        var resolvers: [Resolver] = services.compactMap { service in
            let path = "/Network/Service/\(service)"
            let state = SCStore.dictionary(store, "State:\(path)/DNS")
            let ifName = interfaceName(store, servicePath: path)
            guard state != nil || ifName != nil else { return nil }

            let dns = effectiveDns(
                setup: SCStore.dictionary(store, "Setup:\(path)/DNS") ?? [:], state: state ?? [:]
            )
            guard !dns.isEmpty else { return nil }
            return buildResolver(dns, ifName: ifName, ifIndex: ifName.flatMap(interfaceIndex), scoped: true)
        }
        if let global = SCStore.dictionary(store, "State:/Network/Global/DNS") {
            resolvers.append(buildResolver(global, ifName: nil, ifIndex: nil, scoped: false))
        }
        return resolvers
    }

    /// Settings entered by hand (`Setup:`) win over those from DHCP or a VPN
    /// (`State:`), key by key; an empty list counts as not set.
    internal static func effectiveDns(setup: [String: Any], state: [String: Any]) -> [String: Any] {
        state.merging(setup.filter { ($0.value as? [Any])?.isEmpty != true }) { _, manual in manual }
    }

    internal static func buildResolver(
        _ dnsDict: [String: Any], ifName: String?, ifIndex: UInt32?, scoped: Bool
    ) -> Resolver {
        let nameservers = SCStore.stringArray(dnsDict, "ServerAddresses")
        return Resolver(
            domain: SCStore.string(dnsDict, "DomainName"),
            searchDomains: SCStore.stringArray(dnsDict, "SearchDomains"),
            matchDomains: SCStore.stringArray(dnsDict, "SupplementalMatchDomains"),
            nameservers: nameservers,
            ifIndex: ifIndex,
            ifName: ifName,
            scoped: scoped,
            reachable: nameservers.first.map(SCStore.isReachable) ?? false
        )
    }

    /// True when a VPN tunnel answers DNS for some domains but not for all.
    static func hasSplitDns(_ resolvers: [Resolver]) -> Bool {
        !splitDnsResolvers(resolvers).isEmpty
    }

    /// Tunnel-bound resolvers, except one that is also the systemwide
    /// resolver: that VPN handles all DNS.
    private static func splitDnsResolvers(_ resolvers: [Resolver]) -> [Resolver] {
        let systemwide = resolvers.filter { !$0.scoped }.map(\.nameservers)
        return resolvers.filter {
            $0.scoped && ($0.ifName.map(isTunnelInterface) ?? false) && !systemwide.contains($0.nameservers)
        }
    }

    /// Unique nameserver IPs across all resolvers, first-seen order.
    static func nameserverIps(_ resolvers: [Resolver]) -> [String] {
        var ips: [String] = []
        for resolver in resolvers {
            for nameserver in resolver.nameservers where !ips.contains(nameserver) {
                ips.append(nameserver)
            }
        }
        return ips
    }

    /// Domains only resolvable through a VPN tunnel's own resolver: its match
    /// domains, or else its domain or first search domain. Deduplicated,
    /// order preserved.
    static func vpnScopedDomains(_ resolvers: [Resolver]) -> [String] {
        var domains: [String] = []
        for resolver in splitDnsResolvers(resolvers) {
            let matching = resolver.matchDomains.filter { !$0.isEmpty }
            let fallback = [resolver.domain ?? resolver.searchDomains.first].compactMap(\.self)
            for domain in matching.isEmpty ? fallback : matching where !domains.contains(domain) {
                domains.append(domain)
            }
        }
        return domains
    }

    private static func interfaceName(
        _ store: SCDynamicStore, servicePath: String
    ) -> String? {
        for family in ["IPv4", "IPv6"] {
            if let dict = SCStore.dictionary(store, "State:\(servicePath)/\(family)"),
               let name = SCStore.string(dict, "InterfaceName") {
                return name
            }
        }
        return nil
    }

    private static func interfaceIndex(_ name: String) -> UInt32? {
        let index = if_nametoindex(name)
        return index != 0 ? index : nil
    }
}
