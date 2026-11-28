import Foundation
import HumbleCore

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("Usage: humble-inventory <SingleFile.html>\n".utf8))
    exit(64)
}
do {
    let inventory = try HumbleHTMLParser().parse(url: URL(fileURLWithPath: CommandLine.arguments[1]))
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    encoder.dateEncodingStrategy = .iso8601
    FileHandle.standardOutput.write(try encoder.encode(inventory))
    FileHandle.standardOutput.write(Data("\n".utf8))
} catch {
    FileHandle.standardError.write(Data("Import failed: \(error.localizedDescription)\n".utf8))
    exit(1)
}
