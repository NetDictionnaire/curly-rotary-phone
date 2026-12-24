import SwiftUI
import SwiftData
import AVFoundation
import UIKit

struct BarcodeScannerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var defaultSlot: MealSlot = .lunch
    var targetDate: Date = .now
    var onLogged: ((String) -> Void)? = nil

    @State private var cameraStatus: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var isTorchOn: Bool = false
    @State private var isScanningEnabled: Bool = true
    @State private var manualBarcode: String = ""
    @State private var lastScannedCode: String = ""
    @State private var isLoadingProduct: Bool = false
    @State private var errorMessage: String? = nil
    @State private var scannedProduct: FoodProduct? = nil
    @State private var gramsText: String = "100"
    @State private var mealSlot: MealSlot = .lunch
    @State private var savedFavoriteFeedback: Bool = false

    private let gramPresets: [Double] = [50, 100, 150, 200, 250]

    private var hasHardwareCamera: Bool {
        AVCaptureDevice.default(for: .video) != nil
    }

    private var grams: Double { max(0, parseNumber(gramsText)) }
    private var factor: Double { grams / 100.0 }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                if let product = scannedProduct {
                    productResultView(product)
                } else {
                    scannerContentView
                }
            }
            .navigationTitle("Scanner un produit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fermer") {
                        HapticManager.tap()
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.textSecondary)
                }

                if scannedProduct != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Rescanner") {
                            HapticManager.light()
                            resetScanner()
                        }
                        .foregroundStyle(AppTheme.accent)
                    }
                } else if hasHardwareCamera && cameraStatus == .authorized {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            HapticManager.light()
                            isTorchOn.toggle()
                        } label: {
                            Image(systemName: isTorchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                                .foregroundStyle(isTorchOn ? AppTheme.warning : AppTheme.textPrimary)
                        }
                    }
                }
            }
            .onAppear {
                mealSlot = defaultSlot
                checkCameraPermission()
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Scanner View

    private var scannerContentView: some View {
        ScrollView {
            VStack(spacing: 16) {
                cameraPreviewCard

                if isLoadingProduct {
                    HStack(spacing: 10) {
                        ProgressView()
                            .tint(AppTheme.accent)
                        Text("Recherche Open Food Facts (\(lastScannedCode))...")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                    }
                    .ironCard()
                }

                if let errorMessage {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(AppTheme.warning)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(errorMessage)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AppTheme.textPrimary)
                            Button("Réessayer le scan") {
                                HapticManager.light()
                                resetScanner()
                            }
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.accent)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .background(AppTheme.warning.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(AppTheme.warning.opacity(0.35), lineWidth: 1)
                    )
                }

                manualBarcodeCard
            }
            .padding(16)
            .padding(.bottom, 24)
        }
    }

    private var cameraPreviewCard: some View {
        ZStack {
            if hasHardwareCamera && cameraStatus == .authorized {
                BarcodeCameraScannerView(
                    isScanning: $isScanningEnabled,
                    isTorchOn: $isTorchOn
                ) { code in
                    handleScannedBarcode(code)
                }
                .frame(height: 320)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                scannerReticleOverlay
                    .frame(height: 320)
            } else {
                cameraFallbackCard
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
    }

    private var scannerReticleOverlay: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppTheme.accent, lineWidth: 2.5)
                .frame(width: 240, height: 150)
                .shadow(color: AppTheme.accent.opacity(0.5), radius: 10)

            VStack {
                Spacer()
                Text("Place le code-barres dans le cadre")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.black.opacity(0.65)))
                    .padding(.bottom, 16)
            }
        }
    }

    private var cameraFallbackCard: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(AppTheme.surfaceElevated)
                    .frame(width: 68, height: 68)
                Image(systemName: hasHardwareCamera ? "camera.fill" : "barcode.viewfinder")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
            }

            if !hasHardwareCamera {
                Text("Caméra indisponible")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Cet appareil (ou simulateur) n'expose pas de caméra. Saisis le code-barres manuellement ci-dessous.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            } else if cameraStatus == .denied || cameraStatus == .restricted {
                Text("Accès caméra refusé")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Autorise la caméra dans les Réglages iOS pour scanner les codes-barres, ou saisis le numéro ci-dessous.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                Button {
                    HapticManager.light()
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Text("Ouvrir les Réglages")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.background)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(AppTheme.accent))
                }
                .buttonStyle(.plain)
            } else {
                ProgressView()
                    .tint(AppTheme.accent)
                Text("Demande d'accès à la caméra...")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 270)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var manualBarcodeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "keyboard")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.accentSecondary)
                Text("SAISIE MANUELLE DU CODE-BARRES")
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            HStack(spacing: 10) {
                TextField("Ex: 3017620422003", text: $manualBarcode)
                    .keyboardType(.numberPad)
                    .font(.body.weight(.semibold).monospacedDigit())
                    .padding(12)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )
                    .foregroundStyle(AppTheme.textPrimary)

                Button {
                    let cleaned = manualBarcode.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !cleaned.isEmpty else { return }
                    HapticManager.light()
                    handleScannedBarcode(cleaned)
                } label: {
                    Text("Chercher")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.background)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(AppTheme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(manualBarcode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoadingProduct)
            }

            Text("Formats supportés : EAN-13, EAN-8, UPC-E, Code 128 (Open Food Facts v2).")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .ironCard()
    }

    // MARK: - Product Result View

    private func productResultView(_ product: FoodProduct) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 5) {
                            Image(systemName: "barcode.viewfinder")
                                .font(.caption2.weight(.bold))
                            Text(lastScannedCode)
                                .font(.caption2.weight(.semibold).monospacedDigit())
                        }
                        .foregroundStyle(AppTheme.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(AppTheme.accent.opacity(0.14)))

                        Spacer()

                        Text(product.sourceLabel)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(AppTheme.accentSecondary)
                    }

                    Text(product.name)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)

                    if !product.brand.isEmpty {
                        Text(product.brand)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .ironCard()

                // Live grams adjuster
                VStack(alignment: .leading, spacing: 12) {
                    Text("PORTION (G / ML)")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)

                    HStack(spacing: 10) {
                        Button {
                            HapticManager.light()
                            gramsText = formatCleanNumber(max(10, grams - 25))
                        } label: {
                            Image(systemName: "minus")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)
                                .frame(width: 44, height: 44)
                                .background(AppTheme.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(AppTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        HStack {
                            TextField("100", text: $gramsText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.center)
                                .font(.title2.weight(.bold).monospacedDigit())
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("g")
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(AppTheme.accent.opacity(0.6), lineWidth: 1.5))

                        Button {
                            HapticManager.light()
                            gramsText = formatCleanNumber(grams + 25)
                        } label: {
                            Image(systemName: "plus")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)
                                .frame(width: 44, height: 44)
                                .background(AppTheme.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(AppTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 8) {
                        ForEach(gramPresets, id: \.self) { preset in
                            let selected = abs(grams - preset) < 0.5
                            Button {
                                HapticManager.selection()
                                gramsText = formatCleanNumber(preset)
                            } label: {
                                Text("\(Int(preset))g")
                                    .font(.caption.weight(.semibold).monospacedDigit())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .foregroundStyle(selected ? AppTheme.background : AppTheme.textPrimary)
                                    .background(Capsule().fill(selected ? AppTheme.accent : AppTheme.surfaceElevated))
                                    .overlay(Capsule().strokeBorder(selected ? AppTheme.accent : AppTheme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .ironCard()

                // Live macro readout
                VStack(spacing: 12) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("\(Int(round(product.caloriesPer100g * factor)))")
                            .font(.system(size: 38, weight: .bold).monospacedDigit())
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("kcal")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(AppTheme.accent)
                        Spacer()
                        Text("pour \(formatCleanNumber(grams)) g")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    HStack(spacing: 10) {
                        macroBadge("Protéines", value: "\(formatCleanNumber(product.proteinPer100g * factor)) g", color: AppTheme.accentSecondary)
                        macroBadge("Glucides", value: "\(formatCleanNumber(product.carbsPer100g * factor)) g", color: AppTheme.accent)
                        macroBadge("Lipides", value: "\(formatCleanNumber(product.fatPer100g * factor)) g", color: AppTheme.warning)
                    }

                    HStack {
                        Text("Sodium : \(Int(round(product.sodiumMgPer100g * factor))) mg")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                        Text("Potassium : \(Int(round(product.potassiumMgPer100g * factor))) mg")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .ironCard()

                // Slot picker
                VStack(alignment: .leading, spacing: 10) {
                    Text("MOMENT DU REPAS")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(MealSlot.allCases) { slot in
                                let selected = mealSlot == slot
                                Button {
                                    HapticManager.selection()
                                    mealSlot = slot
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: slot.icon)
                                            .font(.caption.weight(.semibold))
                                        Text(slot.rawValue)
                                            .font(.caption.weight(.semibold))
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .foregroundStyle(selected ? AppTheme.background : AppTheme.textPrimary)
                                    .background(Capsule().fill(selected ? AppTheme.accent : AppTheme.surfaceElevated))
                                    .overlay(Capsule().strokeBorder(selected ? AppTheme.accent : AppTheme.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .ironCard()

                // Save buttons
                Button {
                    saveScannedMeal(product)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Enregistrer")
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .foregroundStyle(AppTheme.background)
                    .background(grams > 0 ? AppTheme.accent : AppTheme.textSecondary.opacity(0.4))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(grams <= 0)

                Button {
                    saveScannedFavorite(product)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: savedFavoriteFeedback ? "checkmark.circle.fill" : "star.fill")
                        Text(savedFavoriteFeedback ? "Sauvegardé en favori" : "Sauver en favori")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .foregroundStyle(savedFavoriteFeedback ? AppTheme.accent : AppTheme.warning)
                    .background((savedFavoriteFeedback ? AppTheme.accent : AppTheme.warning).opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder((savedFavoriteFeedback ? AppTheme.accent : AppTheme.warning).opacity(0.35), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .disabled(grams <= 0 || savedFavoriteFeedback)
            }
            .padding(16)
            .padding(.bottom, 24)
        }
    }

    private func macroBadge(_ title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(AppTheme.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(color.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: - Actions

    private func checkCameraPermission() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        cameraStatus = status
        if status == .notDetermined && hasHardwareCamera {
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    cameraStatus = granted ? .authorized : .denied
                }
            }
        }
    }

    private func handleScannedBarcode(_ code: String) {
        guard !isLoadingProduct else { return }
        isScanningEnabled = false
        lastScannedCode = code
        errorMessage = nil
        isLoadingProduct = true

        Task { @MainActor in
            do {
                let product = try await OpenFoodFactsService.fetchProduct(barcode: code)
                HapticManager.success()
                withAnimation(.snappy) {
                    scannedProduct = product
                    gramsText = "100"
                }
            } catch {
                HapticManager.error()
                errorMessage = "Produit introuvable pour le code \(code) ou réseau indisponible."
            }
            isLoadingProduct = false
        }
    }

    private func resetScanner() {
        scannedProduct = nil
        errorMessage = nil
        lastScannedCode = ""
        savedFavoriteFeedback = false
        isScanningEnabled = true
    }

    private func saveScannedMeal(_ product: FoodProduct) {
        let entry = MealEntry(
            name: product.name,
            itemsSummary: product.brand.isEmpty
                ? "Code-barres \(lastScannedCode) · \(formatCleanNumber(grams)) g"
                : "\(product.brand) · \(lastScannedCode) · \(formatCleanNumber(grams)) g",
            calories: product.caloriesPer100g * factor,
            proteinG: product.proteinPer100g * factor,
            carbsG: product.carbsPer100g * factor,
            fatG: product.fatPer100g * factor,
            sodiumMg: product.sodiumMgPer100g * factor,
            potassiumMg: product.potassiumMgPer100g * factor,
            servingGrams: grams,
            source: .barcode,
            mealSlot: mealSlot,
            photoData: nil,
            date: targetDate
        )
        modelContext.insert(entry)
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.success()
        onLogged?("Scanné : \(product.name)")
        dismiss()
    }

    private func saveScannedFavorite(_ product: FoodProduct) {
        let favorite = FavoriteMeal(
            name: product.name,
            itemsSummary: product.brand.isEmpty ? "Code-barres \(lastScannedCode)" : "\(product.brand) · \(lastScannedCode)",
            calories: product.caloriesPer100g * factor,
            proteinG: product.proteinPer100g * factor,
            carbsG: product.carbsPer100g * factor,
            fatG: product.fatPer100g * factor,
            sodiumMg: product.sodiumMgPer100g * factor,
            potassiumMg: product.potassiumMgPer100g * factor,
            defaultGrams: grams,
            mealSlot: mealSlot
        )
        modelContext.insert(favorite)
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.success()
        withAnimation(.snappy) {
            savedFavoriteFeedback = true
        }
    }
}

// MARK: - Native AVFoundation Barcode Scanner

struct BarcodeCameraScannerView: UIViewControllerRepresentable {
    @Binding var isScanning: Bool
    @Binding var isTorchOn: Bool
    var onBarcodeDetected: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> ScannerViewController {
        let controller = ScannerViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: ScannerViewController, context: Context) {
        context.coordinator.parent = self
        uiViewController.setScanning(isScanning)
        uiViewController.setTorch(isTorchOn)
    }

    final class Coordinator: NSObject, ScannerViewControllerDelegate {
        var parent: BarcodeCameraScannerView

        init(parent: BarcodeCameraScannerView) {
            self.parent = parent
        }

        func didDetectBarcode(_ code: String) {
            parent.onBarcodeDetected(code)
        }
    }
}

protocol ScannerViewControllerDelegate: AnyObject {
    func didDetectBarcode(_ code: String)
}

final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    weak var delegate: ScannerViewControllerDelegate?

    private let captureSession = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private let sessionQueue = DispatchQueue(label: "com.maxime.IronTrack.barcodeSession")
    private var isConfigured = false
    private var isScanningActive = true
    private var didEmitCode = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureSession()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        setScanning(isScanningActive)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        setTorch(false)
        sessionQueue.async { [weak self] in
            if self?.captureSession.isRunning == true {
                self?.captureSession.stopRunning()
            }
        }
    }

    private func configureSession() {
        guard let videoCaptureDevice = AVCaptureDevice.default(for: .video) else { return }
        guard let videoInput = try? AVCaptureDeviceInput(device: videoCaptureDevice) else { return }

        captureSession.beginConfiguration()
        if captureSession.canAddInput(videoInput) {
            captureSession.addInput(videoInput)
        }

        let metadataOutput = AVCaptureMetadataOutput()
        if captureSession.canAddOutput(metadataOutput) {
            captureSession.addOutput(metadataOutput)
            metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
            let supported: [AVMetadataObject.ObjectType] = [.ean13, .ean8, .upce, .code128]
            metadataOutput.metadataObjectTypes = supported.filter {
                metadataOutput.availableMetadataObjectTypes.contains($0)
            }
        }
        captureSession.commitConfiguration()

        let preview = AVCaptureVideoPreviewLayer(session: captureSession)
        preview.frame = view.bounds
        preview.videoGravity = .resizeAspectFill
        view.layer.addSublayer(preview)
        previewLayer = preview
        isConfigured = true
    }

    func setScanning(_ active: Bool) {
        isScanningActive = active
        if active {
            didEmitCode = false
        }
        guard isConfigured else { return }
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if active && !self.captureSession.isRunning {
                self.captureSession.startRunning()
            } else if !active && self.captureSession.isRunning {
                self.captureSession.stopRunning()
            }
        }
    }

    func setTorch(_ on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
        } catch {
            // Ignore torch lock errors
        }
    }

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard isScanningActive, !didEmitCode else { return }
        guard let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let code = object.stringValue,
              !code.isEmpty else { return }

        didEmitCode = true
        isScanningActive = false
        delegate?.didDetectBarcode(code)
    }
}
