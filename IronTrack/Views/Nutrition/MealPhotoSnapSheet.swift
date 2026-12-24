import SwiftUI
import SwiftData
import PhotosUI
import UIKit

struct MealPhotoSnapSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var defaultSlot: MealSlot = .lunch
    var targetDate: Date = .now
    var onLogged: ((String) -> Void)? = nil

    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var capturedImage: UIImage? = nil
    @State private var userHint: String = ""
    @State private var isShowingCamera: Bool = false
    @State private var showCameraUnavailableAlert: Bool = false

    @State private var isAnalyzing: Bool = false
    @State private var errorMessage: String? = nil
    @State private var isMissingKeyError: Bool = false

    @State private var analyzedMeal: AnalyzedMeal? = nil
    @State private var multiplier: Double = 1.0
    @State private var editedName: String = ""
    @State private var editedItemsSummary: String = ""
    @State private var editedCaloriesText: String = ""
    @State private var editedProteinText: String = ""
    @State private var editedCarbsText: String = ""
    @State private var editedFatText: String = ""
    @State private var editedSodiumText: String = ""
    @State private var editedPotassiumText: String = ""
    @State private var editedServingGramsText: String = "350"
    @State private var mealSlot: MealSlot = .lunch
    @State private var savedFavoriteFeedback: Bool = false

    private let multiplierPresets: [Double] = [0.5, 1.0, 1.5, 2.0]

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        photoCaptureCard

                        if capturedImage != nil {
                            hintAndAnalyzeCard
                        }

                        if let errorMessage {
                            errorBanner(message: errorMessage, missingKey: isMissingKeyError)
                        }

                        if analyzedMeal != nil {
                            analyzedResultCard
                            slotCard
                            saveActionButtons
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("Snap IA Gemini")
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
            }
            .onAppear {
                mealSlot = defaultSlot
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                loadSelectedPhoto(newItem)
            }
            .fullScreenCover(isPresented: $isShowingCamera) {
                CameraImagePicker(image: $capturedImage)
                    .ignoresSafeArea()
            }
            .alert("Appareil photo indisponible", isPresented: $showCameraUnavailableAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Utilise la galerie pour sélectionner une photo de repas sur cet appareil.")
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Capture Card

    private var photoCaptureCard: some View {
        VStack(spacing: 14) {
            if let image = capturedImage {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Button {
                        HapticManager.light()
                        withAnimation(.snappy) {
                            capturedImage = nil
                            analyzedMeal = nil
                            errorMessage = nil
                            isMissingKeyError = false
                            selectedPhotoItem = nil
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                            .shadow(radius: 4)
                            .padding(10)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                VStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(AppTheme.accent.opacity(0.14))
                            .frame(width: 68, height: 68)
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundStyle(AppTheme.accent)
                    }
                    Text("Photographie ton assiette")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Gemini Vision estime instantanément les calories, P/G/L, sodium et potassium.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 18)
            }

            HStack(spacing: 10) {
                Button {
                    HapticManager.light()
                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        isShowingCamera = true
                    } else {
                        showCameraUnavailableAlert = true
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "camera.fill")
                        Text("Prendre une photo")
                            .fontWeight(.semibold)
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .foregroundStyle(AppTheme.background)
                    .background(AppTheme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)

                PhotosPicker(selection: $selectedPhotoItem, matching: .images, photoLibrary: .shared()) {
                    HStack(spacing: 6) {
                        Image(systemName: "photo.on.rectangle.angled")
                        Text("Galerie")
                            .fontWeight(.semibold)
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .foregroundStyle(AppTheme.textPrimary)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .ironCard()
    }

    // MARK: - Hint & Analyze

    private var hintAndAnalyzeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.accent)
                Text("PRÉCISION (OPTIONNEL)")
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            TextField("Ex: 200g poulet, 150g riz basmati, sauce soja", text: $userHint)
                .textInputAutocapitalization(.sentences)
                .padding(12)
                .background(AppTheme.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: 1)
                )
                .foregroundStyle(AppTheme.textPrimary)

            Button {
                analyzeImage()
            } label: {
                HStack(spacing: 8) {
                    if isAnalyzing {
                        ProgressView()
                            .tint(AppTheme.background)
                    } else {
                        Image(systemName: "wand.and.stars")
                    }
                    Text(isAnalyzing ? "Analyse en cours..." : (analyzedMeal == nil ? "Analyser avec Gemini" : "Réanalyser la photo"))
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(AppTheme.background)
                .background(isAnalyzing ? AppTheme.accent.opacity(0.65) : AppTheme.accent)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(isAnalyzing)
        }
        .ironCard()
    }

    // MARK: - Error Banner

    private func errorBanner(message: String, missingKey: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: missingKey ? "key.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(missingKey ? AppTheme.warning : AppTheme.danger)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(missingKey ? "Clé API Gemini manquante" : "Erreur d'analyse")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()
        }
        .padding(14)
        .background((missingKey ? AppTheme.warning : AppTheme.danger).opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder((missingKey ? AppTheme.warning : AppTheme.danger).opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: - Analyzed Result Card

    private var analyzedResultCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.accent)
                    Text("RÉSULTAT IA (MODIFIABLE)")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text("×\(String(format: "%.1f", multiplier))")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(AppTheme.accent.opacity(0.14)))
            }

            // Editable meal name
            VStack(alignment: .leading, spacing: 6) {
                Text("Nom du repas")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
                TextField("Nom du repas", text: $editedName)
                    .font(.headline.weight(.bold))
                    .padding(11)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(AppTheme.border, lineWidth: 1))
                    .foregroundStyle(AppTheme.textPrimary)
            }

            // Detected items
            if let meal = analyzedMeal, !meal.items.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Aliments détectés")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.textSecondary)
                    TextField("Aliments", text: $editedItemsSummary, axis: .vertical)
                        .font(.caption)
                        .lineLimit(2...4)
                        .padding(10)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }

            // Confidence note
            if let note = analyzedMeal?.confidenceNote, !note.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .font(.caption)
                        .foregroundStyle(AppTheme.accentSecondary)
                        .padding(.top, 1)
                    Text(note)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.accentSecondary.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            // Portion multiplier slider
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Ajuster la quantité")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                    Spacer()
                    HStack(spacing: 6) {
                        ForEach(multiplierPresets, id: \.self) { preset in
                            let selected = abs(multiplier - preset) < 0.05
                            Button {
                                HapticManager.selection()
                                applyMultiplier(preset)
                            } label: {
                                Text("\(formatCleanNumber(preset))×")
                                    .font(.system(size: 11, weight: .bold).monospacedDigit())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .foregroundStyle(selected ? AppTheme.background : AppTheme.textPrimary)
                                    .background(Capsule().fill(selected ? AppTheme.accent : AppTheme.surfaceElevated))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Slider(value: Binding(
                    get: { multiplier },
                    set: { newValue in
                        let stepped = (newValue * 10).rounded() / 10
                        if abs(stepped - multiplier) >= 0.05 {
                            applyMultiplier(stepped)
                        }
                    }
                ), in: 0.5...2.0, step: 0.1)
                .tint(AppTheme.accent)
            }

            // Editable nutrition grid
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                editableMacroBox("Calories", unit: "kcal", text: $editedCaloriesText, color: AppTheme.accent)
                editableMacroBox("Portion est.", unit: "g", text: $editedServingGramsText, color: AppTheme.textSecondary)
                editableMacroBox("Protéines", unit: "g", text: $editedProteinText, color: AppTheme.accentSecondary)
                editableMacroBox("Glucides", unit: "g", text: $editedCarbsText, color: AppTheme.accent)
                editableMacroBox("Lipides", unit: "g", text: $editedFatText, color: AppTheme.warning)
                editableMacroBox("Sodium", unit: "mg", text: $editedSodiumText, color: Color(hex: "#64D2FF"))
            }

            editableMacroBox("Potassium", unit: "mg", text: $editedPotassiumText, color: Color(hex: "#BF5AF2"))
        }
        .ironCard()
    }

    private func editableMacroBox(_ label: String, unit: String, text: Binding<String>, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(label)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            HStack(spacing: 4) {
                TextField("0", text: text)
                    .keyboardType(.decimalPad)
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                Text(unit)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(9)
            .background(AppTheme.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(AppTheme.border, lineWidth: 1)
            )
        }
    }

    private var slotCard: some View {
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
    }

    private var saveActionButtons: some View {
        VStack(spacing: 10) {
            Button {
                saveMeal()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Enregistrer")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .foregroundStyle(AppTheme.background)
                .background(AppTheme.accent)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                saveFavorite()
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
            .disabled(savedFavoriteFeedback)
        }
    }

    // MARK: - Actions

    private func loadSelectedPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task { @MainActor in
            if let data = try? await item.loadTransferable(type: Data.self),
               let uiImage = UIImage(data: data) {
                HapticManager.light()
                withAnimation(.snappy) {
                    capturedImage = uiImage
                    analyzedMeal = nil
                    errorMessage = nil
                    isMissingKeyError = false
                }
            }
        }
    }

    private func analyzeImage() {
        guard let image = capturedImage, !isAnalyzing else { return }
        HapticManager.medium()
        isAnalyzing = true
        errorMessage = nil
        isMissingKeyError = false

        Task { @MainActor in
            do {
                let result = try await GeminiService.analyzeMealPhoto(
                    image: image,
                    userHint: userHint.trimmingCharacters(in: .whitespacesAndNewlines)
                )
                HapticManager.success()
                withAnimation(.snappy) {
                    analyzedMeal = result
                    savedFavoriteFeedback = false
                    multiplier = 1.0
                    editedName = result.mealName
                    editedItemsSummary = result.items.joined(separator: ", ")
                    editedCaloriesText = formatCleanNumber(round(result.calories))
                    editedProteinText = formatCleanNumber(result.proteinG)
                    editedCarbsText = formatCleanNumber(result.carbsG)
                    editedFatText = formatCleanNumber(result.fatG)
                    editedSodiumText = formatCleanNumber(round(result.sodiumMg))
                    editedPotassiumText = formatCleanNumber(round(result.potassiumMg))
                }
            } catch let error as GeminiError {
                HapticManager.error()
                if case .missingAPIKey = error {
                    isMissingKeyError = true
                    errorMessage = "Ajoute ta clé API Google Gemini dans Profil → Coach IA Gemini pour activer l'analyse photo."
                } else {
                    errorMessage = error.localizedDescription
                }
            } catch {
                HapticManager.error()
                errorMessage = error.localizedDescription
            }
            isAnalyzing = false
        }
    }

    private func applyMultiplier(_ factor: Double) {
        multiplier = factor
        guard let base = analyzedMeal else { return }
        editedCaloriesText = formatCleanNumber(round(base.calories * factor))
        editedProteinText = formatCleanNumber(base.proteinG * factor)
        editedCarbsText = formatCleanNumber(base.carbsG * factor)
        editedFatText = formatCleanNumber(base.fatG * factor)
        editedSodiumText = formatCleanNumber(round(base.sodiumMg * factor))
        editedPotassiumText = formatCleanNumber(round(base.potassiumMg * factor))
    }

    private func saveMeal() {
        let finalName = editedName.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = MealEntry(
            name: finalName.isEmpty ? "Repas analysé IA" : finalName,
            itemsSummary: editedItemsSummary.trimmingCharacters(in: .whitespacesAndNewlines),
            calories: max(0, parseNumber(editedCaloriesText)),
            proteinG: max(0, parseNumber(editedProteinText)),
            carbsG: max(0, parseNumber(editedCarbsText)),
            fatG: max(0, parseNumber(editedFatText)),
            sodiumMg: max(0, parseNumber(editedSodiumText)),
            potassiumMg: max(0, parseNumber(editedPotassiumText)),
            servingGrams: max(0, parseNumber(editedServingGramsText)),
            source: .photoAI,
            mealSlot: mealSlot,
            photoData: capturedImage.flatMap { compressedThumbnailData(for: $0) },
            date: targetDate
        )
        modelContext.insert(entry)
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.success()
        onLogged?("Repas IA ajouté : \(entry.name)")
        dismiss()
    }

    private func saveFavorite() {
        let finalName = editedName.trimmingCharacters(in: .whitespacesAndNewlines)
        let favorite = FavoriteMeal(
            name: finalName.isEmpty ? "Repas favori IA" : finalName,
            itemsSummary: editedItemsSummary.trimmingCharacters(in: .whitespacesAndNewlines),
            calories: max(0, parseNumber(editedCaloriesText)),
            proteinG: max(0, parseNumber(editedProteinText)),
            carbsG: max(0, parseNumber(editedCarbsText)),
            fatG: max(0, parseNumber(editedFatText)),
            sodiumMg: max(0, parseNumber(editedSodiumText)),
            potassiumMg: max(0, parseNumber(editedPotassiumText)),
            defaultGrams: max(1, parseNumber(editedServingGramsText)),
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

    private func compressedThumbnailData(for image: UIImage, maxDimension: CGFloat = 320, quality: CGFloat = 0.65) -> Data? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let ratio = min(maxDimension / max(size.width, size.height), 1.0)
        let targetSize = CGSize(width: size.width * ratio, height: size.height * ratio)

        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}

// MARK: - Native UIImagePickerController Camera Wrapper

struct CameraImagePicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    @Binding var image: UIImage?

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.allowsEditing = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraImagePicker

        init(parent: CameraImagePicker) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let captured = info[.originalImage] as? UIImage {
                parent.image = captured
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
