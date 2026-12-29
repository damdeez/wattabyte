import Foundation

/// What to do when the app's executable starts, which can also be run as a command.
public enum LaunchRequest: Equatable, Sendable {
    case app
    /// - Parameter isQuiet: Whether to print nothing when all is well.
    case check(isQuiet: Bool)
    case help
    /// Something that isn't a command.
    case unknown(String)

    /// - Parameter arguments: All arguments, starting with the name the executable was run as.
    public init(arguments: [String]) {
        let name = arguments.first.map { URL(filePath: $0).lastPathComponent }
        // The app is called Wattabyte. Only a link to it for use in a terminal is in lowercase.
        let isCommand = name == "wattabyte"
        let rest = Array(arguments.dropFirst())

        switch rest.first {
        case "check" where rest.dropFirst().allSatisfy { $0 == "--quiet" }:
            self = .check(isQuiet: rest.contains("--quiet"))
        case "help", "--help", "-h":
            self = .help
        case nil:
            self = isCommand ? .help : .app
        case let argument? where isCommand || !argument.hasPrefix("-"):
            self = .unknown(rest.joined(separator: " "))
        default:
            // Xcode and macOS pass arguments like -NSDocumentRevisionsDebugMode to apps.
            self = .app
        }
    }
}
