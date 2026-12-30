import Foundation

/// Looks up the latest release on GitHub.
///
/// This is the only code that goes online, and it only runs when someone asks for it. Nothing the app
/// reads from the Mac is sent.
public enum Updates {
    public enum Result: Equatable, Sendable {
        case upToDate
        case available(version: String)
    }

    /// GitHub's reply didn't contain a version, for example because it gets too many requests.
    struct UnexpectedReply: Error {}

    /// Where to download the latest release. Fixed here, so a reply can't send anyone somewhere else.
    public static let page = URL(string: "https://github.com/damdeez/wattabyte/releases/latest")!
    private static let latestRelease = URL(
        string: "https://api.github.com/repos/damdeez/wattabyte/releases/latest"
    )!

    public static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    public static func check() async throws -> Result {
        // Ephemeral, so no cookies or cache are kept.
        let session = URLSession(configuration: .ephemeral)
        defer {
            session.finishTasksAndInvalidate()
        }
        let request = URLRequest(url: latestRelease, timeoutInterval: 15)
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw UnexpectedReply()
        }
        return try result(from: data, currentVersion: currentVersion)
    }

    static func result(from reply: Data, currentVersion: String) throws -> Result {
        struct Release: Decodable {
            let tag: String

            enum CodingKeys: String, CodingKey {
                case tag = "tag_name"
            }
        }

        let release = try JSONDecoder().decode(Release.self, from: reply)
        guard let latest = numbers(in: release.tag) else {
            throw UnexpectedReply()
        }
        let current = numbers(in: currentVersion) ?? []
        guard current.lexicographicallyPrecedes(latest) else {
            return .upToDate
        }
        return .available(version: String(release.tag.trimmingPrefix("v")))
    }

    /// Reads "v1.10.0" as 1 and 10, so 1.10 counts as newer than 1.9, and 1.0 as the same as 1.0.0.
    private static func numbers(in version: String) -> [Int]? {
        let parts = version.trimmingPrefix("v").split(separator: ".", omittingEmptySubsequences: false)
        var numbers = parts.compactMap { Int($0) }
        guard numbers.count == parts.count else {
            return nil
        }
        while numbers.last == 0 {
            numbers.removeLast()
        }
        return numbers
    }
}
