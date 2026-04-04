package lisi.net

import std.unittest.*
import std.unittest.testmacro.*

@Test
public class HostSnapshotTestSuite {
    @TestCase
    public func testPreferredPrimaryIpWins(): Unit {
        let network = NetworkInfo(["10.0.0.2", "10.0.0.3"], Some("10.0.0.1"), ["1.1.1.1"])
        let host = makeHostInfoSnapshot("node-a", network, "10.0.0.99", "Linux", "x86_64", 123)

        @Assert(host.primaryIp, "10.0.0.99")
        @Assert(host.osName, "Linux")
        @Assert(host.arch, "x86_64")
    }

    @TestCase
    public func testDeviceSnapshotRemainsCompatibilityView(): Unit {
        let network = NetworkInfo(["192.168.0.2"], Some("192.168.0.1"), ["8.8.8.8"])
        let host = makeHostInfoSnapshot("edge-node", network, "", "macOS", "aarch64", 456)
        let device = deviceInfoFromHostInfo(host)

        @Assert(device.hostname, host.hostname)
        @Assert(device.primaryIp, host.primaryIp)
        @Assert(device.ips.size, host.ips.size)
        @Assert(device.gateway ?? "", host.gateway ?? "")
        @Assert(device.dns[0], host.dns[0])
        @Assert(device.timestamp, host.timestamp)
    }

    @TestCase
    public func testNormalizeArchitectureCanonicalizesKnownAliases(): Unit {
        @Assert(normalizeArchitecture("AMD64"), "x86_64")
        @Assert(normalizeArchitecture("arm64"), "aarch64")
        @Assert(normalizeArchitecture("i686"), "x86")
        @Assert(normalizeArchitecture("armv7l"), "armv7")
    }
}
