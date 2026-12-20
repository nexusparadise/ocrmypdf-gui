import SwiftUI

struct MultiSelector: View {
    @Binding var selected: [String]
    @State private var showingLanguages = false

    var body: some View {
        LabeledContent("Languages") {
            let names = selected.compactMap { OCRLanguageOptions.languages[$0] }
            Button(names.isEmpty ? "English (default)" : ListFormatter.localizedString(byJoining: names)) {
                showingLanguages = true
            }
            .sheet(isPresented: $showingLanguages) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("OCR Languages").font(.headline)
                    ForEach(OCRLanguageOptions.languages.sorted { $0.value < $1.value }, id: \.key) { code, name in
                        Toggle(name, isOn: Binding(
                            get: { selected.contains(code) },
                            set: { enabled in
                                if enabled { selected.append(code) }
                                else { selected.removeAll { $0 == code } }
                            }
                        ))
                    }
                    Button("Done") { showingLanguages = false }.keyboardShortcut(.defaultAction)
                }
                .padding(24)
            }
        }
    }
}
