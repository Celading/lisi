package lisi.net

import std.fs.{Directory, File, remove}
import std.time.DateTime
import std.unittest.*
import std.unittest.testmacro.*

@Test
public class DiskProbeTestSuite {
    @TestCase
    public func testDefaultDiskProbeRecursivelyCountsFiles(): Unit {
        let root = uniqueTempDir("recursive")
        let nested = "${root}/nested"

        cleanupDir(root)
        Directory.create(nested, recursive: true)
        File.writeTo("${root}/a.txt", "hello".toArray())
        File.writeTo("${nested}/b.txt", "world!".toArray())

        let probe = DefaultDiskProbe(100)
        let snapshot = probe.snapshot(root)

        @Assert(snapshot.usedBytes, 11)
        @Assert(snapshot.totalBytes, 100)
        @Assert(snapshot.freeBytes, 89)
        @Assert(snapshot.estimated, true)
        @Assert(snapshot.sampleLimited, false)

        cleanupDir(root)
    }

    @TestCase
    public func testMonitorDiskProbeMarksSampleLimit(): Unit {
        let root = uniqueTempDir("monitor")

        cleanupDir(root)
        Directory.create(root, recursive: true)
        File.writeTo("${root}/a.txt", "aaa".toArray())
        File.writeTo("${root}/b.txt", "bbb".toArray())
        File.writeTo("${root}/c.txt", "ccc".toArray())

        let probe = MonitorDiskProbe(100, 1)
        let snapshot = probe.snapshot(root)

        @Assert(snapshot.usedBytes, 3)
        @Assert(snapshot.sampleLimited, true)
        @Assert(snapshot.sampledEntries, 1)
        @Assert(snapshot.estimated, true)

        cleanupDir(root)
    }

    func uniqueTempDir(label: String): String {
        let stamp = DateTime.now().toUnixTimeStamp().toSeconds()
        "/tmp/lisi_${label}_${stamp}"
    }

    func cleanupDir(path: String): Unit {
        try {
            let entries = Directory.readFrom(path)
            for (entry in entries) {
                let childPath = entry.path.toString()
                if (entry.isDirectory()) {
                    cleanupDir(childPath)
                } else {
                    remove(childPath)
                }
            }
            remove(path)
        } catch (_: Exception) {}
    }
}
