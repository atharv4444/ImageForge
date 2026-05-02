//
//  ImageConverterView.swift
//  ImageForge
//
//  Created by Atharv Singh Baghel on 02/05/26.
//

import PhotosUI
import SwiftUI

@MainActor
struct ImageConverterView: View {
    @StateObject private var viewModel = ImageConverterViewModel()
    @State private var pressedButton: String?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 22) {
                        imagePreviewSection
                        formatSection
                        resizeSection
                        compressionSection
                        convertButton
                        resultSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 96)
                }
                .background(Color(.systemBackground))
                .navigationTitle("ImageForge")
                .toolbarTitleDisplayMode(.large)
                .sheet(isPresented: $viewModel.isShareSheetPresented) {
                    if let url = viewModel.convertedAsset?.url {
                        ShareSheet(activityItems: [url])
                            .presentationDetents([.medium, .large])
                    }
                }
                .alert("ImageForge", isPresented: $viewModel.isAlertPresented) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text(viewModel.alertMessage)
                }

                if let toastMessage = viewModel.toastMessage {
                    ToastView(message: toastMessage)
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.42, dampingFraction: 0.82), value: viewModel.selectedImage != nil)
            .animation(.spring(response: 0.38, dampingFraction: 0.84), value: viewModel.convertedAsset?.id)
            .animation(.easeInOut(duration: 0.22), value: viewModel.toastMessage)
        }
    }

    private var imagePreviewSection: some View {
        let selectedImage = viewModel.selectedImage

        return VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Image Preview", subtitle: viewModel.originalImageDetails)

            PhotosPicker(selection: $viewModel.selectedPhotoItem, matching: .images) {
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                        .shadow(color: Color.black.opacity(0.06), radius: 18, y: 8)

                    if let image = selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .frame(height: 280)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    } else {
                        VStack(spacing: 12) {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.system(size: 42, weight: .regular))
                                .foregroundStyle(.blue)

                            VStack(spacing: 4) {
                                Text("Select an Image")
                                    .font(.headline)
                                Text("JPG, PNG, HEIC and more")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 280)
                    }
                }
                .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private var formatSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Format", subtitle: "Choose your output type")

            HStack(spacing: 8) {
                ForEach(OutputFormat.allCases) { format in
                    FormatPill(
                        title: format.rawValue,
                        isSelected: viewModel.selectedFormat == format
                    ) {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                            viewModel.selectedFormat = format
                        }
                    }
                }
            }
            .padding(6)
            .background(Color(.secondarySystemBackground), in: Capsule())

            Label(viewModel.selectedFormat.smartSuggestion, systemImage: "sparkles")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.selectedFormat)
    }

    private var resizeSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Resize", subtitle: "Aspect ratio is preserved")

            VStack(spacing: 10) {
                ForEach(ResizeOption.allCases) { option in
                    ResizeOptionRow(
                        option: option,
                        isSelected: viewModel.selectedResizeOption == option
                    ) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            viewModel.selectedResizeOption = option
                        }
                    }
                }

                if viewModel.selectedResizeOption == .custom {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.left.and.right")
                            .foregroundStyle(.secondary)
                        TextField("Width in pixels", text: $viewModel.customWidthText)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.plain)
                    }
                    .padding(14)
                    .background(Color(.tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    @ViewBuilder
    private var compressionSection: some View {
        if viewModel.selectedFormat == .jpg {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Compression", subtitle: "JPG quality")

                VStack(spacing: 12) {
                    HStack {
                        Text("Quality")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(viewModel.compressionPercentage)
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    Slider(value: $viewModel.compressionQuality, in: 0.1...1.0)
                        .tint(.blue)
                }
                .padding(16)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .transition(.opacity.combined(with: .scale(scale: 0.98)))
        }
    }

    private var convertButton: some View {
        Button {
            Task {
                await viewModel.convertImage()
            }
        } label: {
            HStack(spacing: 10) {
                if viewModel.isConverting {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "wand.and.stars")
                }

                Text(viewModel.isConverting ? "Converting..." : "Convert Image")
                    .fontWeight(.semibold)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(viewModel.canConvert ? Color.blue : Color.gray.opacity(0.55), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: viewModel.canConvert ? Color.blue.opacity(0.26) : .clear, radius: 16, y: 8)
            .scaleEffect(pressedButton == "convert" ? 0.97 : 1)
        }
        .disabled(!viewModel.canConvert || viewModel.isConverting)
        .buttonStyle(.plain)
        .simultaneousGesture(pressGesture(id: "convert"))
        .animation(.spring(response: 0.22, dampingFraction: 0.68), value: pressedButton)
    }

    @ViewBuilder
    private var resultSection: some View {
        if let asset = viewModel.convertedAsset {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Result", subtitle: asset.details)

                Image(uiImage: asset.previewImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(height: 260)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: Color.black.opacity(0.06), radius: 18, y: 8)
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))

                HStack(spacing: 12) {
                    ActionButton(
                        title: "Share",
                        systemImage: "square.and.arrow.up",
                        tint: .blue,
                        isPressed: pressedButton == "share"
                    ) {
                        viewModel.isShareSheetPresented = true
                    }
                    .simultaneousGesture(pressGesture(id: "share"))

                    ActionButton(
                        title: "Save",
                        systemImage: "square.and.arrow.down",
                        tint: .green,
                        isPressed: pressedButton == "save"
                    ) {
                        Task {
                            await viewModel.saveConvertedImageToPhotos()
                        }
                    }
                    .simultaneousGesture(pressGesture(id: "save"))
                }
            }
        }
    }

    private func pressGesture(id: String) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { _ in pressedButton = id }
            .onEnded { _ in pressedButton = nil }
    }
}

private struct SectionHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .lastTextBaseline) {
            Text(title)
                .font(.title3.weight(.bold))
            Spacer()
            Text(subtitle)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }
}

private struct FormatPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? .white : .primary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(Color.blue)
                            .shadow(color: Color.blue.opacity(0.28), radius: 8, y: 4)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
        }
        .buttonStyle(.plain)
    }
}

private struct ResizeOptionRow: View {
    let option: ResizeOption
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? .blue : .secondary)
                    .font(.title3)

                VStack(alignment: .leading, spacing: 2) {
                    Text(option.title)
                        .font(.subheadline.weight(.semibold))
                    Text(option.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding(12)
            .background(isSelected ? Color.blue.opacity(0.08) : Color.clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct ActionButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    let isPressed: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(tint.opacity(0.16), lineWidth: 1)
                }
                .scaleEffect(isPressed ? 0.97 : 1)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.22, dampingFraction: 0.68), value: isPressed)
    }
}

private struct ToastView: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "checkmark.circle.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.black.opacity(0.82), in: Capsule())
            .shadow(color: Color.black.opacity(0.16), radius: 14, y: 8)
    }
}

#Preview {
    ImageConverterView()
}
