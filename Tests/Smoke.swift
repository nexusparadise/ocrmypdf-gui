import AppKit
import PDFKit

@main
struct Smoke {
    @MainActor
    static func main() async throws {
        let manager = FileManager.default
        let dir = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try manager.createDirectory(at: dir, withIntermediateDirectories: false)
        defer { try? manager.removeItem(at: dir) }

        let source = dir.appendingPathComponent("Test's $file;[1].pdf")
        let bad = dir.appendingPathComponent("broken.pdf")
        try Data("invalid".utf8).write(to: bad)
        var box = CGRect(x: 0, y: 0, width: 612, height: 792)
        let context = CGContext(source as CFURL, mediaBox: &box, nil)!
        context.beginPDFPage(nil)
        context.textPosition = CGPoint(x: 45, y: 600)
        let line = NSAttributedString(string: "Document number 12345", attributes: [
            .font: CTFontCreateWithName("Helvetica" as CFString, 30, nil)
        ])
        CTLineDraw(CTLineCreateWithAttributedString(line), context)
        context.endPDFPage()
        context.closePDF()
        let original = try Data(contentsOf: source)

        let defaults = UserDefaults.standard
        var settings: [String: Any] = ["outputFolder": dir.absoluteString, "exportText": true,
                                      "OCRLanguageOptions": "[\"eng\"]", "inPlace": false]
        defaults.setVolatileDomain(settings, forName: UserDefaults.argumentDomain)
        let options = OCROptions()
        let first = options.destinations(for: source)
        try Data("existing".utf8).write(to: first.text!)
        let task = OCRTask()
        task.enqueue([bad, source])
        while task.isRunning { try await Task.sleep(for: .milliseconds(50)) }
        print(task.output, task.statusMessage)
        precondition(task.failed == [bad] && task.results.count == 1)
        let result = task.results[0]
        precondition(result.pdf.lastPathComponent.hasSuffix("ocr 2.pdf"))
        let recognized = try String(contentsOf: result.text!, encoding: .utf8)
        let preserved = try String(contentsOf: first.text!, encoding: .utf8)
        let unchanged = try Data(contentsOf: source)
        precondition(preserved == "existing" && original == unchanged)
        precondition(recognized.contains("12345") && PDFDocument(url: result.pdf)?.pageCount == 1)
        precondition(options.destinations(for: source).pdf.lastPathComponent.hasSuffix("ocr 3.pdf"))

        settings["inPlace"] = true
        settings["forceOCR"] = false
        settings["skipText"] = true
        settings["exportText"] = false
        defaults.setVolatileDomain(settings, forName: UserDefaults.argumentDomain)
        let skip = OCROptions()
        precondition(skip.arguments.contains("--skip-text") && !skip.arguments.contains("--force-ocr"))
        task.enqueue([source, bad])
        while task.currentFileIndex == 0 { await Task.yield() }
        task.stopAfterCurrent()
        while task.isRunning { try await Task.sleep(for: .milliseconds(50)) }
        print(task.output, task.statusMessage)
        precondition(task.results.first?.pdf == source && task.failed.isEmpty && task.stopped)
        precondition(PDFDocument(url: source)?.string?.contains("12345") == true)
        let leftovers = try manager.contentsOfDirectory(atPath: dir.path)
        precondition(!leftovers.contains { $0.hasPrefix(".ocr-") })
        print("Smoke checks passed")
    }
}
