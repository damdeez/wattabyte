import Foundation
import Testing

@testable import PowerKit

@Suite("Updates")
struct UpdatesTests {
    private func check(tag: String, currentVersion: String) throws -> Updates.Result {
        try Updates.result(from: Data(#"{"tag_name": "\#(tag)"}"#.utf8), currentVersion: currentVersion)
    }

    @Test(
        "Compares versions as numbers",
        arguments: [
            ("v1.0", "1.0", .upToDate),
            ("v1.0.0", "1.0", .upToDate),
            ("v1.0", "1.1", .upToDate),
            ("v1.0.1", "1.0", .available(version: "1.0.1")),
            ("v1.10", "1.9", .available(version: "1.10")),
            ("v2.0", "1.9.3", .available(version: "2.0")),
        ] as [(String, String, Updates.Result)])
    func compares(tag: String, currentVersion: String, expected: Updates.Result) throws {
        #expect(try check(tag: tag, currentVersion: currentVersion) == expected)
    }

    @Test("A reply without a version is an error, not good news", arguments: ["nightly", "", "v1.x"])
    func unexpectedTag(tag: String) {
        #expect(throws: Updates.UnexpectedReply.self) {
            try check(tag: tag, currentVersion: "1.0")
        }
    }

    @Test func replyWithoutATag() {
        #expect(throws: (any Error).self) {
            try Updates.result(from: Data(#"{"message": "Not Found"}"#.utf8), currentVersion: "1.0")
        }
    }
}
