import Darwin
import Foundation
import Testing

@testable import PowerKit

@Suite("Memory")
@MainActor
struct MemoryTests {
    private final class StubReader: MemoryReading {
        var use: MemoryUse?

        func read() -> MemoryUse? {
            use
        }
    }

    @Test("Used memory is app, wired and compressed memory, without cached files")
    func usedPages() {
        var statistics = vm_statistics64()
        statistics.internal_page_count = 900
        statistics.purgeable_count = 100
        statistics.wire_count = 300
        statistics.compressor_page_count = 50
        statistics.external_page_count = 4000
        #expect(SystemMemoryReader.usedPages(statistics) == 1150)
    }

    @Test("Counters that disagree don't crash")
    func disagreeingCounters() {
        var statistics = vm_statistics64()
        statistics.internal_page_count = 10
        statistics.purgeable_count = 20
        statistics.wire_count = 5
        #expect(SystemMemoryReader.usedPages(statistics) == 5)
    }

    @Test func pressureLevels() {
        #expect(MemoryUse.Pressure(kernelLevel: 1) == .normal)
        #expect(MemoryUse.Pressure(kernelLevel: 2) == .high)
        #expect(MemoryUse.Pressure(kernelLevel: 4) == .critical)
        #expect(MemoryUse.Pressure(kernelLevel: 0) == nil)
    }

    @Test func readsThisMac() throws {
        let use = try #require(SystemMemoryReader().read())
        #expect(use.used > 0)
        #expect(use.used < use.total)
    }

    @Test func formatsMemory() {
        let english = Locale(identifier: "en_US")
        #expect(UInt64(19_542_101_197).formattedAsMemory(locale: english) == "18.2 GB")
        #expect(UInt64(51_539_607_552).formattedAsMemory(fractionDigits: 0, locale: english) == "48 GB")
    }

    @Test func refreshPublishesTheLatestReading() {
        let reader = StubReader()
        let monitor = MemoryMonitor(reader: reader)
        #expect(monitor.use == nil)

        reader.use = MemoryUse(used: 1, total: 2)
        monitor.refresh()
        #expect(monitor.use == reader.use)
    }
}
