import SwiftUI
import UIKit
import AVFoundation
import VisionKit
import Vision
import PhotosUI

enum ScanMode {
    /// Scan the face of a physical card — recognizes text and all code types simultaneously.
    case card
    /// Scan a standalone barcode or QR code — all symbologies, no text recognition so
    /// surrounding copy doesn't create noise.
    case code
}

struct CardScannerView: View {
    var scanMode: ScanMode
    var onScanResult: (ScanResult) -> Void
    var onManualEntry: () -> Void

    @State private var permissionStatus: AVAuthorizationStatus = .notDetermined
    @State private var latestResult: ScanResult = ScanResult()
    @State private var hasResult = false
    @State private var selectedItem: PhotosPickerItem? = nil
    @State private var isCapturing = false
    @State private var captureController = ScannerCaptureController()

    private static let uiTestingArgs = ["UI_TESTING", "UI_TESTING_WITH_CARDS",
                                         "UI_TESTING_MOCK_SCAN", "UI_TESTING_CAMERA_DENIED"]
    private var isUITesting: Bool {
        Self.uiTestingArgs.contains(where: { CommandLine.arguments.contains($0) })
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if isUITesting || permissionStatus == .denied || permissionStatus == .restricted {
                permissionDeniedView
            } else {
                DataScannerRepresentable(
                    scanMode: scanMode,
                    captureController: captureController,
                    onItemsUpdate: { items in
                        let result = OCRExtractionService.extract(from: items)
                        latestResult = result
                        hasResult = !result.merchantName.isEmpty || !result.rawCardNumber.isEmpty || !result.barcodes.isEmpty
                    }
                )
                .ignoresSafeArea()

                if scanMode == .card {
                    CardGuideOverlay()
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }

                VStack(spacing: 12) {
                    if hasResult {
                        Button {
                            useCard()
                        } label: {
                            if isCapturing {
                                ProgressView()
                                    .tint(DesignTokens.Color.onAccent)
                            } else {
                                Text("Use This Card")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(DesignTokens.Color.accent)
                        .disabled(isCapturing)
                    }

                    HStack(spacing: 16) {
                        PhotosPicker(
                            selection: $selectedItem,
                            matching: .images,
                            photoLibrary: .shared()
                        ) {
                            Label("Choose Photo", systemImage: "photo.on.rectangle")
                        }
                        .buttonStyle(.bordered)
                        .tint(DesignTokens.Color.accent)
                        .accessibilityIdentifier("scanner-import-photo-button")

                        Button("Enter Manually") {
                            onManualEntry()
                        }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("scanner-enter-manually-button")
                    }
                }
                .padding(.bottom, 48)
            }
        }
        .onAppear { checkPermission() }
        .onChange(of: selectedItem) { newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    let backupData = CardImageCropper.downscaled(image).jpegData(compressionQuality: 0.8)
                    OCRExtractionService.extract(from: image) { result in
                        var withImage = result
                        withImage.capturedImageData = backupData
                        onScanResult(withImage)
                    }
                }
            }
        }
    }

    /// Snapshots the camera frame (cropped to the card guide) before handing the
    /// scan result off, so the saved card keeps a photo of the physical card.
    private func useCard() {
        guard scanMode == .card else {
            onScanResult(latestResult)
            return
        }
        isCapturing = true
        Task { @MainActor in
            var result = latestResult
            result.capturedImageData = await captureController.captureCardImage()
            isCapturing = false
            onScanResult(result)
        }
    }

    private func checkPermission() {
        let uiTestingArgs = ["UI_TESTING", "UI_TESTING_WITH_CARDS", "UI_TESTING_MOCK_SCAN", "UI_TESTING_CAMERA_DENIED"]
        if uiTestingArgs.contains(where: { CommandLine.arguments.contains($0) }) { return }
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    permissionStatus = granted ? .authorized : .denied
                }
            }
        } else {
            permissionStatus = status
        }
    }

    private var permissionDeniedView: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "camera.slash")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("Camera Access Required")
                .font(.title2.bold())
            Text("Allow camera access in Settings to scan gift cards, or enter card details manually.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignTokens.Color.accent)
            .accessibilityIdentifier("scanner-open-settings-button")

            HStack(spacing: 16) {
                PhotosPicker(
                    selection: $selectedItem,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    Label("Choose Photo", systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.bordered)
                .tint(DesignTokens.Color.accent)
                .accessibilityIdentifier("scanner-import-photo-button")

                Button("Enter Manually") {
                    onManualEntry()
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("scanner-enter-manually-button")
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("scanner-permission-denied-view")
    }
}

// MARK: - Card guide

/// The on-screen framing guide for card scans: a standard gift-card outline
/// (ISO/IEC 7810 ID-1, 85.6 × 54 mm) centered in the camera view. The same
/// rect is used to crop the captured photo, so what the user frames is
/// exactly what gets saved.
enum CardGuide {
    static let aspectRatio: CGFloat = 85.6 / 53.98
    static let cornerRadius: CGFloat = 20

    static func rect(in size: CGSize) -> CGRect {
        let width = min(size.width - 56, 400)
        let height = width / aspectRatio
        // Sit slightly above center so the guide clears the button cluster
        // pinned to the bottom of the screen.
        return CGRect(x: (size.width - width) / 2,
                      y: (size.height - height) / 2 - 40,
                      width: width,
                      height: height)
    }
}

private struct CardGuideOverlay: View {
    var body: some View {
        GeometryReader { geo in
            let rect = CardGuide.rect(in: geo.size)

            ZStack {
                // Dim everything outside the guide; the card window stays clear.
                Color.black.opacity(0.35)
                    .overlay(
                        RoundedRectangle(cornerRadius: CardGuide.cornerRadius, style: .continuous)
                            .frame(width: rect.width, height: rect.height)
                            .position(x: rect.midX, y: rect.midY)
                            .blendMode(.destinationOut)
                    )
                    .compositingGroup()

                RoundedRectangle(cornerRadius: CardGuide.cornerRadius, style: .continuous)
                    .stroke(.white.opacity(0.9), lineWidth: 2.5)
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)

                Text("Center your card in the frame")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(.black.opacity(0.5)))
                    .position(x: rect.midX, y: rect.minY - 28)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Photo capture

/// Bridges the SwiftUI layer to the live `DataScannerViewController` so the
/// "Use This Card" button can snapshot the camera feed. Held in `@State` so it
/// survives view-struct re-creation.
final class ScannerCaptureController {
    weak var scanner: DataScannerViewController?

    /// Captures the current frame, crops it to the card guide, and returns
    /// JPEG data sized for storage. `nil` when capture fails — saving the card
    /// proceeds without a photo rather than blocking the user.
    @MainActor
    func captureCardImage() async -> Data? {
        guard let scanner else { return nil }
        let viewSize = scanner.view.bounds.size
        guard let photo = try? await scanner.capturePhoto() else { return nil }
        let cropped = CardImageCropper.crop(photo, toGuideIn: viewSize)
        return CardImageCropper.downscaled(cropped).jpegData(compressionQuality: 0.8)
    }
}

enum CardImageCropper {
    /// Maps the on-screen card guide into the captured photo and crops to it.
    /// The camera preview renders aspect-fill, so the photo is scaled to cover
    /// the view and centered; the guide rect is mapped through that transform.
    static func crop(_ image: UIImage, toGuideIn viewSize: CGSize) -> UIImage {
        guard viewSize.width > 0, viewSize.height > 0 else { return image }
        let upright = normalizedUp(image)
        guard let cg = upright.cgImage else { return image }

        let imageSize = CGSize(width: cg.width, height: cg.height)
        let displayScale = max(viewSize.width / imageSize.width,
                               viewSize.height / imageSize.height)
        let offsetX = (imageSize.width * displayScale - viewSize.width) / 2
        let offsetY = (imageSize.height * displayScale - viewSize.height) / 2

        let guide = CardGuide.rect(in: viewSize)
        let cropRect = CGRect(x: (guide.minX + offsetX) / displayScale,
                              y: (guide.minY + offsetY) / displayScale,
                              width: guide.width / displayScale,
                              height: guide.height / displayScale)
            .intersection(CGRect(origin: .zero, size: imageSize))

        guard !cropRect.isEmpty, let croppedCG = cg.cropping(to: cropRect) else { return upright }
        return UIImage(cgImage: croppedCG)
    }

    /// Caps the longest side at 1600px so stored backups stay a few hundred KB
    /// instead of a full-resolution multi-MB photo.
    static func downscaled(_ image: UIImage, maxDimension: CGFloat = 1600) -> UIImage {
        let upright = normalizedUp(image)
        let largest = max(upright.size.width, upright.size.height) * upright.scale
        guard largest > maxDimension else { return upright }

        let ratio = maxDimension / largest
        let newSize = CGSize(width: upright.size.width * upright.scale * ratio,
                             height: upright.size.height * upright.scale * ratio)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            upright.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    /// Re-renders the image so its pixel data matches its display orientation,
    /// letting crop math work in plain top-left pixel coordinates.
    private static func normalizedUp(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up else { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }
}

// MARK: - DataScanner wrapper

@available(iOS 16.0, *)
private struct DataScannerRepresentable: UIViewControllerRepresentable {
    var scanMode: ScanMode
    var captureController: ScannerCaptureController
    var onItemsUpdate: ([RecognizedItem]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onItemsUpdate: onItemsUpdate) }

    private var recognizedDataTypes: Set<DataScannerViewController.RecognizedDataType> {
        switch scanMode {
        case .card:
            return [.text(), .barcode()]
        case .code:
            return [.barcode()]
        }
    }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: recognizedDataTypes,
            qualityLevel: .balanced,
            recognizesMultipleItems: true,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        captureController.scanner = scanner
        try? scanner.startScanning()
        return scanner
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        captureController.scanner = uiViewController
    }

    class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onItemsUpdate: ([RecognizedItem]) -> Void
        private var debounce: DispatchWorkItem?

        init(onItemsUpdate: @escaping ([RecognizedItem]) -> Void) {
            self.onItemsUpdate = onItemsUpdate
        }

        func dataScanner(_ dataScanner: DataScannerViewController,
                         didAdd addedItems: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            debounce?.cancel()
            let work = DispatchWorkItem { [weak self] in
                self?.onItemsUpdate(allItems)
            }
            debounce = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
        }
    }
}
