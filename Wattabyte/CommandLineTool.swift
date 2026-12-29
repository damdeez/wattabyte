import Foundation
import PowerKit

/// The app's executable as a command, for people and agents working in a terminal.
enum CommandLineTool {
    private static let usage = """
        Usage: wattabyte check [--quiet]

        Says whether anything on this Mac stands in the way of heavy or long work: memory
        pressure, CPU load, heat, disk space, the battery, sleep or a locked screen.

          --quiet  Print nothing when all is well.
        """

    /// Handles a request that isn't for the app itself, and returns the exit code.
    static func run(_ request: LaunchRequest) -> Int32? {
        switch request {
        case .app:
            return nil
        case .check(let isQuiet):
            let warnings = MachineStateReader.read().warnings
            if !warnings.isEmpty {
                print(warnings.joined(separator: "\n"))
            } else if !isQuiet {
                print("All good.")
            }
            // Warnings aren't failures. Claude Code also ignores what a hook prints when it fails.
            return EXIT_SUCCESS
        case .help:
            print(usage)
            return EXIT_SUCCESS
        case .unknown(let command):
            FileHandle.standardError.write(Data("Unknown command: \(command)\n\n\(usage)\n".utf8))
            return EX_USAGE
        }
    }
}
