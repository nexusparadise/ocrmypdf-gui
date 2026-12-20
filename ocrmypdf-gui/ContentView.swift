//
//  ContentView.swift
//  ocrmypdf-gui
//
//  Created by Ralf Eisenreich on 27.12.25.
//

import SwiftUI
import Foundation

struct ContentView: View {

    @ObservedObject var ocrTask: OCRTask
    @State private var showInstallInstructions = false

    var body: some View {
        VStack(spacing: 0) {
            // App Title Bar with Glass Effect
            HStack {
                Text("ocrmypdf-gui")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button(action: {
                    showInstallInstructions.toggle()
                }) {
                    Label("Install ocrmypdf", systemImage: "info.circle")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            }
            .padding()
            .background(.ultraThinMaterial)

            Divider()

            ScrollView {
                VStack(spacing: 16) {
                    // Installation Instructions (if needed)
                    if showInstallInstructions {
                        InstallationInstructionsView()
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    ProcessStatusView(task: ocrTask)
                    DropZoneView(ocrTask: ocrTask)
                    OutputFolderView()
                        .disabled(ocrTask.isRunning)
                        .padding()
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 10) {
                        Label("OCR Settings", systemImage: "gearshape.fill").font(.headline)
                        CompactSettingsView().disabled(ocrTask.isRunning)
                    }
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                    if let error = ocrTask.errorMessage {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                            .textSelection(.enabled)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Output Log", systemImage: "text.bubble").font(.headline)
                            Spacer()
                            if !ocrTask.isRunning {
                                if let latest = ocrTask.results.last {
                                    Button("Open PDF") { NSWorkspace.shared.open(latest.pdf) }
                                        .help(latest.pdf.path)
                                    if let text = latest.text {
                                        Button("Open Text") { NSWorkspace.shared.open(text) }
                                    }
                                    Button("Show in Finder") {
                                        NSWorkspace.shared.activateFileViewerSelecting(
                                            ocrTask.results.flatMap { [$0.pdf, $0.text].compactMap { $0 } }
                                        )
                                    }
                                }
                                if !ocrTask.failed.isEmpty {
                                    Button("Retry Failed (\(ocrTask.failed.count))") {
                                        ocrTask.enqueue(ocrTask.failed)
                                    }
                                }
                            }
                        }
                        SelectableText(text: ocrTask.output.isEmpty ? "No output yet…" : ocrTask.output)
                            .frame(minHeight: 200, maxHeight: 400)
                    }
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
                .padding(20)
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
    }
}

struct ProcessStatusView: View {
    @ObservedObject var task: OCRTask

    var body: some View {
        HStack(spacing: 12) {
            if task.isRunning {
                ProgressView().controlSize(.small)
                VStack(alignment: .leading) {
                    Text(task.statusMessage).lineLimit(1).truncationMode(.middle)
                    if task.totalFiles > 1 {
                        ProgressView(value: Double(max(0, task.currentFileIndex - 1)), total: Double(task.totalFiles))
                    }
                }
                Spacer()
                Text("\(task.currentFileIndex) of \(task.totalFiles)").monospacedDigit()
                if task.stopped {
                    Text("Stopping…")
                } else if task.currentFileIndex < task.totalFiles {
                    Button("Stop After This File") { task.stopAfterCurrent() }
                }
            } else {
                let warning = task.stopped || !task.failed.isEmpty
                Image(systemName: warning ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                    .foregroundColor(warning ? .orange : .green)
                Text(task.statusMessage)
                Spacer()
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(12)
    }
}

// Selectable Text View with Live Updates
struct SelectableText: NSViewRepresentable {
    let text: String

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        let textView = NSTextView()

        textView.isEditable = false
        textView.isSelectable = true
        textView.font = NSFont.monospacedSystemFont(ofSize: NSFont.smallSystemFontSize, weight: .regular)
        textView.backgroundColor = .clear
        textView.textColor = .labelColor
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.containerSize = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)

        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder

        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? NSTextView else { return }

        guard textView.string != text else { return }
        // The outer SwiftUI scroll view may clip the log. Measure the inner viewport only.
        let viewport = nsView.contentView.bounds
        let follow = !text.hasPrefix(textView.string) || viewport.maxY >= textView.bounds.maxY - 10
        textView.string = text
        if follow {
            textView.scrollToEndOfDocument(nil)
        } else {
            nsView.contentView.scroll(to: viewport.origin)
        }
    }
}

// Shared by the main window and Settings
struct CompactSettingsView: View {
    @AppStorage("outputPDFA") var outputPDFA = true
    @AppStorage("inPlace") var inPlace = false
    @AppStorage("exportText") var exportText = false
    @AppStorage("skipText") var skipText = false
    @AppStorage("deskew") var deskew = true
    @AppStorage("rotatePages") var rotatePages = true
    @AppStorage("forceOCR") var forceOCR = true
    @AppStorage("clean") var clean = true
    @AppStorage("compressPDF") var compressPDF = false
    @AppStorage("OCRLanguageOptions") var oOCRLanguageOptions = OCRLanguageOptions()

    var body: some View {
        VStack(spacing: 8) {
            // 3-Column Toggle Grid for more compact layout
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 4),
                GridItem(.flexible(), spacing: 4),
                GridItem(.flexible(), spacing: 4)
            ], spacing: 6) {
                CompactToggle(label: "PDF/A", isOn: $outputPDFA)
                CompactToggle(label: "In Place", isOn: $inPlace)
                CompactToggle(label: "Deskew", isOn: $deskew)
                CompactToggle(label: "Rotate Pages", isOn: $rotatePages)
                CompactToggle(label: "Export Text", isOn: $exportText)
                    .help("Save recognized text as a .txt file next to the PDF. Skipped pages are marked in the text file.")
                CompactToggle(label: "Clean", isOn: $clean)
                CompactToggle(label: "Compress", isOn: $compressPDF)
            }

            Picker("Pages with text", selection: Binding(
                get: { forceOCR ? "force" : (skipText ? "skip" : "stop") },
                set: { forceOCR = $0 == "force"; skipText = $0 == "skip" }
            )) {
                Text("Force OCR").tag("force")
                Text("Skip page").tag("skip")
                Text("Stop file").tag("stop")
            }
            .pickerStyle(.segmented)

            Divider()
                .padding(.vertical, 2)

            // Language Selection
            MultiSelector(selected: $oOCRLanguageOptions.selected)
        }
    }
}

// Compact Toggle Component
struct CompactToggle: View {
    let label: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 6) {
            Toggle(label, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
            Text(label)
                .font(.system(.caption2))
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(6)
    }
}

struct InstallationInstructionsView: View {
    @State private var copiedOcrmypdf = false
    @State private var copiedTesseract = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.blue)
                Text("Install Dependencies")
                    .font(.headline)
                Spacer()
            }

            Text("To use this app, you need to install ocrmypdf and tesseract-lang via Homebrew:")
                .font(.subheadline)
                .foregroundColor(.secondary)

            VStack(spacing: 8) {
                HStack {
                    Text("brew install ocrmypdf")
                        .font(.system(.body, design: .monospaced))
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(6)
                    Button(action: {
                        let pasteboard = NSPasteboard.general
                        pasteboard.clearContents()
                        pasteboard.setString("brew install ocrmypdf", forType: .string)
                        copiedOcrmypdf = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            copiedOcrmypdf = false
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: copiedOcrmypdf ? "checkmark" : "doc.on.doc")
                            Text(copiedOcrmypdf ? "Copied!" : "Copy")
                        }
                        .font(.caption)
                    }
                    .buttonStyle(.borderless)
                }

                HStack {
                    Text("brew install tesseract-lang")
                        .font(.system(.body, design: .monospaced))
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(6)
                    Button(action: {
                        let pasteboard = NSPasteboard.general
                        pasteboard.clearContents()
                        pasteboard.setString("brew install tesseract-lang", forType: .string)
                        copiedTesseract = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            copiedTesseract = false
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: copiedTesseract ? "checkmark" : "doc.on.doc")
                            Text(copiedTesseract ? "Copied!" : "Copy")
                        }
                        .font(.caption)
                    }
                    .buttonStyle(.borderless)
                }
            }

            Text("After installation, restart this app and try processing a PDF.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(12)
        .padding(.horizontal, 24)
    }
}

struct ContentView_Previews: PreviewProvider {
    @StateObject static var ocrTask = OCRTask()

    static var previews: some View {
        ContentView(ocrTask: ocrTask)
    }
}

