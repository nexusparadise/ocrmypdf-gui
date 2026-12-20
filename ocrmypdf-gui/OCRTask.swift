import SwiftUI
import UniformTypeIdentifiers

struct OCROptions {
    let inPlace: Bool
    let folder: URL
    let exportText: Bool
    let arguments: [String]

    init(defaults: UserDefaults = .standard) {
        func enabled(_ key: String) -> Bool { defaults.object(forKey: key) as? Bool ?? true }
        inPlace = defaults.bool(forKey: "inPlace")
        exportText = defaults.bool(forKey: "exportText")
        let custom = defaults.string(forKey: "outputFolder").flatMap(URL.init(string:))
        folder = custom.flatMap { $0.isFileURL ? $0 : nil } ?? .downloadsDirectory

        let languages = defaults.string(forKey: "OCRLanguageOptions")
            .flatMap(OCRLanguageOptions.init(rawValue:)) ?? OCRLanguageOptions()
        var args = ["--output-type", enabled("outputPDFA") ? "pdfa" : "pdf"]
        if !languages.selected.isEmpty { args += ["-l", languages.selected.joined(separator: "+")] }
        if enabled("rotatePages") { args.append("--rotate-pages") }
        if enabled("deskew") { args.append("--deskew") }
        if enabled("forceOCR") { args.append("--force-ocr") }
        else if defaults.bool(forKey: "skipText") { args.append("--skip-text") }
        if enabled("clean") { args.append("--clean") }
        if defaults.bool(forKey: "compressPDF") { args += ["--optimize", "2"] }
        arguments = args
    }

    func destinations(for source: URL) -> (pdf: URL, text: URL?) {
        let base = source.deletingPathExtension().lastPathComponent
        let directory = inPlace ? source.deletingLastPathComponent() : folder
        var index = 1
        while true {
            let suffix = index == 1 ? "" : " \(index)"
            let name = base + (inPlace ? "" : " ocr") + suffix
            let pdf = inPlace ? source : directory.appendingPathComponent(name + "." + source.pathExtension)
            let text = directory.appendingPathComponent(name + ".txt")
            if (inPlace || !FileManager.default.fileExists(atPath: pdf.path)) &&
                (!exportText || !FileManager.default.fileExists(atPath: text.path)) {
                return (pdf, exportText ? text : nil)
            }
            index += 1
        }
    }
}

@MainActor
final class OCRTask: ObservableObject {
    @Published private(set) var isRunning = false
    @Published private(set) var statusMessage = "Ready"
    @Published private(set) var currentFileIndex = 0
    @Published private(set) var totalFiles = 0
    @Published private(set) var output = ""
    @Published private(set) var errorMessage: String?
    @Published private(set) var results: [(pdf: URL, text: URL?)] = []
    @Published private(set) var failed: [URL] = []
    @Published private(set) var stopped = false
    private var queue: [URL] = []

    func selectFileAndRunOcrTask() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = true
        if panel.runModal() == .OK { enqueue(panel.urls) }
    }

    func enqueue(_ files: [URL]) {
        guard !files.isEmpty else { return }
        if isRunning {
            queue.append(contentsOf: files)
            totalFiles = queue.count
            stopped = false
            return
        }
        queue = files
        totalFiles = queue.count
        currentFileIndex = 0
        stopped = false
        isRunning = true
        results = []
        failed = []
        errorMessage = nil
        output = ""
        let options = OCROptions()
        Task { await runBatch(options) }
    }

    func stopAfterCurrent() {
        stopped = true
        queue.removeSubrange(currentFileIndex...)
    }

    private func runBatch(_ options: OCROptions) async {
        while currentFileIndex < queue.count {
            let source = queue[currentFileIndex]
            currentFileIndex += 1
            statusMessage = source.lastPathComponent
            output += "\n▶ \(statusMessage)\n"
            do {
                try await process(source, options: options)
            } catch {
                failed.append(source)
                errorMessage = "\(source.lastPathComponent) — \(error.localizedDescription)"
                output += "\n\(errorMessage ?? "")\n"
            }
        }
        let summary = "\(results.count) succeeded · \(failed.count) failed"
        statusMessage = stopped ? "\(summary) · \(totalFiles - currentFileIndex) skipped" : summary
        queue = []
        isRunning = false
    }

    func process(_ source: URL, options: OCROptions) async throws {
        guard source.isFileURL, source.pathExtension.lowercased() == "pdf" else {
            throw CocoaError(.fileReadUnsupportedScheme)
        }
        let result = options.destinations(for: source)
        let manager = FileManager.default
        // Stage on the destination volume. A failed OCR must not leave a partial result.
        let staging = result.pdf.deletingLastPathComponent().appendingPathComponent(".ocr-\(UUID())")
        try manager.createDirectory(at: staging, withIntermediateDirectories: false)
        defer { try? manager.removeItem(at: staging) }
        let pdf = staging.appendingPathComponent("output.pdf")
        let text = staging.appendingPathComponent("output.txt")
        var args = options.arguments
        if result.text != nil { args += ["--sidecar", text.path] }
        try await Shell.executeOCR(args + [source.path, pdf.path]) { [weak self] chunk in
            self?.output += chunk
        }
        if let destination = result.text { try manager.moveItem(at: text, to: destination) }
        do {
            if options.inPlace {
                _ = try manager.replaceItemAt(source, withItemAt: pdf)
            } else {
                try manager.moveItem(at: pdf, to: result.pdf)
            }
        } catch {
            if let destination = result.text { try? manager.removeItem(at: destination) }
            throw error
        }
        results.append(result)
        output += "\nSaved \(result.pdf.path)\n"
        if let text = result.text { output += "Saved \(text.path)\n" }
    }
}
