## What's new

- **Text export** saves recognized text next to the searchable PDF. Open either result directly or reveal the batch in Finder.
- **Batch controls** let you add files while OCR runs, stop after the current file and retry failed inputs. The summary counts successes, failures and skipped files separately.
- **Existing text** can be processed again, skipped page by page or used to stop the current file. Italian and Spanish are now available.
- **Output protection** adds numbers to conflicting PDF and text filenames. In Place still replaces the original PDF after successful processing.
- The output log follows new messages, and errors explain how to handle unreadable PDFs and pages with existing text.

## Install

Download **ocrmypdf-gui-v0.9.zip** below for **Apple Silicon Macs running macOS 13.5 or later**. Install the OCR tools with Homebrew.

```sh
brew install ocrmypdf tesseract-lang
```

Quit the previous version, unzip the archive and move the app to Applications. The updated ZIP is signed with Developer ID and notarized by Apple. The notarization ticket is stapled to the app. If you downloaded the original ad hoc build, download this ZIP again. See the [README](https://github.com/nexusparadise/ocrmypdf-gui/blob/main/README.md) for build instructions.

SHA-256 for the ZIP is `ef49028685523495dbbb3a1797f92e605b4bef0d52a628601ad6abb6668067e3`.
