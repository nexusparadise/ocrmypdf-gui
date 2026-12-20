import Foundation

enum Shell {
    // Use individual arguments so filenames are never interpreted as shell syntax.
    static func executeOCR(_ arguments: [String], log: @escaping @MainActor (String) -> Void) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(filePath: "/usr/bin/env")
                process.arguments = ["ocrmypdf"] + arguments
                var environment = ProcessInfo.processInfo.environment
                let paths = environment["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
                environment["PATH"] = paths + ":/opt/homebrew/bin:/usr/local/bin:/opt/local/bin:/opt/local/sbin:/opt/X11/bin"
                process.environment = environment

                let pipe = Pipe()
                process.standardOutput = pipe
                process.standardError = pipe
                do {
                    try process.run()
                    // Drain both streams to EOF off the main thread, including the final diagnostic.
                    while true {
                        let data = pipe.fileHandleForReading.availableData
                        if data.isEmpty { break }
                        DispatchQueue.main.async { log(String(decoding: data, as: UTF8.self)) }
                    }
                    process.waitUntilExit()
                    let status = process.terminationStatus
                    guard status == 0 else {
                        let message: String
                        switch status {
                        case 2: message = "Could not read the PDF. Check that it opens, then retry."
                        case 6: message = "This PDF already has text. Choose Skip page or Force OCR, then retry."
                        case 127: message = "OCRMyPDF not found. Run brew install ocrmypdf."
                        default: message = "OCRMyPDF exited with code \(status). See the output log."
                        }
                        throw NSError(domain: "OCRMyPDF", code: Int(status),
                                      userInfo: [NSLocalizedDescriptionKey: message])
                    }
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
