import SwiftUI
import UIKit
import AVFoundation
import VisionKit
import Vision

struct CardScannerView: View {
    var onScanResult: (ScanResult) -> Void
    var onManualEntry: () -> Void

    @State private var permissionStatus: AVAuthorizationStatus = .notDetermined
    @State private var latestResult: ScanResult = ScanResult()
    @State private var hasResult = false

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
                    onItemsUpdate: { items in
                        let result = OCRExtractionService.extract(from: items)
                        latestResult = result
                        hasResult = !result.merchantName.isEmpty || !result.rawCardNumber.isEmpty || !result.barcodes.isEmpty
                    }
                )
                .ignoresSafeArea()

                VStack(spacing: 12) {
                    if hasResult {
                        Button("Use This Card") {
                            onScanResult(latestResult)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(DesignTokens.Color.accent)
                    }

                    Button("Enter Manually") {
                        onManualEntry()
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("scanner-enter-manually-button")
                }
                .padding(.bottom, 48)
            }
        }
        .onAppear { checkPermission() }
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
            Button("Enter Manually") {
                onManualEntry()
            }
            .accessibilityIdentifier("scanner-enter-manually-button")
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("scanner-permission-denied-view")
    }
}

// MARK: - DataScanner wrapper

@available(iOS 16.0, *)
private struct DataScannerRepresentable: UIViewControllerRepresentable {
    var onItemsUpdate: ([RecognizedItem]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onItemsUpdate: onItemsUpdate) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.text(), .barcode()],
            qualityLevel: .balanced,
            recognizesMultipleItems: true,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        try? scanner.startScanning()
        return scanner
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {}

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
