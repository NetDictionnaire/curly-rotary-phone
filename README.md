# IronTrack v2.0

Application iOS native de musculation et de nutrition (**SwiftUI**, **SwiftData**, **Swift Charts**, **AVFoundation**), pensée pour la saisie ultra-rapide en salle, la progression scientifique, le suivi nutritionnel complet et le coaching IA honnête — **sans dépendance SPM externe**.

## Nouveautés v2.0

- **Onglet `Entraînement` unifié** : fusion des anciens onglets *Séance* et *Programmes* en un seul hub (`TrainingHubView`) pour lancer une séance libre, gérer ses programmes et reprendre la séance en cours au même endroit.
- **Recherche bilingue floue EN/FR (`ExerciseSearch`)** : 129 exercices affichés en anglais international avec alias français, variantes sans accents, abréviations de salle et tolérance aux fautes de frappe (distance de Levenshtein).
- **Rangs Strength Level durcis (`E` à `S+`)** : seuils recalibrés plus exigeants à partir des tables officielles `strengthlevel.com` (Homme / Femme) + estimations biomécaniques pour les exercices modernes / *cuffed*.
- **Retours haptiques complets (`HapticManager`)** : sensations différenciées pour les changements d'onglet, validations de séries, PR, roue de répétitions, minuteur de repos, scans et actions destructrices.
- **Onglet `Nutrition` (style Cal AI)** :
  - Anneau calorique circulaire, barres de macros (Protéines, Glucides, Lipides) et suivi **Sodium / Potassium**.
  - **Photo IA Gemini** (`MealPhotoSnapSheet`) : prise de photo ou galerie, analyse nutritionnelle structurée et édition rapide.
  - **Scanner code-barres natif** (`BarcodeScannerView`, `AVFoundation` sans dépendance) branché sur **Open Food Facts API v2**.
  - **Recherche d'aliments** combinant une base **USDA locale** (aliments bruts hors-ligne) et **Open Food Facts**.
  - **Repas favoris** en 1 tap + **Suivi du poids de corps (PDC)** synchronisé avec le profil.
- **Coach IA hebdomadaire (Gemini)** : depuis l'onglet **`Stats`**, génère un bilan franc et direct (séances, volume, progressions, nutrition, PDC, 3 actions concrètes chiffrées) sauvegardé dans l'historique `WeeklyAIReport`.
- **Clé API Gemini sécurisée via Keychain** (`KeychainHelper`) et choix du modèle dans l'onglet **`Profil`**.

## Navigation (5 onglets)

1. **`Entraînement`** (`TrainingHubView`) — séance libre, programmes/splits et séance active.
2. **`Exercices`** (`ExerciseLibraryView`) — catalogue bilingue de 129 exercices, filtres, badges de rang et courbes Swift Charts.
3. **`Nutrition`** (`NutritionDashboardView`) — calories, macros, électrolytes, Snap IA, scanner code-barres, favoris et PDC.
4. **`Stats`** (`StatsDashboardView`) — KPIs, calendrier d'assiduité interactif (historique inline / double tap), volumes musculaires et **Bilan IA hebdomadaire**.
5. **`Profil`** (`ProfileRanksView`) — mensurations, IMC, rang global, rangs par muscle, classement des exercices et réglages **Coach IA Gemini (Keychain)**.

La barre flottante `ActiveWorkoutMiniBar` (onglets 2–5) et la bannière `RestTimerBannerView` (globale) restent accessibles en permanence au-dessus de la barre d'onglets.

## Architecture du projet

```text
IronTrack/
├── App/
│   ├── IronTrackApp.swift          # Point d'entrée SwiftUI + SwiftData (10 modèles)
│   └── ContentView.swift           # Navigation 5 onglets v2.0 + haptique + overlays flottants
├── Models/
│   ├── Enums.swift                 # MuscleGroup, Equipment, SetType, ProgressionMetric, OneRMFormula
│   ├── Exercise.swift              # Modèle SwiftData Exercise
│   ├── WorkoutModels.swift         # Templates, Sessions, SessionExercises, WorkoutSets
│   ├── NutritionModels.swift       # MealEntry, FavoriteMeal, BodyweightLog, WeeklyAIReport
│   └── UserProfile.swift           # Profil, objectifs nutritionnels & modèle Gemini (UserDefaults)
├── Data/
│   ├── ExerciseCatalog.swift       # 129 exercices (noms EN + alias FR/abréviations)
│   ├── DataSeeder.swift            # Sync idempotente + 4 programmes + démo optionnelle
│   └── CommonFoodsCatalog.swift    # Base locale d'aliments bruts USDA
├── Services/
│   ├── StatsCalculator.swift       # 1RM (Epley/Brzycki), PR, streaks, volumes
│   ├── StrengthStandards.swift     # Tables strengthlevel.com + rangs E–S+ durcis
│   ├── RestTimerService.swift      # Minuteur de repos + notifications locales + haptique
│   ├── ExerciseSearch.swift        # Recherche bilingue floue (Levenshtein + alias)
│   ├── HapticManager.swift         # Gestionnaire centralisé des retours haptiques
│   ├── KeychainHelper.swift        # Stockage sécurisé Keychain pour la clé Gemini
│   ├── GeminiService.swift         # Analyse photo repas + Coach IA hebdomadaire
│   └── OpenFoodFactsService.swift  # API v2 Open Food Facts (code-barres & recherche)
├── Theme/
│   └── AppTheme.swift              # Palette OLED sombre (#0B0B0F / #30D158)
├── ViewModels/
│   └── ActiveWorkoutViewModel.swift
├── Views/
│   ├── Workout/                    # TrainingHubView, ActiveWorkoutView, TemplatesView, SetRowView, RepsWheelPickerSheet, WorkoutSummarySheet, RestTimerBannerView
│   ├── Exercises/                  # ExerciseLibraryView, CreateExerciseSheet, ExerciseDetailView
│   ├── Nutrition/                  # NutritionDashboardView, BarcodeScannerView, MealPhotoSnapSheet, FoodSearchSheet, AddEditMealSheet
│   ├── Stats/                      # StatsDashboardView, HistoryView
│   ├── Profile/                    # ProfileRanksView
│   └── Components/                 # RankBadgeView
└── Resources/
    ├── Info.plist                  # Permissions caméra / galerie (FR), thème sombre, portrait
    └── Assets.xcassets/            # AppIcon (1024×1024) + AccentColor (#30D158)
```

> Les 4 nouveaux modèles SwiftData (`MealEntry`, `FavoriteMeal`, `BodyweightLog`, `WeeklyAIReport`) sont de nouvelles tables : la migration légère est automatique et préserve toutes les séances existantes dans LiveContainer.

## Compiler `IronTrack.ipa` via GitHub Actions

1. Poussez vos modifications sur la branche `main` (ou créez un tag `v2.0.0`).
2. Le workflow **`Build IronTrack IPA`** (`macos-latest` + `xcodegen` + `xcodebuild` Release non signé) compile `IronTrack.ipa`.
3. Téléchargez **`IronTrack-ipa`** dans les artefacts du workflow (ou depuis la section **Releases** sur tag / exécution manuelle).

## Installer `IronTrack.ipa` dans LiveContainer via SideStore

1. Transférez `IronTrack.ipa` sur votre iPhone (iCloud Drive, AirDrop ou Safari → **Fichiers**).
2. Ouvrez **SideStore** (VPN actif si nécessaire) → onglet **My Apps** → **`+`** → sélectionnez **`IronTrack.ipa`**.
3. Choisissez impérativement la destination **LiveContainer** (et **NON** « Installer normalement »).
4. Si l'option **LiveContainer** n'apparaît pas, ouvrez LiveContainer une fois, fermez complètement SideStore puis rouvrez-le.
5. Lancez **IronTrack** depuis LiveContainer et ajoutez votre clé **Google Gemini API** dans **Profil → Coach IA Gemini** pour activer Snap IA et le Bilan hebdomadaire.
