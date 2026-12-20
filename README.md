# IronTrack

Application iOS native de suivi de musculation (**SwiftUI**, **SwiftData**, **Swift Charts**), pensée pour la saisie ultra-rapide à une main en salle, le suivi scientifique des progressions et le fonctionnement **100 % hors-ligne** sans compte ni dépendance externe.

## Fonctionnalités

- **Séance active (`Séance`)** :
  - Lancement en 1 tap d'une séance libre ou depuis un programme.
  - Saisie ultra-rapide : type de série (`Échauffement`, `Travail`, `Drop set`, `Échec`), rappel automatique de la performance précédente, pré-remplissage intelligent, poids, répétitions, RPE/RIR optionnels et validation avec retour haptique.
  - Détection automatique des **records personnels (PR)** avec bandeau dédié.
  - **Minuteur de repos** intégré (bannière flottante, `-15s / +15s`, pause/reprise, notifications locales).
  - Barre flottante (`ActiveWorkoutMiniBar`) permettant de naviguer dans les autres onglets sans perdre la séance en cours, avec reprise automatique après fermeture de l'app.
- **Programmes (`Programmes`)** :
  - 4 programmes prêts à l'emploi dès le premier lancement (*Push — Hypertrophie*, *Pull — Dos & Bras*, *Legs — Quad & Ischios*, *Upper — Science-Based*).
  - Création, édition, duplication et réorganisation personnalisées (séries, fourchette de répétitions, temps de repos).
- **Bibliothèque d'exercices (`Exercices`)** :
  - Catalogue riche de plus de 100 exercices (classiques + exercices modernes *science-based* / tendances comme *JM Press*, *Bayesian Cable Curl*, *Katana Triceps Extension*, *Iliac Lat Pulldown*, *Kelso Shrugs*, *Larsen Press*, *Egyptian Lateral Raise*, *Pendulum Squat*, *Seated Leg Curl*, etc.).
  - Recherche instantanée, filtres par groupe musculaire, équipement et badge **Tendances**.
  - Création d'exercices personnalisés.
  - Fiche détaillée avec courbes **Swift Charts** interactives (`Poids max`, `1RM estimé` Epley/Brzycki, `Volume total`, `Meilleur set`).
- **Statistiques (`Stats`)** :
  - KPI globaux : série actuelle (*streak*), séances totales, volume hebdomadaire, records personnels.
  - Calendrier d'assiduité mensuel.
  - Volume hebdomadaire par groupe musculaire (graphique en barres comparant cette semaine / semaine dernière).
  - Bouton optionnel pour charger des données de démonstration afin de tester les graphiques immédiatement.
- **Historique (`Historique`)** :
  - Journal chronologique des séances terminées avec durée, volume, nombre de séries, PR et vue détaillée exercice par exercice.

## Architecture du projet

```text
IronTrack/
├── App/
│   ├── IronTrackApp.swift          # Point d'entrée SwiftUI + SwiftData + injection des services
│   └── ContentView.swift           # Navigation 5 onglets + mini-barre active + minuteur de repos
├── Models/
│   ├── Enums.swift                 # MuscleGroup, Equipment, SetType, ProgressionMetric, OneRMFormula
│   ├── Exercise.swift              # Modèle SwiftData Exercise (raw strings safe iOS 17+)
│   └── WorkoutModels.swift         # WorkoutTemplate, TemplateExercise, WorkoutSession, SessionExercise, WorkoutSet
├── Data/
│   ├── ExerciseCatalog.swift       # Base de 100+ exercices français avec conseils d'exécution
│   └── DataSeeder.swift            # Seeding idempotent + 4 programmes + historique de démo optionnel
├── Services/
│   ├── StatsCalculator.swift       # Calculs 1RM (Epley/Brzycki), PR, streaks, volumes, formats
│   └── RestTimerService.swift      # Minuteur de repos (@Observable) + haptique + notifications locales
├── Theme/
│   └── AppTheme.swift              # Palette OLED sombre (#0B0B0F / #30D158) + modifiers réutilisables
├── ViewModels/
│   └── ActiveWorkoutViewModel.swift# État de la séance active et persistance SwiftData
├── Views/
│   ├── Workout/                    # ActiveWorkoutView, SetRowView, RestTimerBannerView, TemplatesView
│   ├── Exercises/                  # ExerciseLibraryView, CreateExerciseSheet, ExerciseDetailView
│   └── Stats/                      # StatsDashboardView, HistoryView
└── Resources/
    ├── Info.plist
    └── Assets.xcassets/            # AppIcon (1024×1024) + AccentColor (#30D158)
```

Aucune dépendance SPM externe : la génération XcodeGen et la compilation Release sont rapides et reproductibles.

## Prérequis techniques

- iOS **17.0+** (iPhone, mode portrait, thème sombre OLED)
- Swift **5.9** / **XcodeGen** (utilisé automatiquement par GitHub Actions)

## Compiler `IronTrack.ipa` via GitHub Actions

1. Créez un dépôt GitHub (public ou privé).
2. Poussez ce dossier sur la branche `main` :
   ```bash
   git init
   git add .
   git commit -m "Initial commit: IronTrack iOS app"
   git branch -M main
   git remote add origin https://github.com/<votre-utilisateur>/<votre-repo>.git
   git push -u origin main
   ```
3. Ouvrez l'onglet **Actions** de votre dépôt GitHub.
   - Le workflow **`Build IronTrack IPA`** démarre automatiquement à chaque push sur `main`.
   - Vous pouvez aussi le lancer manuellement via **Run workflow** (`workflow_dispatch`).
4. Une fois le build terminé (quelques minutes sur `macos-latest`) :
   - Téléchargez l'artefact **`IronTrack-ipa`** (qui contient `IronTrack.ipa`) depuis la page du workflow, **ou**
   - Si vous avez poussé un tag `v*` (ou lancé le workflow manuellement), téléchargez directement `IronTrack.ipa` depuis la section **Releases** du dépôt.

> Le fichier `IronTrack.ipa` est compilé sans signature (`CODE_SIGNING_ALLOWED=NO`), ce qui est exactement le format attendu par **LiveContainer**.

## Installer `IronTrack.ipa` dans LiveContainer via SideStore

1. Transférez `IronTrack.ipa` sur votre iPhone (iCloud Drive, AirDrop, ou téléchargement direct depuis Safari dans **Fichiers**).
2. Ouvrez **SideStore** (vérifiez que votre VPN / WireGuard / StosVPN est actif si nécessaire pour SideStore).
3. Allez dans l'onglet **My Apps** puis appuyez sur **`+`** en haut à gauche et sélectionnez **`IronTrack.ipa`**.
4. **ÉTAPE CRUCIALE** : lorsque SideStore vous demande où installer l'application, choisissez la destination **LiveContainer** (et **NON** « Installer normalement » / *Install as a regular app*).
   - Cela évite de consommer un des 3 slots d'applications gratuites d'Apple et permet une installation immédiate.
5. **Si SideStore ne propose pas LiveContainer** comme destination :
   - Ouvrez **LiveContainer** au moins une fois.
   - Fermez complètement **SideStore** (swipe depuis le sélecteur d'apps) puis rouvrez-le.
   - Recommencez l'import de `IronTrack.ipa` : l'option **LiveContainer** apparaîtra.
6. Une fois l'import terminé, ouvrez **LiveContainer** et lancez **IronTrack**.
7. Au premier lancement, tous les exercices et les 4 programmes de base sont automatiquement créés dans SwiftData.

## Notes utiles

- **Notifications de repos** : autorisez les notifications la première fois que vous lancez un minuteur pour être alerté même écran verrouillé.
- **Sauvegarde locale** : toutes vos données restent stockées localement sur votre iPhone via SwiftData (aucune connexion réseau requise).
