# ImageForge

ImageForge is a premium SwiftUI iOS app for fast, polished image conversion. It lets users import a photo, convert it to JPG, PNG, or HEIC, resize it with aspect ratio preserved, fine-tune JPG compression, preview the result, and export it with the native iOS share sheet.

The app is designed to feel native and smooth, with an Apple-style interface built around clean spacing, subtle motion, and a simple conversion flow.

## Features

- Import a single image with `PhotosPicker`
- Convert images to `JPG`, `PNG`, and `HEIC`
- Resize with preset widths or a custom width input
- Preserve aspect ratio during resizing
- Adjust JPG compression with a live quality slider
- Preview the converted result before exporting
- Share converted files with `UIActivityViewController`
- Save converted images directly to the Photos library
- Surface smart format suggestions based on the selected output type

## Built With

- SwiftUI
- MVVM architecture
- PhotosUI
- UIKit interoperability for sharing
- ImageIO and Core Graphics-backed image processing

## Project Structure

```text
ImageForge/
├── ImageForgeApp.swift
├── ContentView.swift
├── ImageConverterView.swift
├── ImageConverterViewModel.swift
├── ImageProcessingService.swift
└── ShareSheet.swift
```

## How It Works

1. The user selects an image with `PhotosPicker`.
2. The view model loads and normalizes the selected `UIImage`.
3. The processing service optionally resizes the image.
4. The image is converted into the selected output format.
5. A preview and temporary export file are generated.
6. The user can share the result or save it to Photos.

## Requirements

- Xcode 16 or newer
- iOS Simulator or a physical iPhone/iPad
- Full Xcode selected for command-line builds

If `xcodebuild` points at Command Line Tools instead of Xcode, switch it with:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

## Run Locally

Open the project in Xcode:

```bash
open ImageForge.xcodeproj
```

Then choose the `ImageForge` scheme, select an iPhone simulator, and run with `Cmd + R`.

You can also build from the command line:

```bash
xcodebuild \
  -project ImageForge.xcodeproj \
  -scheme ImageForge \
  -destination 'generic/platform=iOS Simulator' \
  build
```

## Permissions

ImageForge requests access for:

- Photo library reading so users can import an image
- Photo library add-only access so users can save converted output

These usage descriptions are defined in the Xcode project build settings.

## Notes

- HEIC export depends on system support from Apple frameworks.
- Generated export files are written to the temporary directory before sharing.
- The app is intentionally single-image focused to keep the experience fast and uncluttered.

## Future Improvements

- Batch conversion
- Drag and drop support on iPad
- Metadata preservation controls
- File size estimation before export
- Side-by-side original vs converted comparison

## License

This project is currently unlicensed. Add a license if you want to make reuse terms explicit on GitHub.
