//
//  DropZoneView.swift
//  ocrmypdf-gui
//
//  Created by Ralf Eisenreich on 27.12.25.
//

import SwiftUI
import UniformTypeIdentifiers

struct DropZoneView: View {
    @ObservedObject var ocrTask: OCRTask
    @State private var isTargeted = false
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(isTargeted ? Color.accentColor.opacity(0.1) : Color.secondary.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(
                            isTargeted ? Color.accentColor : Color.secondary.opacity(0.3),
                            style: StrokeStyle(lineWidth: isTargeted ? 3 : 2, dash: [10, 5])
                        )
                )

            
            VStack(spacing: 12) {
                Image(systemName: isTargeted ? "doc.badge.plus.fill" : "doc.badge.plus")
                    .font(.system(size: 48))
                    .foregroundColor(isTargeted ? .accentColor : .secondary)
                
                Text(isTargeted ? "Drop PDF(s) here" : "Drag PDF(s) here or click to select")
                    .font(.headline)
                    .foregroundColor(isTargeted ? .accentColor : .primary)
                
                if !isTargeted {
                    Text("Drop one or more PDF files to start OCR processing")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 16)
        }
        .frame(minHeight: 140)
        .contentShape(Rectangle())
        .onTapGesture {
            ocrTask.selectFileAndRunOcrTask()
        }
        .dropDestination(for: URL.self) { urls, _ in
            let files = urls.filter { $0.isFileURL && $0.pathExtension.lowercased() == "pdf" }
            guard !files.isEmpty else { return false }
            ocrTask.enqueue(files)
            return true
        } isTargeted: { isTargeted = $0 }
    }
}
