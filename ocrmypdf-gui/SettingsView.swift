import SwiftUI

struct SettingsView: View {
    @ObservedObject var ocrTask: OCRTask

    var body: some View {
        VStack(spacing: 16) {
            OutputFolderView()
            CompactSettingsView()
            Button("Reset Settings") {
                for key in ["outputPDFA", "inPlace", "deskew", "rotatePages", "forceOCR",
                            "skipText", "clean", "compressPDF", "exportText", "outputFolder",
                            "OCRLanguageOptions"] {
                    UserDefaults.standard.removeObject(forKey: key)
                }
            }
        }
        .disabled(ocrTask.isRunning)
        .padding(20)
        .frame(width: 560)
    }
}

struct OutputFolderView: View {
    @AppStorage("outputFolder") private var folder = ""
    @AppStorage("inPlace") private var inPlace = false

    var body: some View {
        HStack {
            if inPlace {
                Label("In Place replaces each original PDF.", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            } else {
                Label("Output Folder", systemImage: "folder")
                Spacer()
                let url = URL(string: folder) ?? .downloadsDirectory
                Text(url.lastPathComponent).lineLimit(1).help(url.path)
                Button("Change…") {
                    let panel = NSOpenPanel()
                    panel.canChooseDirectories = true
                    panel.canChooseFiles = false
                    panel.canCreateDirectories = true
                    if panel.runModal() == .OK, let url = panel.url {
                        folder = url.absoluteString
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
