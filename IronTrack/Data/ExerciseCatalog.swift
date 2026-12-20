import Foundation

/// Modèle léger utilisé pour initialiser le catalogue d'exercices intégré.
struct ExerciseSeed: Sendable {
    let id: String
    let name: String
    let primaryMuscle: MuscleGroup
    let secondaryMuscles: [MuscleGroup]
    let equipment: Equipment
    let notes: String
    let isTrending: Bool

    init(
        id: String,
        name: String,
        primaryMuscle: MuscleGroup,
        secondaryMuscles: [MuscleGroup] = [],
        equipment: Equipment,
        notes: String,
        isTrending: Bool = false
    ) {
        self.id = id
        self.name = name
        self.primaryMuscle = primaryMuscle
        self.secondaryMuscles = secondaryMuscles
        self.equipment = equipment
        self.notes = notes
        self.isTrending = isTrending
    }
}

/// Catalogue complet de plus de 125 exercices en français avec conseils d'exécution.
enum ExerciseCatalog {
    static let all: [ExerciseSeed] = chest + back + shoulders + arms + legs + abs

    static func seed(for id: String) -> ExerciseSeed? {
        byID[id]
    }

    private static let byID: [String: ExerciseSeed] = Dictionary(
        uniqueKeysWithValues: all.map { ($0.id, $0) }
    )

    // MARK: - Pecs (19)

    private static let chest: [ExerciseSeed] = [
        ExerciseSeed(
            id: "larsen-press",
            name: "Larsen Press",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .barbell,
            notes: "Jambes tendues en l'air pour supprimer le leg drive. Contrôle la descente jusqu'à la poitrine, garde les omoplates serrées et pousse sans cambrer excessivement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "incline-smith-machine-press",
            name: "Incline Smith Machine Press",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .machine,
            notes: "Banc incliné à 30°. Descends lentement la barre vers le haut des pecs (ligne clavicules), pause courte en étirement puis pousse de façon stable.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "pec-deck-seated-cable-fly",
            name: "Pec Deck / Seated Cable Fly",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: .machine,
            notes: "Coudes légèrement fléchis et verrouillés à cet angle. Cherche un étirement contrôlé en ouverture et serre fort les coudes vers le centre en fin de mouvement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "guillotine-press",
            name: "Guillotine Press",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .barbell,
            notes: "Prise large, coudes ouverts et trajectoire vers le haut de la poitrine/cou. Utilise une charge modérée et un contrôle irréprochable (idéal à la Smith machine).",
            isTrending: true
        ),
        ExerciseSeed(
            id: "weighted-dips",
            name: "Weighted Dips",
            primaryMuscle: .chest,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .bodyweight,
            notes: "Buste incliné vers l'avant, coudes légèrement écartés. Descends jusqu'à un bon étirement pectoral sans douleur d'épaule, puis remonte en gardant la tension.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "developpe-couche-barre",
            name: "Développé couché barre",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .barbell,
            notes: "Omoplates rétractées et abaissées, pieds ancrés au sol. Descends sous contrôle jusqu'au bas des pecs et pousse vers l'arrière au-dessus des épaules."
        ),
        ExerciseSeed(
            id: "developpe-incline-barre",
            name: "Développé incliné barre",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .barbell,
            notes: "Banc réglé entre 25° et 35°. Amène la barre vers le haut de la poitrine, avant-bras verticaux en bas, et garde les épaules basses."
        ),
        ExerciseSeed(
            id: "developpe-decline-barre",
            name: "Développé décliné barre",
            primaryMuscle: .chest,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .barbell,
            notes: "Trajectoire vers la partie inférieure des pectoraux. Contrôle la phase excentrique et évite de rebondir sur la cage thoracique."
        ),
        ExerciseSeed(
            id: "developpe-couche-halteres",
            name: "Développé couché haltères",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .dumbbell,
            notes: "Coudes à environ 45° du buste. Profite de l'amplitude supérieure pour étirer les pecs en bas, puis remonte en convergeant légèrement."
        ),
        ExerciseSeed(
            id: "developpe-incline-halteres",
            name: "Développé incliné haltères",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .dumbbell,
            notes: "Banc à 30° pour cibler le faisceau claviculaire. Descends profondément en gardant la cage haute et pousse sans entrechoquer les haltères."
        ),
        ExerciseSeed(
            id: "ecarte-incline-halteres",
            name: "Écarté incliné haltères",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: .dumbbell,
            notes: "Arc de cercle large avec coudes semi-fléchis. Mets l'accent sur la phase basse d'étirement sans dépasser la mobilité de tes épaules."
        ),
        ExerciseSeed(
            id: "ecarte-couche-halteres",
            name: "Écarté couché haltères",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: .dumbbell,
            notes: "Ouvre les bras sur les côtés en gardant la cage ouverte. Ramène les haltères comme si tu serrais un tronc d'arbre."
        ),
        ExerciseSeed(
            id: "cable-fly-poulie-haute",
            name: "Écarté poulie haute (croisé)",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: .cable,
            notes: "Fais un pas en avant pour créer la tension. Tire vers le bas et le centre pour cibler le bas des pecs avec une contraction continue."
        ),
        ExerciseSeed(
            id: "cable-fly-poulie-basse",
            name: "Écarté poulie basse",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: .cable,
            notes: "Poulies réglées en bas, trajectoire ascendante et convergente devant le haut des pecs. Parfait pour la tension continue sur le faisceau claviculaire."
        ),
        ExerciseSeed(
            id: "chest-press-convergente",
            name: "Chest Press convergente",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .machine,
            notes: "Règle le siège pour que les poignées soient alignées avec le milieu de la poitrine. Pousse de façon explosive et contrôle le retour sur 2 à 3 secondes."
        ),
        ExerciseSeed(
            id: "incline-chest-press-machine",
            name: "Développé incliné machine",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .machine,
            notes: "Dos fermement collé au dossier. Stabilisation maximale pour pousser proche de l'échec sur le haut des pectoraux."
        ),
        ExerciseSeed(
            id: "pompes-classiques",
            name: "Pompes classiques",
            primaryMuscle: .chest,
            secondaryMuscles: [.arms, .shoulders, .abs],
            equipment: .bodyweight,
            notes: "Corps gainé en ligne droite, mains légèrement plus larges que les épaules. Descends la poitrine jusqu'au sol et repousse complètement."
        ),
        ExerciseSeed(
            id: "pompes-deficit",
            name: "Pompes en déficit",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms, .abs],
            equipment: .bodyweight,
            notes: "Mains sur poignées ou disques pour augmenter l'amplitude. Cherche un étirement profond des pecs en bas avec contrôle."
        ),
        ExerciseSeed(
            id: "pullover-haltere",
            name: "Pullover haltère",
            primaryMuscle: .chest,
            secondaryMuscles: [.back],
            equipment: .dumbbell,
            notes: "Allongé sur le banc, coudes légèrement fléchis. Descends l'haltère derrière la tête jusqu'à sentir l'étirement, puis ramène au-dessus de la poitrine."
        )
    ]

    // MARK: - Dos (21)

    private static let back: [ExerciseSeed] = [
        ExerciseSeed(
            id: "sagittal-plane-row",
            name: "Sagittal Plane Row (coudes collés)",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .cable,
            notes: "Prise neutre serrée, coudes collés aux flancs et trajectoire vers la hanche. Minimise le travail du haut du dos pour isoler le grand dorsal.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "iliac-lat-pulldown",
            name: "Iliac Lat Pulldown (tirage unilatéral poulie haute)",
            primaryMuscle: .back,
            secondaryMuscles: [.arms],
            equipment: .cable,
            notes: "Poulie haute alignée avec l'épaule, buste légèrement incliné côté opposé. Tire le coude vers la crête iliaque (hanche) sans tordre le tronc.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "kelso-shrugs",
            name: "Kelso Shrugs (Machine)",
            primaryMuscle: .back,
            secondaryMuscles: [.shoulders],
            equipment: .machine,
            notes: "Poitrine fermement plaquée au coussin d'une machine de tirage ou T-bar supportée, bras tendus. Rétracte uniquement les omoplates vers l'arrière et le haut sans fléchir les coudes, pause d'une seconde puis laisse-les s'ouvrir complètement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "chest-supported-t-bar-row",
            name: "Chest-Supported T-Bar Row",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .machine,
            notes: "Poitrine plaquée au coussin pour éliminer l'élan lombaire. Laisse les omoplates s'ouvrir en bas puis tire fort les coudes vers l'arrière.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "upper-back-row",
            name: "Upper Back Row (coudes ouverts)",
            primaryMuscle: .back,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .cable,
            notes: "Prise large, coudes écartés à 45–70°. Tire vers le milieu/haut de la poitrine en protractant en bas et rétractant fort les omoplates en haut.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "meadows-row",
            name: "Meadows Row",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .barbell,
            notes: "À la landmine, perpendiculaire à la barre. Saisis le bout du manchon en pronation et tire le coude vers l'extérieur avec une grande amplitude.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "traction-lestee",
            name: "Tractions lestées (pronation)",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .bodyweight,
            notes: "Prise un peu plus large que les épaules. Amène le haut du buste vers la barre en abaissant les épaules, descente complète bras tendus."
        ),
        ExerciseSeed(
            id: "traction-supination",
            name: "Tractions supination (Chin-ups)",
            primaryMuscle: .back,
            secondaryMuscles: [.arms],
            equipment: .bodyweight,
            notes: "Paumes vers toi, largeur d'épaules. Excelle pour les grands dorsaux et les biceps : garde le buste fier et contrôle toute la négative."
        ),
        ExerciseSeed(
            id: "traction-assistee-machine",
            name: "Tractions assistées machine",
            primaryMuscle: .back,
            secondaryMuscles: [.arms],
            equipment: .machine,
            notes: "Idéal pour travailler en amplitude complète et en séries longues. Pense à initier le mouvement en abaissant les omoplates."
        ),
        ExerciseSeed(
            id: "rowing-barre",
            name: "Rowing barre pronation",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders, .legs],
            equipment: .barbell,
            notes: "Buste penché à 45°, dos neutre et gainé. Tire la barre vers le nombril ou bas des pecs sans donner d'à-coup avec les lombaires."
        ),
        ExerciseSeed(
            id: "pendlay-row",
            name: "Pendlay Row",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders, .legs],
            equipment: .barbell,
            notes: "Buste presque parallèle au sol, départ mort depuis le sol à chaque répétition. Tirage explosif vers le bas du sternum, retour contrôlé."
        ),
        ExerciseSeed(
            id: "deadlift-conventionnel",
            name: "Soulevé de terre conventionnel",
            primaryMuscle: .back,
            secondaryMuscles: [.legs, .arms],
            equipment: .barbell,
            notes: "Barre collée aux tibias, dos parfaitement neutre, gainage 360°. Pousse le sol avec les jambes puis verrouille les hanches sans hyperextension."
        ),
        ExerciseSeed(
            id: "rack-pull",
            name: "Rack Pull",
            primaryMuscle: .back,
            secondaryMuscles: [.legs, .arms],
            equipment: .barbell,
            notes: "Barre sur sécurités juste sous ou au niveau des genoux. Surcharge efficace pour les trapèzes, érecteurs du rachis et le verrouillage."
        ),
        ExerciseSeed(
            id: "rowing-haltere-unilateral",
            name: "Rowing haltère unilatéral",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .dumbbell,
            notes: "Appui stable sur banc ou rack. Laisse l'épaule s'étirer en bas, puis tire l'haltère en arc de cercle vers la hanche."
        ),
        ExerciseSeed(
            id: "rowing-incline-halteres",
            name: "Rowing buste appuyé haltères",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .dumbbell,
            notes: "Ventre sur banc incliné à 30–45°. Zéro triche lombaire : concentre-toi sur le serrage des omoplates et la descente lente."
        ),
        ExerciseSeed(
            id: "tirage-vertical-large",
            name: "Tirage vertical prise large",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .cable,
            notes: "Buste légèrement incliné en arrière. Tire la barre vers les clavicules en dirigeant les coudes vers le sol, sans tirer dans le dos."
        ),
        ExerciseSeed(
            id: "tirage-vertical-neutre",
            name: "Tirage vertical prise neutre serrée",
            primaryMuscle: .back,
            secondaryMuscles: [.arms],
            equipment: .cable,
            notes: "Poignée V ou prise neutre largeur d'épaules. Amène les coudes près du corps vers le bas du buste pour un fort recrutement des dorsaux."
        ),
        ExerciseSeed(
            id: "tirage-horizontal-poulie",
            name: "Tirage horizontal poulie basse",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .cable,
            notes: "Colonne neutre, cage ouverte. Laisse les bras s'allonger sans arrondir le bas du dos, puis tire vers le nombril en serrant les omoplates."
        ),
        ExerciseSeed(
            id: "straight-arm-pulldown",
            name: "Pullover poulie haute (bras tendus)",
            primaryMuscle: .back,
            secondaryMuscles: [.abs],
            equipment: .cable,
            notes: "Coudes légèrement déverrouillés et fixes. Abaisse la barre ou corde vers les cuisses en isolant le grand dorsal sans fléchir les biceps."
        ),
        ExerciseSeed(
            id: "machine-high-row",
            name: "High Row machine convergente",
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .machine,
            notes: "Poitrine bien collée au support. Tire en arc descendant vers les flancs, avec une pause d'une seconde en contraction."
        ),
        ExerciseSeed(
            id: "shrugs-barre",
            name: "Shrugs barre",
            primaryMuscle: .back,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "Monte les épaules verticalement vers les oreilles sans les enrouler. Marque une seconde en haut et descends lentement."
        )
    ]

    // MARK: - Épaules (23)

    private static let shoulders: [ExerciseSeed] = [
        ExerciseSeed(
            id: "top-half-seated-dumbbell-shoulder-press",
            name: "Top Half Seated Dumbbell Shoulder Press",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms],
            equipment: .dumbbell,
            notes: "Dossier à 75–80°. Amplitude partielle sur la moitié supérieure (du haut du front jusqu'au quasi-verrouillage) pour maintenir une tension continue intense sur les deltoïdes latéraux et antérieurs.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-lateral-raise",
            name: "Cuffed Lateral Raise (poulie)",
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette fixée au poignet/avant-bras, poulie à hauteur de main. Supprime la fatigue de la poigne et aligne la résistance avec l'épaule dès le bas du mouvement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-egyptian-lateral-raise",
            name: "Cuffed Egyptian Lateral Raise",
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette à la poulie basse, corps incliné en tenant le montant. Monte le bras dans le plan scapulaire pour maximiser le bras de levier et l'étirement du deltoïde latéral.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-y-raise",
            name: "Cuffed Y-Raise (poulie)",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .cable,
            notes: "Manchettes croisées devant toi sur poulies basses. Lève les bras en Y avec un contrôle fluide pour isoler deltoïdes latéraux et trapèzes inférieurs sans solliciter la poigne.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-rear-delt-fly",
            name: "Cuffed Rear Delt Fly (poulie)",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .cable,
            notes: "Manchettes sur poulies croisées à hauteur d'épaules. Ouvre les bras vers l'arrière et l'extérieur en gardant les omoplates stables pour une isolation pure de l'arrière d'épaule.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-front-raise",
            name: "Cuffed Front Raise (poulie)",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.chest],
            equipment: .cable,
            notes: "Dos à la poulie basse avec manchette au poignet. Élève le bras devant toi dans un léger arc jusqu'à hauteur d'épaules, tension continue dès la position basse.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "egyptian-lateral-raise",
            name: "Egyptian Lateral Raise (poulie basse)",
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Tiens le montant de la poulie et penche-toi à l'opposé. Lève le bras dans le plan scapulaire pour une tension maximale dès le bas du mouvement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "y-raises-poulie",
            name: "Y-Raises à la poulie",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .cable,
            notes: "Câbles croisés devant toi, poulies basses. Lève les bras en Y au-dessus des épaules pour cibler le faisceau latéral et les trapèzes inférieurs.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "reverse-pec-deck",
            name: "Reverse Pec Deck",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .machine,
            notes: "Poitrine collée au coussin, épaules abaissées. Ouvre les bras vers l'arrière en pensant à éloigner les mains de toi pour isoler l'arrière d'épaule.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "seated-dumbbell-overhead-press",
            name: "Seated Dumbbell Overhead Press",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms, .chest],
            equipment: .dumbbell,
            notes: "Dossier à 75–80° (légèrement incliné). Coudes légèrement devant le buste dans le plan scapulaire, descends aux oreilles et pousse de façon stable.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "lu-raises",
            name: "Lu Raises",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .dumbbell,
            notes: "Élévations latérales complètes jusqu'au-dessus de la tête en rotation externe (pouces vers le haut). Charge légère, contrôle exemplaire.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "developpe-militaire-barre",
            name: "Développé militaire barre debout",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms, .abs],
            equipment: .barbell,
            notes: "Fessiers et abdos contractés. Pousse la barre en ligne droite en reculant légèrement le visage, puis engage la tête en avant en haut."
        ),
        ExerciseSeed(
            id: "developpe-militaire-smith",
            name: "Développé épaules Smith Machine",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms, .chest],
            equipment: .machine,
            notes: "Dossier réglé presque vertical. Trajectoire guidée permettant de se concentrer pleinement sur l'effort des deltoïdes antérieurs."
        ),
        ExerciseSeed(
            id: "developpe-arnold",
            name: "Développé Arnold haltères",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms],
            equipment: .dumbbell,
            notes: "Pars paumes face à toi devant le menton, puis pivote progressivement vers l'extérieur en montant. Contrôle le mouvement inverse."
        ),
        ExerciseSeed(
            id: "elevations-laterales-halteres",
            name: "Élévations latérales haltères",
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Légère flexion de coude, monte les bras à 30° vers l'avant (plan scapulaire) jusqu'à l'horizontale sans hausser les trapèzes."
        ),
        ExerciseSeed(
            id: "elevations-laterales-poulie-hauteur",
            name: "Élévations latérales poulie poignet",
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Poulie placée à hauteur du poignet pour un profil de résistance optimal au début du mouvement. Pense à pousser le mur loin de toi."
        ),
        ExerciseSeed(
            id: "elevations-laterales-machine",
            name: "Élévations latérales machine",
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Coudes bien calés contre les coussins. Monte de manière fluide sans à-coup et retiens la descente pendant 2 secondes."
        ),
        ExerciseSeed(
            id: "elevations-frontales-halteres",
            name: "Élévations frontales haltères",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.chest],
            equipment: .dumbbell,
            notes: "Buste immobile, monte les haltères devant toi jusqu'à hauteur d'yeux en prise neutre ou pronation sans balancer les hanches."
        ),
        ExerciseSeed(
            id: "face-pull-corde",
            name: "Face Pull à la corde",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .cable,
            notes: "Poulie à hauteur du visage. Tire vers le front en écartant la corde et en réalisant une rotation externe des épaules."
        ),
        ExerciseSeed(
            id: "oiseau-buste-penche-halteres",
            name: "Oiseau buste penché haltères",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .dumbbell,
            notes: "Buste presque parallèle au sol ou appuyé sur banc. Lève les bras sur les côtés en ciblant le faisceau postérieur."
        ),
        ExerciseSeed(
            id: "tirage-menton-poulie",
            name: "Tirage menton poulie corde",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back, .arms],
            equipment: .cable,
            notes: "Tire les coudes vers le haut et légèrement sur les côtés avec une corde pour préserver la mobilité des poignets et des épaules."
        ),
        ExerciseSeed(
            id: "shoulder-press-machine",
            name: "Shoulder Press machine",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms],
            equipment: .machine,
            notes: "Siège réglé pour aligner les poignées avec les oreilles. Parfait pour accumuler du volume lourd en toute sécurité."
        ),
        ExerciseSeed(
            id: "pike-push-up",
            name: "Pike Push-up",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms, .chest],
            equipment: .bodyweight,
            notes: "Hanches levées en V inversé. Descends le sommet de la tête devant tes mains puis repousse fort dans l'axe du buste."
        )
    ]

    // MARK: - Bras (28)

    private static let arms: [ExerciseSeed] = [
        ExerciseSeed(
            id: "recline-dumbbell-curl",
            name: "Recline Dumbbell Curl (banc incliné)",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Assis bien adossé sur un banc incliné (45–60°), épaules en arrière. Garde les coudes verticaux et fixes pour placer la longue portion du biceps en étirement maximal dès le bas.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-bayesian-cable-curl",
            name: "Cuffed Bayesian Cable Curl",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Dos à la poulie basse, manchette attachée au poignet ou avant-bras. Élimine la fatigue du grip et garde le coude en arrière du buste pour un étirement optimal du biceps.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-triceps-extension",
            name: "Cuffed Triceps Extension (poulie)",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette sur poulie haute, coude calé près du buste. Pousse vers le bas en verrouillant complètement l'extension sans tension inutile dans le poignet.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-overhead-triceps-extension",
            name: "Cuffed Overhead Triceps Extension",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Dos à la poulie avec manchette, bras au-dessus de la tête. Étire profondément la longue portion du triceps derrière la nuque puis étends proprement le coude.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-cross-body-extension",
            name: "Cuffed Cross-Body Cable Extension",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette à la poulie haute, bras en travers du torse. Aligne parfaitement le câble avec l'avant-bras pour une extension du triceps fluide et sans limite de grip.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "jm-press-barre",
            name: "JM Press (Barre)",
            primaryMuscle: .arms,
            secondaryMuscles: [.chest, .shoulders],
            equipment: .barbell,
            notes: "Hybride entre développé serré et barre au front. Descends la barre vers le haut du cou/menton en laissant les avant-bras se replier sur les biceps, puis pousse explosif.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "jm-press-smith-machine",
            name: "JM Press (Smith Machine / Machine)",
            primaryMuscle: .arms,
            secondaryMuscles: [.chest, .shoulders],
            equipment: .machine,
            notes: "Même trajectoire contrôlée qu'à la barre libre, avec la stabilité guidée de la Smith machine pour charger lourd en toute confiance.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "jm-press-halteres",
            name: "JM Press (Haltères)",
            primaryMuscle: .arms,
            secondaryMuscles: [.chest, .shoulders],
            equipment: .dumbbell,
            notes: "Prise neutre respectueuse des poignets et coudes. Descends les haltères vers l'arrière des épaules/clavicules avant d'étendre les coudes.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "bayesian-cable-curl",
            name: "Bayesian Cable Curl",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Dos à la poulie basse, un pas en avant pour placer l'épaule en extension. Garde le coude fixe derrière le buste pour étirer maximalement le biceps.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "katana-triceps-extension",
            name: "Katana Triceps Extension",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Deux câbles croisés derrière toi à hauteur de hanche/épaule. Étends les bras en diagonale au-dessus des épaules pour cibler la longue portion sans gêne articulaire.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "preacher-curl-unilateral",
            name: "Preacher Curl Unilatéral",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Aisselle bien calée sur le pupitre, contrôle la descente sans verrouiller brutalement le coude. Tension énorme en position étirée.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "overhead-cable-triceps-extension",
            name: "Overhead Cable Triceps Extension",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Dos à la poulie (corde ou deux poignées), coudes pointant en avant/haut. Étire profondément la longue portion derrière la tête puis tends complètement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cross-body-cable-extension",
            name: "Cross-body Cable Extension",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Poulie haute sans accessoire ou avec manchette. Tire en travers du corps en alignant la trajectoire du câble avec le coude pour une isolation pure.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "curl-barre-ez",
            name: "Curl barre EZ",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "La prise semi-supination soulage les poignets. Coudes près des côtes, évite tout balancement du bas du dos."
        ),
        ExerciseSeed(
            id: "curl-barre-droite",
            name: "Curl barre droite",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "Supination complète pour recruter fort les deux chefs du biceps. Contrôle la négative jusqu'à l'extension quasi totale."
        ),
        ExerciseSeed(
            id: "curl-halteres-alterne",
            name: "Curl haltères alterné",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Pivote progressivement l'auriculaire vers l'extérieur en montant pour une supination maximale."
        ),
        ExerciseSeed(
            id: "curl-incline-halteres",
            name: "Curl incliné haltères",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Banc à 45–60°, épaules bien plaquées contre le dossier. Garde les coudes verticaux pour maintenir l'étirement du biceps."
        ),
        ExerciseSeed(
            id: "curl-marteau-halteres",
            name: "Curl marteau haltères",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Prise neutre pour cibler le brachial et le brachio-radial. Garde les poignets solides et contrôle le retour."
        ),
        ExerciseSeed(
            id: "curl-pupitre-machine",
            name: "Curl pupitre machine (Larry Scott)",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Tension constante et stabilité maximale. Descends sous contrôle et contracte fortement en haut sans soulever les coudes."
        ),
        ExerciseSeed(
            id: "curl-poulie-basse",
            name: "Curl poulie basse barre droite",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Un léger pas en arrière maintient la tension même en position basse. Mouvement fluide et propre."
        ),
        ExerciseSeed(
            id: "curl-araignee-halteres",
            name: "Spider Curl haltères",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Ventre appuyé sur banc incliné, bras pendant à la verticale. Pic de contraction très fort en haut du mouvement."
        ),
        ExerciseSeed(
            id: "skullcrusher-barre-ez",
            name: "Barre au front (Skullcrusher EZ)",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "Amène la barre légèrement derrière la tête plutôt que sur le front pour garder une tension constante sur les triceps."
        ),
        ExerciseSeed(
            id: "developpe-couche-prise-serree",
            name: "Développé couché prise serrée",
            primaryMuscle: .arms,
            secondaryMuscles: [.chest, .shoulders],
            equipment: .barbell,
            notes: "Mains écartées à largeur d'épaules, coudes rentrés près du buste. Excellent mouvement de surcharge mécanique pour les triceps."
        ),
        ExerciseSeed(
            id: "triceps-pushdown-corde",
            name: "Extension triceps corde poulie haute",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Coudes fixes le long du corps. Écarte les extrémités de la corde en bas pour verrouiller complètement la contraction."
        ),
        ExerciseSeed(
            id: "triceps-pushdown-barre",
            name: "Extension triceps barre droite poulie",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Léger penchement en avant, épaules basses. Permet d'utiliser plus de charge qu'à la corde tout en gardant un contrôle strict."
        ),
        ExerciseSeed(
            id: "dips-triceps",
            name: "Dips triceps (buste droit)",
            primaryMuscle: .arms,
            secondaryMuscles: [.chest, .shoulders],
            equipment: .bodyweight,
            notes: "Buste aussi vertical que possible et coudes serrés vers l'arrière pour transférer l'effort sur les triceps."
        ),
        ExerciseSeed(
            id: "dips-banc",
            name: "Dips sur banc",
            primaryMuscle: .arms,
            secondaryMuscles: [.shoulders],
            equipment: .bodyweight,
            notes: "Dos proche du banc, descends sans dépasser les 90° de flexion de coude si tes épaules sont sensibles."
        ),
        ExerciseSeed(
            id: "wrist-curl-barre",
            name: "Curl poignets avant-bras barre",
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "Avant-bras posés sur les cuisses ou un banc, paumes vers le haut. Roule la barre jusqu'au bout des doigts puis enroule les poignets."
        )
    ]

    // MARK: - Jambes (25)

    private static let legs: [ExerciseSeed] = [
        ExerciseSeed(
            id: "cuffed-cable-kickback",
            name: "Cuffed Cable Glute Kickback",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette de cheville sur poulie basse, buste légèrement incliné et gainé. Étends la hanche vers l'arrière et légèrement vers l'extérieur en contractant fort le grand fessier sans cambrer.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-cable-hip-abduction",
            name: "Cuffed Cable Hip Abduction",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette à la cheville, appui stable sur le montant. Écarte la jambe sur le côté et légèrement vers l'arrière pour isoler le moyen fessier avec une tension constante.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "pendulum-squat",
            name: "Pendulum Squat",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Pieds bas/moyens sur la plateforme. Exploite l'énorme flexion de genou et le soutien dorsal pour détruire les quadriceps sans fatigue lombaire.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "hack-squat",
            name: "Hack Squat",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Dos et fessiers plaqués au dossier, pieds plutôt bas si la mobilité de cheville le permet. Descends profondément sous contrôle.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "belt-squat",
            name: "Belt Squat",
            primaryMuscle: .legs,
            secondaryMuscles: [.abs],
            equipment: .machine,
            notes: "Charge suspendue à la ceinture : zéro compression vertébrale. Parfait pour accumuler du volume intense sur les quadriceps et fessiers.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "sissy-squat",
            name: "Sissy Squat",
            primaryMuscle: .legs,
            secondaryMuscles: [.abs],
            equipment: .bodyweight,
            notes: "Hanches verrouillées en extension, pousse les genoux loin en avant en penchant le buste en arrière. Étirement maximal du droit fémoral.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "bulgarian-split-squat",
            name: "Bulgarian Split Squat",
            primaryMuscle: .legs,
            secondaryMuscles: [.abs],
            equipment: .dumbbell,
            notes: "Pied arrière posé sans forcer dessus. Buste droit et genou avant loin pour cibler les quads, ou buste penché pour accentuer les fessiers.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "seated-leg-curl",
            name: "Seated Leg Curl",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Hanches fléchies pour placer les ischios en position étirée (hypertrophie supérieure). Cale bien la sangle sur les cuisses et contrôle le retour.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "nordic-hamstring-curl",
            name: "Nordic Hamstring Curl",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .bodyweight,
            notes: "Chevilles fixées, hanches alignées. Retiens la chute vers l'avant le plus lentement possible avec les ischios avant de repousser au sol.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "hip-thrust-machine",
            name: "Hip Thrust Machine",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Sangle bien ajustée sur les hanches, menton rentré. Pousse à travers les talons et marque une forte contraction fessière en haut sans cambrer.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "deficit-romanian-deadlift",
            name: "Deficit Romanian Deadlift",
            primaryMuscle: .legs,
            secondaryMuscles: [.back],
            equipment: .barbell,
            notes: "Debout sur un petit plateau ou disques. Pousse les hanches vers l'arrière, barre collée aux jambes, jusqu'à un étirement intense des ischios.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "squat-barre-high-bar",
            name: "Squat barre (High Bar)",
            primaryMuscle: .legs,
            secondaryMuscles: [.abs, .back],
            equipment: .barbell,
            notes: "Barre haute sur les trapèzes, torse gainé. Descends sous la parallèle en gardant les genoux alignés avec les pointes de pieds."
        ),
        ExerciseSeed(
            id: "front-squat-barre",
            name: "Front Squat barre",
            primaryMuscle: .legs,
            secondaryMuscles: [.abs, .back],
            equipment: .barbell,
            notes: "Coudes hauts, buste très vertical. Sollicite fortement les quadriceps et le haut du dos."
        ),
        ExerciseSeed(
            id: "romanian-deadlift-barre",
            name: "Soulevé de terre jambes tendues (RDL)",
            primaryMuscle: .legs,
            secondaryMuscles: [.back],
            equipment: .barbell,
            notes: "Genoux légèrement fléchis et figés. Tout le mouvement vient de la charnière de hanche, dos plat du début à la fin."
        ),
        ExerciseSeed(
            id: "hip-thrust-barre",
            name: "Hip Thrust barre",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "Omoplates appuyées sur le banc, tibias verticaux en haut. Monte le bassin jusqu'à l'extension complète en rétroversion."
        ),
        ExerciseSeed(
            id: "leg-press-45",
            name: "Presse à cuisses 45°",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Descends le maximum d'amplitude sans décoller le bas du dos du dossier. Ne verrouille pas brutalement les genoux en haut."
        ),
        ExerciseSeed(
            id: "leg-extension",
            name: "Leg Extension",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Penche légèrement le dossier en arrière si possible pour étirer le droit fémoral. Marque une pause en extension complète."
        ),
        ExerciseSeed(
            id: "lying-leg-curl",
            name: "Lying Leg Curl (allongé)",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Plaque le bassin contre le banc pour éviter de cambrer. Tire les talons vers les fessiers et freine la descente."
        ),
        ExerciseSeed(
            id: "adductor-machine",
            name: "Adducteurs machine",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Contrôle l'ouverture pour profiter d'un étirement progressif, puis referme fermement les jambes sans à-coup."
        ),
        ExerciseSeed(
            id: "abductor-machine",
            name: "Abducteurs machine",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Buste droit ou légèrement penché vers l'avant pour accentuer le moyen et grand fessier. Pause d'une seconde en ouverture."
        ),
        ExerciseSeed(
            id: "fentes-marchees-halteres",
            name: "Fentes marchées haltères",
            primaryMuscle: .legs,
            secondaryMuscles: [.abs],
            equipment: .dumbbell,
            notes: "Fais des pas stables, effleure le sol avec le genou arrière et pousse dans toute la plante du pied avant."
        ),
        ExerciseSeed(
            id: "goblet-squat",
            name: "Goblet Squat haltère",
            primaryMuscle: .legs,
            secondaryMuscles: [.abs],
            equipment: .dumbbell,
            notes: "Haltère contre le sternum, coudes entre les genoux en bas. Excellent pour perfectionner la profondeur de squat."
        ),
        ExerciseSeed(
            id: "rdl-halteres",
            name: "RDL haltères",
            primaryMuscle: .legs,
            secondaryMuscles: [.back],
            equipment: .dumbbell,
            notes: "Haltères glissant le long des cuisses. Garde les épaules abaissées et remonte en contractant fort les fessiers."
        ),
        ExerciseSeed(
            id: "mollets-debout-machine",
            name: "Mollets debout machine",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Marque une pause de 2 secondes en bas en étirement complet (crucial pour les mollets), puis pousse haut sur les gros orteils."
        ),
        ExerciseSeed(
            id: "mollets-assis-machine",
            name: "Mollets assis machine",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Genoux fléchis pour cibler le soléaire. Même règle : pause franche en bas en étirement et amplitude totale."
        )
    ]

    // MARK: - Abdos (13)

    private static let abs: [ExerciseSeed] = [
        ExerciseSeed(
            id: "crunch-poulie-haute",
            name: "Crunch poulie haute à genoux",
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Corde près des oreilles, hanches fixes. Enroule la colonne vertébrale en rapprochant la cage thoracique du bassin (ne tire pas avec les bras)."
        ),
        ExerciseSeed(
            id: "hanging-leg-raise",
            name: "Relevé de jambes suspendu (Hanging Leg Raise)",
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .bodyweight,
            notes: "L'essentiel est d'enrouler le bassin vers le haut (rétroversion), pas simplement de lever les cuisses. Évite le balancement."
        ),
        ExerciseSeed(
            id: "ab-wheel-rollout",
            name: "Ab Wheel Rollout",
            primaryMuscle: .abs,
            secondaryMuscles: [.shoulders, .back],
            equipment: .bodyweight,
            notes: "Garde le bassin légèrement en rétroversion et les fessiers serrés. Déroule aussi loin que tu peux sans creuser le bas du dos."
        ),
        ExerciseSeed(
            id: "crunch-machine",
            name: "Crunch machine lestée",
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Permet une surcharge progressive précise sur les grands droits. Expire fort en enroulant le buste et contrôle le retour."
        ),
        ExerciseSeed(
            id: "gainage-planche",
            name: "Planche ventrale (gainage)",
            primaryMuscle: .abs,
            secondaryMuscles: [.shoulders],
            equipment: .bodyweight,
            notes: "Coudes sous les épaules, fessiers et abdos contractés au maximum comme si tu voulais rapprocher coudes et orteils."
        ),
        ExerciseSeed(
            id: "gainage-lateral",
            name: "Planche latérale",
            primaryMuscle: .abs,
            secondaryMuscles: [.shoulders],
            equipment: .bodyweight,
            notes: "Corps aligné de la tête aux pieds, hanches hautes. Cible la stabilité des obliques et du carré des lombes."
        ),
        ExerciseSeed(
            id: "woodchopper-poulie",
            name: "Woodchopper poulie (obliques)",
            primaryMuscle: .abs,
            secondaryMuscles: [.shoulders],
            equipment: .cable,
            notes: "Rotation initiée par le tronc, bras presque tendus. Contrôle aussi bien la phase de tirage que le retour."
        ),
        ExerciseSeed(
            id: "pallof-press-poulie",
            name: "Pallof Press poulie",
            primaryMuscle: .abs,
            secondaryMuscles: [.shoulders],
            equipment: .cable,
            notes: "Exercice d'anti-rotation. Tends les bras droit devant le sternum et résiste à la traction latérale du câble sans bouger les épaules."
        ),
        ExerciseSeed(
            id: "dead-bug",
            name: "Dead Bug",
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .bodyweight,
            notes: "Bas du dos plaqué au sol en permanence. Allonge simultanément un bras et la jambe opposée lentement en expirant."
        ),
        ExerciseSeed(
            id: "dragon-flag",
            name: "Dragon Flag",
            primaryMuscle: .abs,
            secondaryMuscles: [.back],
            equipment: .bodyweight,
            notes: "Appui sur le haut du dos/omoplates. Garde le corps parfaitement rigide des épaules aux pieds pendant la descente lente."
        ),
        ExerciseSeed(
            id: "crunch-decline-leste",
            name: "Crunch décliné lesté",
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .bodyweight,
            notes: "Disque ou haltère tenu sur la poitrine. Concentre-toi sur la flexion de la colonne plutôt que de remonter tout le buste."
        ),
        ExerciseSeed(
            id: "toes-to-bar",
            name: "Toes to Bar",
            primaryMuscle: .abs,
            secondaryMuscles: [.back],
            equipment: .bodyweight,
            notes: "Suspendu à la barre, enroule activement le bassin et amène les orteils vers la barre avec une descente contrôlée."
        ),
        ExerciseSeed(
            id: "russian-twist-haltere",
            name: "Russian Twist haltère",
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Buste incliné en arrière, dos neutre. Tourne les épaules de chaque côté plutôt que de simplement balancer les mains."
        )
    ]
}
