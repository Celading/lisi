package lisi.net

import std.unittest.*
import std.unittest.testmacro.*

@Test
public class NetworkFixtureTestSuite {
    @TestCase
    public func testParseLinuxGatewayFixture(): Unit {
        let gateway = parseLinuxGateway("default via 192.168.1.1 dev eth0 proto dhcp metric 100") ?? ""
        @Assert(gateway, "192.168.1.1")
    }

    @TestCase
    public func testParseMacGatewayFixture(): Unit {
        let text = """
            route to: default
            gateway: 10.0.0.1
            interface: en0
            flags: <UP,GATEWAY,DONE,STATIC>
        """
        let gateway = parseMacOsGateway(text) ?? ""
        @Assert(gateway, "10.0.0.1")
    }

    @TestCase
    public func testParseWindowsGatewayFixture(): Unit {
        let text = """
            Ethernet adapter Ethernet:
               Default Gateway . . . . . . . . . : 172.16.0.1
        """
        let gateway = parseWindowsGateway(text) ?? ""
        @Assert(gateway, "172.16.0.1")
    }

    @TestCase
    public func testParseWindowsDnsFixture(): Unit {
        let text = """
            Ethernet adapter Ethernet:
               DNS Servers . . . . . . . . . . . : 8.8.8.8
        """
        let dns = parseWindowsDns(text)
        @Assert(dns.size, 1)
        @Assert(dns[0], "8.8.8.8")
    }

    @TestCase
    public func testParseIPv4sDeduplicatesLoopback(): Unit {
        let text = """
            inet 127.0.0.1
            inet 10.0.0.2
            inet 10.0.0.2
            inet 192.168.1.9
        """
        let ips = parseIPv4s(text)
        @Assert(ips.size, 2)
        @Assert(ips[0], "10.0.0.2")
        @Assert(ips[1], "192.168.1.9")
    }
}
