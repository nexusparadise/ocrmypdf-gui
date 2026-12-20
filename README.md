# ocrmypdf-gui

Make scanned PDFs searchable on macOS with [OCRMyPDF](https://github.com/ocrmypdf/ocrmypdf). Drop a single document or a batch into the window to create searchable PDFs and optional plain-text files.

**[Download v0.9 for Apple Silicon](https://github.com/nexusparadise/ocrmypdf-gui/releases/download/v0.9/ocrmypdf-gui-v0.9.zip)** · macOS 13.5 or later · [Release notes](https://github.com/nexusparadise/ocrmypdf-gui/releases/tag/v0.9)

![ocrmypdf-gui v0.9 showing the PDF drop zone, output folder, OCR settings, language selection and output log](Screenshot.jpg)

## Install

1. Install [Homebrew](https://brew.sh/), then run the following command in Terminal.

   ```sh
   brew install ocrmypdf tesseract-lang
   ```

2. Download and unzip [ocrmypdf-gui-v0.9.zip](https://github.com/nexusparadise/ocrmypdf-gui/releases/download/v0.9/ocrmypdf-gui-v0.9.zip). Quit any earlier version and drag `ocrmypdf-gui.app` into Applications.
3. Launch the app from Applications. The v0.9 ZIP contains a **Developer ID signed and Apple-notarized** app for Apple Silicon. If you downloaded the earlier ad hoc build, download the ZIP again and replace the old app. You can also [build from source](#build-from-source).

## New in v0.9

- Save recognized text alongside each PDF and open it directly from the app.
- Choose how to handle pages that already have text. Italian and Spanish join the language list.
- Add files during processing, stop after the current file, or retry only failed documents.
- See separate success, failure and skipped counts. Numbered filenames preserve earlier outputs.

## Process PDFs

1. Choose your output folder, languages and OCR options **before** adding files. Settings persist between launches. Press ⌘, to open Settings and choose **Reset Settings** to restore defaults.
2. Drop local PDFs onto the window, click the drop zone to browse, or use Open With in Finder. Processing starts immediately. Additional files join the queue using the current batch’s settings.
3. Watch the file counter and log. **Stop After This File** lets the active file finish and skips the remaining queue.
4. **Open PDF** and **Open Text** open the latest successful result. **Show in Finder** selects all outputs from the batch. **Retry Failed** starts a new batch with just the failed inputs, using your current settings.

You can also run the OCR action from Shortcuts.

## Output and options

- By default, `Report.pdf` becomes `Report ocr.pdf` in Downloads. If a PDF or requested text file already exists, the app tries `Report ocr 2`, then `Report ocr 3`, and so on.
- **In Place** replaces the original after successful processing. Keep a backup of important documents. Existing text files still receive collision protection.
- **Export Text** writes a UTF-8 `.txt` file with text recognized during this run. Skipped pages get a marker in place of their existing text.
- For pages with existing text, **Force OCR** rasterizes and recognizes them again, **Skip page** preserves them, and **Stop file** stops processing that document. Other queued files continue.
- **Rotate Pages** corrects orientation, **Deskew** straightens tilted scans, and **Clean** removes noise before recognition. **Compress** enables lossy optimization. Turn off **PDF/A** for standard PDF output.
- English and German are selected by default. Chinese (simplified and traditional), Dutch, French, Italian, Polish, Portuguese and Spanish are also available. Check installed language data with `tesseract --list-langs`.

## Build from source

Open `ocrmypdf-gui.xcodeproj` in Xcode, choose a signing team if needed and press ⌘R. The app has no Swift package dependencies. The command-line tools listed under [Install](#install) are still required.

## Test

Run the following from the project root with Xcode and OCRMyPDF installed. The smoke test creates temporary PDFs and exercises the actual OCR engine, text export, filename conflicts, mixed results, in-place processing and stopping a batch.

```sh
swiftc ocrmypdf-gui/{OCRTask,OCRLanguageOptions,Shell}.swift Tests/Smoke.swift -o /tmp/ocrmypdf-gui-smoke
/tmp/ocrmypdf-gui-smoke
```

## License

Free to use.

## Author

- Created by Ralf Eisenreich on December 27, 2025.
- Icons used from User PDDD (https://github.com/pddd/GUI4OCRMyPDF). Thank you!

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Acknowledgments

- Built on top of [OCRMyPDF](https://github.com/ocrmypdf/ocrmypdf)
- Uses [Tesseract OCR](https://github.com/tesseract-ocr/tesseract) for text recognition

