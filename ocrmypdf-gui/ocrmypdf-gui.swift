//
//  ocrmypdf-gui.swift
//  ocrmypdf-gui
//
//  Created by Ralf Eisenreich on 27.12.25.
//

import SwiftUI
import UniformTypeIdentifiers
import AppIntents

@main
struct OCRMyPDFGUIApp: App {
    @StateObject private var ocrTask = OCRTask()
    
    var body: some Scene {
        WindowGroup {
            ContentView(ocrTask: ocrTask)
                .frame(minWidth: 620, idealWidth: 1000, maxWidth: .infinity, minHeight: 550, idealHeight: 1100, maxHeight: .infinity)
                .onOpenURL { ocrTask.enqueue([$0]) }
        }
        
#if os(macOS)
        Settings {
            SettingsView(ocrTask: ocrTask)
        }
#endif
    }
}

// MARK: - Siri & Shortcuts Integration
struct HelpMeOCRMyPDFIntent: AppIntent {
    static var title: LocalizedStringResource = "Help me ocr my PDF"
    
    static var description = IntentDescription("Runs OCR on your pdf")
    
    @Parameter(title: "Source PDF")
    var sourcePDF: URL
    
    @MainActor
    func perform() async throws -> some IntentResult {
        // Create OCRTask on main actor since it's @MainActor isolated
        let task = OCRTask()
        try await task.process(sourcePDF, options: OCROptions())
        return .result()
    }
}

