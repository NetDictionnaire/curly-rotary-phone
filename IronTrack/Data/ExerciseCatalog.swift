import Foundation

/// Modèle léger utilisé pour initialiser le catalogue d'exercices intégré.
struct ExerciseSeed: Sendable {
    let id: String
    let name: String
    let aliases: [String]
    let primaryMuscle: MuscleGroup
    let secondaryMuscles: [MuscleGroup]
    let equipment: Equipment
    let notes: String
    let isTrending: Bool

    init(
        id: String,
        name: String,
        aliases: [String] = [],
        primaryMuscle: MuscleGroup,
        secondaryMuscles: [MuscleGroup] = [],
        equipment: Equipment,
        notes: String,
        isTrending: Bool = false
    ) {
        self.id = id
        self.name = name
        self.aliases = aliases
        self.primaryMuscle = primaryMuscle
        self.secondaryMuscles = secondaryMuscles
        self.equipment = equipment
        self.notes = notes
        self.isTrending = isTrending
    }
}

/// Catalogue complet de 129 exercices (noms anglais internationaux, alias bilingues FR/EN et conseils en français).
enum ExerciseCatalog {
    static let all: [ExerciseSeed] = chest + back + shoulders + arms + legs + abs

    static func seed(for id: String) -> ExerciseSeed? {
        byID[id]
    }

    static func aliases(for id: String) -> [String] {
        byID[id]?.aliases ?? []
    }

    private static let byID: [String: ExerciseSeed] = Dictionary(
        uniqueKeysWithValues: all.map { ($0.id, $0) }
    )

    // MARK: - Chest (19)

    private static let chest: [ExerciseSeed] = [
        ExerciseSeed(
            id: "larsen-press",
            name: "Larsen Press",
            aliases: ["développé larsen", "developpe couche jambes en l'air", "feet up bench press"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .barbell,
            notes: "Jambes tendues en l'air pour supprimer le leg drive. Contrôle la descente jusqu'à la poitrine, garde les omoplates serrées et pousse sans cambrer excessivement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "incline-smith-machine-press",
            name: "Incline Smith Machine Press",
            aliases: ["développé incliné smith", "developpe incline smith machine", "incline smith press", "haut des pecs smith"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .machine,
            notes: "Banc incliné à 30°. Descends lentement la barre vers le haut des pecs (ligne clavicules), pause courte en étirement puis pousse de façon stable.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "pec-deck-seated-cable-fly",
            name: "Pec Deck / Seated Cable Fly",
            aliases: ["pec deck", "butterfly", "écarté machine", "ecarte assis poulie", "chest fly machine"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: .machine,
            notes: "Coudes légèrement fléchis et verrouillés à cet angle. Cherche un étirement contrôlé en ouverture et serre fort les coudes vers le centre en fin de mouvement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "guillotine-press",
            name: "Guillotine Press",
            aliases: ["développé guillotine", "developpe cou", "gironda neck press", "neck press"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .barbell,
            notes: "Prise large, coudes ouverts et trajectoire vers le haut de la poitrine/cou. Utilise une charge modérée et un contrôle irréprochable (idéal à la Smith machine).",
            isTrending: true
        ),
        ExerciseSeed(
            id: "weighted-dips",
            name: "Weighted Dips (Chest)",
            aliases: ["dips lestés pecs", "dips leste pectoraux", "dips poitrine", "chest dips"],
            primaryMuscle: .chest,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .bodyweight,
            notes: "Buste incliné vers l'avant, coudes légèrement écartés. Descends jusqu'à un bon étirement pectoral sans douleur d'épaule, puis remonte en gardant la tension.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "developpe-couche-barre",
            name: "Flat Barbell Bench Press",
            aliases: ["développé couché barre", "developpe couche", "dc barre", "bench press", "bench"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .barbell,
            notes: "Omoplates rétractées et abaissées, pieds ancrés au sol. Descends sous contrôle jusqu'au bas des pecs et pousse vers l'arrière au-dessus des épaules."
        ),
        ExerciseSeed(
            id: "developpe-incline-barre",
            name: "Incline Barbell Bench Press",
            aliases: ["développé incliné barre", "developpe incline barre", "di barre", "incline bench press"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .barbell,
            notes: "Banc réglé entre 25° et 35°. Amène la barre vers le haut de la poitrine, avant-bras verticaux en bas, et garde les épaules basses."
        ),
        ExerciseSeed(
            id: "developpe-decline-barre",
            name: "Decline Barbell Bench Press",
            aliases: ["développé décliné barre", "developpe decline barre", "dd barre", "decline bench"],
            primaryMuscle: .chest,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .barbell,
            notes: "Trajectoire vers la partie inférieure des pectoraux. Contrôle la phase excentrique et évite de rebondir sur la cage thoracique."
        ),
        ExerciseSeed(
            id: "developpe-couche-halteres",
            name: "Flat Dumbbell Bench Press",
            aliases: ["développé couché haltères", "developpe couche halteres", "dc halteres", "db bench press", "db bench"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .dumbbell,
            notes: "Coudes à environ 45° du buste. Profite de l'amplitude supérieure pour étirer les pecs en bas, puis remonte en convergeant légèrement."
        ),
        ExerciseSeed(
            id: "developpe-incline-halteres",
            name: "Incline Dumbbell Press",
            aliases: ["développé incliné haltères", "developpe incline halteres", "di halteres", "incline db press"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .dumbbell,
            notes: "Banc à 30° pour cibler le faisceau claviculaire. Descends profondément en gardant la cage haute et pousse sans entrechoquer les haltères."
        ),
        ExerciseSeed(
            id: "ecarte-incline-halteres",
            name: "Incline Dumbbell Fly",
            aliases: ["écarté incliné haltères", "ecarte incline halteres", "fly incliné", "incline fly"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: .dumbbell,
            notes: "Arc de cercle large avec coudes semi-fléchis. Mets l'accent sur la phase basse d'étirement sans dépasser la mobilité de tes épaules."
        ),
        ExerciseSeed(
            id: "ecarte-couche-halteres",
            name: "Flat Dumbbell Fly",
            aliases: ["écarté couché haltères", "ecarte couche halteres", "db fly", "chest fly"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: .dumbbell,
            notes: "Ouvre les bras sur les côtés en gardant la cage ouverte. Ramène les haltères comme si tu serrais un tronc d'arbre."
        ),
        ExerciseSeed(
            id: "cable-fly-poulie-haute",
            name: "High-to-Low Cable Fly",
            aliases: ["écarté poulie haute", "ecarte poulie haute croise", "vis a vis poulie haute", "cable crossover"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: .cable,
            notes: "Fais un pas en avant pour créer la tension. Tire vers le bas et le centre pour cibler le bas des pecs avec une contraction continue."
        ),
        ExerciseSeed(
            id: "cable-fly-poulie-basse",
            name: "Low-to-High Cable Fly",
            aliases: ["écarté poulie basse", "ecarte poulie basse", "low cable fly", "haut des pecs poulie"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: .cable,
            notes: "Poulies réglées en bas, trajectoire ascendante et convergente devant le haut des pecs. Parfait pour la tension continue sur le faisceau claviculaire."
        ),
        ExerciseSeed(
            id: "chest-press-convergente",
            name: "Converging Chest Press Machine",
            aliases: ["chest press convergente", "développé assis machine", "presse pectoraux", "machine chest press"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .machine,
            notes: "Règle le siège pour que les poignées soient alignées avec le milieu de la poitrine. Pousse de façon explosive et contrôle le retour sur 2 à 3 secondes."
        ),
        ExerciseSeed(
            id: "incline-chest-press-machine",
            name: "Incline Chest Press Machine",
            aliases: ["développé incliné machine", "developpe incline machine", "presse inclinée pecs", "incline machine press"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .machine,
            notes: "Dos fermement collé au dossier. Stabilisation maximale pour pousser proche de l'échec sur le haut des pectoraux."
        ),
        ExerciseSeed(
            id: "pompes-classiques",
            name: "Push-Up",
            aliases: ["pompes classiques", "pompes", "pushups", "push up"],
            primaryMuscle: .chest,
            secondaryMuscles: [.arms, .shoulders, .abs],
            equipment: .bodyweight,
            notes: "Corps gainé en ligne droite, mains légèrement plus larges que les épaules. Descends la poitrine jusqu'au sol et repousse complètement."
        ),
        ExerciseSeed(
            id: "pompes-deficit",
            name: "Deficit Push-Up",
            aliases: ["pompes en déficit", "pompes deficit", "pompes poignées", "deep push up"],
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .arms, .abs],
            equipment: .bodyweight,
            notes: "Mains sur poignées ou disques pour augmenter l'amplitude. Cherche un étirement profond des pecs en bas avec contrôle."
        ),
        ExerciseSeed(
            id: "pullover-haltere",
            name: "Dumbbell Pullover",
            aliases: ["pullover haltère", "pullover haltere", "pull over", "db pullover"],
            primaryMuscle: .chest,
            secondaryMuscles: [.back],
            equipment: .dumbbell,
            notes: "Allongé sur le banc, coudes légèrement fléchis. Descends l'haltère derrière la tête jusqu'à sentir l'étirement, puis ramène au-dessus de la poitrine."
        )
    ]

    // MARK: - Back (21)

    private static let back: [ExerciseSeed] = [
        ExerciseSeed(
            id: "sagittal-plane-row",
            name: "Sagittal Plane Row",
            aliases: ["rowing plan sagittal", "rowing coudes collés", "rowing coudes colles", "tirage dorsal coude colle", "lat row"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .cable,
            notes: "Prise neutre serrée, coudes collés aux flancs et trajectoire vers la hanche. Minimise le travail du haut du dos pour isoler le grand dorsal.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "iliac-lat-pulldown",
            name: "Iliac Lat Pulldown",
            aliases: ["tirage iliaque unilatéral", "tirage unilateral poulie haute", "iliac pulldown", "single arm lat pulldown", "grand dorsal poulie"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms],
            equipment: .cable,
            notes: "Poulie haute alignée avec l'épaule, buste légèrement incliné côté opposé. Tire le coude vers la crête iliaque (hanche) sans tordre le tronc.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "kelso-shrugs",
            name: "Kelso Shrugs (Machine)",
            aliases: ["kelso shrugs", "shrug kelso machine", "rétraction scapulaire machine", "retraction omoplates machine"],
            primaryMuscle: .back,
            secondaryMuscles: [.shoulders],
            equipment: .machine,
            notes: "Poitrine fermement plaquée au coussin d'une machine de tirage ou T-bar supportée, bras tendus. Rétracte uniquement les omoplates vers l'arrière et le haut sans fléchir les coudes, pause d'une seconde puis laisse-les s'ouvrir complètement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "chest-supported-t-bar-row",
            name: "Chest-Supported T-Bar Row",
            aliases: ["rowing t-bar supporté", "t-bar row", "rowing poitrine appuyée", "tbar machine"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .machine,
            notes: "Poitrine plaquée au coussin pour éliminer l'élan lombaire. Laisse les omoplates s'ouvrir en bas puis tire fort les coudes vers l'arrière.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "upper-back-row",
            name: "Upper Back Row",
            aliases: ["rowing haut du dos", "rowing coudes ouverts", "wide grip cable row", "rhomboid row"],
            primaryMuscle: .back,
            secondaryMuscles: [.shoulders, .arms],
            equipment: .cable,
            notes: "Prise large, coudes écartés à 45–70°. Tire vers le milieu/haut de la poitrine en protractant en bas et rétractant fort les omoplates en haut.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "meadows-row",
            name: "Meadows Row",
            aliases: ["rowing meadows", "landmine row unilateral", "rowing barre coin"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .barbell,
            notes: "À la landmine, perpendiculaire à la barre. Saisis le bout du manchon en pronation et tire le coude vers l'extérieur avec une grande amplitude.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "traction-lestee",
            name: "Weighted Pull-Up",
            aliases: ["tractions lestées", "traction pronation", "pull up", "pullups", "tractions"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .bodyweight,
            notes: "Prise un peu plus large que les épaules. Amène le haut du buste vers la barre en abaissant les épaules, descente complète bras tendus."
        ),
        ExerciseSeed(
            id: "traction-supination",
            name: "Chin-Up",
            aliases: ["tractions supination", "traction supination", "chin ups", "chinup"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms],
            equipment: .bodyweight,
            notes: "Paumes vers toi, largeur d'épaules. Excelle pour les grands dorsaux et les biceps : garde le buste fier et contrôle toute la négative."
        ),
        ExerciseSeed(
            id: "traction-assistee-machine",
            name: "Assisted Pull-Up Machine",
            aliases: ["tractions assistées", "traction assistee machine", "machine tractions"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms],
            equipment: .machine,
            notes: "Idéal pour travailler en amplitude complète et en séries longues. Pense à initier le mouvement en abaissant les omoplates."
        ),
        ExerciseSeed(
            id: "rowing-barre",
            name: "Barbell Bent-Over Row",
            aliases: ["rowing barre", "rowing barre pronation", "bent over row", "bb row", "yates row"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders, .legs],
            equipment: .barbell,
            notes: "Buste penché à 45°, dos neutre et gainé. Tire la barre vers le nombril ou bas des pecs sans donner d'à-coup avec les lombaires."
        ),
        ExerciseSeed(
            id: "pendlay-row",
            name: "Pendlay Row",
            aliases: ["rowing pendlay", "rowing explosif barre", "pendlay"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders, .legs],
            equipment: .barbell,
            notes: "Buste presque parallèle au sol, départ mort depuis le sol à chaque répétition. Tirage explosif vers le bas du sternum, retour contrôlé."
        ),
        ExerciseSeed(
            id: "deadlift-conventionnel",
            name: "Conventional Deadlift",
            aliases: ["soulevé de terre", "souleve de terre conventionnel", "sdt", "deadlift", "dl"],
            primaryMuscle: .back,
            secondaryMuscles: [.legs, .arms],
            equipment: .barbell,
            notes: "Barre collée aux tibias, dos parfaitement neutre, gainage 360°. Pousse le sol avec les jambes puis verrouille les hanches sans hyperextension."
        ),
        ExerciseSeed(
            id: "rack-pull",
            name: "Rack Pull",
            aliases: ["soulevé partiel", "tirage rack", "block pull", "rack pulls"],
            primaryMuscle: .back,
            secondaryMuscles: [.legs, .arms],
            equipment: .barbell,
            notes: "Barre sur sécurités juste sous ou au niveau des genoux. Surcharge efficace pour les trapèzes, érecteurs du rachis et le verrouillage."
        ),
        ExerciseSeed(
            id: "rowing-haltere-unilateral",
            name: "Single-Arm Dumbbell Row",
            aliases: ["rowing haltère unilatéral", "rowing haltere un bras", "db row", "one arm row", "bucheron"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .dumbbell,
            notes: "Appui stable sur banc ou rack. Laisse l'épaule s'étirer en bas, puis tire l'haltère en arc de cercle vers la hanche."
        ),
        ExerciseSeed(
            id: "rowing-incline-halteres",
            name: "Chest-Supported Dumbbell Row",
            aliases: ["rowing buste appuyé haltères", "rowing incliné haltères", "seal row db", "incline db row"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .dumbbell,
            notes: "Ventre sur banc incliné à 30–45°. Zéro triche lombaire : concentre-toi sur le serrage des omoplates et la descente lente."
        ),
        ExerciseSeed(
            id: "tirage-vertical-large",
            name: "Wide-Grip Lat Pulldown",
            aliases: ["tirage vertical large", "tirage poitrine", "lat pulldown", "pulldown prise large"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .cable,
            notes: "Buste légèrement incliné en arrière. Tire la barre vers les clavicules en dirigeant les coudes vers le sol, sans tirer dans le dos."
        ),
        ExerciseSeed(
            id: "tirage-vertical-neutre",
            name: "Close-Grip Neutral Lat Pulldown",
            aliases: ["tirage vertical prise neutre", "tirage prise serrée", "pulldown neutre", "v bar pulldown"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms],
            equipment: .cable,
            notes: "Poignée V ou prise neutre largeur d'épaules. Amène les coudes près du corps vers le bas du buste pour un fort recrutement des dorsaux."
        ),
        ExerciseSeed(
            id: "tirage-horizontal-poulie",
            name: "Seated Cable Row",
            aliases: ["tirage horizontal poulie", "rowing poulie basse", "cable row", "seated row"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .cable,
            notes: "Colonne neutre, cage ouverte. Laisse les bras s'allonger sans arrondir le bas du dos, puis tire vers le nombril en serrant les omoplates."
        ),
        ExerciseSeed(
            id: "straight-arm-pulldown",
            name: "Straight-Arm Cable Pulldown",
            aliases: ["pullover poulie haute", "pullover bras tendus", "straight arm pulldown", "lat prayer"],
            primaryMuscle: .back,
            secondaryMuscles: [.abs],
            equipment: .cable,
            notes: "Coudes légèrement déverrouillés et fixes. Abaisse la barre ou corde vers les cuisses en isolant le grand dorsal sans fléchir les biceps."
        ),
        ExerciseSeed(
            id: "machine-high-row",
            name: "Converging High Row Machine",
            aliases: ["high row machine", "tirage haut machine convergente", "row machine haut"],
            primaryMuscle: .back,
            secondaryMuscles: [.arms, .shoulders],
            equipment: .machine,
            notes: "Poitrine bien collée au support. Tire en arc descendant vers les flancs, avec une pause d'une seconde en contraction."
        ),
        ExerciseSeed(
            id: "shrugs-barre",
            name: "Barbell Shrug",
            aliases: ["shrugs barre", "haussements épaules barre", "trapèzes barre", "traps"],
            primaryMuscle: .back,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "Monte les épaules verticalement vers les oreilles sans les enrouler. Marque une seconde en haut et descends lentement."
        )
    ]

    // MARK: - Shoulders (23)

    private static let shoulders: [ExerciseSeed] = [
        ExerciseSeed(
            id: "top-half-seated-dumbbell-shoulder-press",
            name: "Top Half Seated Dumbbell Shoulder Press",
            aliases: ["développé épaules moitié haute", "developpe militaire partiel haut", "top half ohp", "partial shoulder press"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms],
            equipment: .dumbbell,
            notes: "Dossier à 75–80°. Amplitude partielle sur la moitié supérieure (du haut du front jusqu'au quasi-verrouillage) pour maintenir une tension continue intense sur les deltoïdes latéraux et antérieurs.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-lateral-raise",
            name: "Cuffed Lateral Raise",
            aliases: ["élévation latérale manchette", "elevation laterale poulie manchette", "cable lateral raise cuff", "cuff lateral raise"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette fixée au poignet/avant-bras, poulie à hauteur de main. Supprime la fatigue de la poigne et aligne la résistance avec l'épaule dès le bas du mouvement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-egyptian-lateral-raise",
            name: "Cuffed Egyptian Lateral Raise",
            aliases: ["élévation égyptienne manchette", "egyptian raise cuff", "elevation laterale inclinee poulie"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette à la poulie basse, corps incliné en tenant le montant. Monte le bras dans le plan scapulaire pour maximiser le bras de levier et l'étirement du deltoïde latéral.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-y-raise",
            name: "Cuffed Y-Raise",
            aliases: ["y raise manchette", "élévation en y poulie", "cuff y raises", "cable y raise"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .cable,
            notes: "Manchettes croisées devant toi sur poulies basses. Lève les bras en Y avec un contrôle fluide pour isoler deltoïdes latéraux et trapèzes inférieurs sans solliciter la poigne.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-rear-delt-fly",
            name: "Cuffed Rear Delt Fly",
            aliases: ["oiseau poulie manchette", "arrière épaule poulie cuff", "rear delt cable cuff", "cuff reverse fly"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .cable,
            notes: "Manchettes sur poulies croisées à hauteur d'épaules. Ouvre les bras vers l'arrière et l'extérieur en gardant les omoplates stables pour une isolation pure de l'arrière d'épaule.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-front-raise",
            name: "Cuffed Front Raise",
            aliases: ["élévation frontale manchette", "elevation frontale poulie cuff", "cable front raise cuff"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.chest],
            equipment: .cable,
            notes: "Dos à la poulie basse avec manchette au poignet. Élève le bras devant toi dans un léger arc jusqu'à hauteur d'épaules, tension continue dès la position basse.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "egyptian-lateral-raise",
            name: "Egyptian Lateral Raise",
            aliases: ["élévation latérale égyptienne", "elevation egyptienne poulie basse", "cable lateral raise leaning"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Tiens le montant de la poulie et penche-toi à l'opposé. Lève le bras dans le plan scapulaire pour une tension maximale dès le bas du mouvement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "y-raises-poulie",
            name: "Cable Y-Raise",
            aliases: ["y-raises à la poulie", "elevation y poulie", "y raise cable"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .cable,
            notes: "Câbles croisés devant toi, poulies basses. Lève les bras en Y au-dessus des épaules pour cibler le faisceau latéral et les trapèzes inférieurs.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "reverse-pec-deck",
            name: "Reverse Pec Deck",
            aliases: ["pec deck inversé", "oiseau machine", "arrière épaule machine", "rear delt machine"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .machine,
            notes: "Poitrine collée au coussin, épaules abaissées. Ouvre les bras vers l'arrière en pensant à éloigner les mains de toi pour isoler l'arrière d'épaule.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "seated-dumbbell-overhead-press",
            name: "Seated Dumbbell Shoulder Press",
            aliases: ["développé militaire assis haltères", "developpe epaules halteres", "shoulder press", "ohp halteres", "overhead press"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms, .chest],
            equipment: .dumbbell,
            notes: "Dossier à 75–80° (légèrement incliné). Coudes légèrement devant le buste dans le plan scapulaire, descends aux oreilles et pousse de façon stable.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "lu-raises",
            name: "Lu Raises",
            aliases: ["élévation lu", "lu raise", "full rom lateral raise", "elevation complete epaules"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .dumbbell,
            notes: "Élévations latérales complètes jusqu'au-dessus de la tête en rotation externe (pouces vers le haut). Charge légère, contrôle exemplaire.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "developpe-militaire-barre",
            name: "Standing Barbell Overhead Press",
            aliases: ["développé militaire barre", "developpe militaire debout", "ohp", "military press", "overhead press barre"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms, .abs],
            equipment: .barbell,
            notes: "Fessiers et abdos contractés. Pousse la barre en ligne droite en reculant légèrement le visage, puis engage la tête en avant en haut."
        ),
        ExerciseSeed(
            id: "developpe-militaire-smith",
            name: "Smith Machine Shoulder Press",
            aliases: ["développé épaules smith", "developpe militaire smith machine", "smith ohp"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms, .chest],
            equipment: .machine,
            notes: "Dossier réglé presque vertical. Trajectoire guidée permettant de se concentrer pleinement sur l'effort des deltoïdes antérieurs."
        ),
        ExerciseSeed(
            id: "developpe-arnold",
            name: "Arnold Press",
            aliases: ["développé arnold", "developpe arnold halteres", "arnold dumbbell press"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms],
            equipment: .dumbbell,
            notes: "Pars paumes face à toi devant le menton, puis pivote progressivement vers l'extérieur en montant. Contrôle le mouvement inverse."
        ),
        ExerciseSeed(
            id: "elevations-laterales-halteres",
            name: "Dumbbell Lateral Raise",
            aliases: ["élévations latérales haltères", "elevations laterales", "lat raises", "side raise", "el halteres"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Légère flexion de coude, monte les bras à 30° vers l'avant (plan scapulaire) jusqu'à l'horizontale sans hausser les trapèzes."
        ),
        ExerciseSeed(
            id: "elevations-laterales-poulie-hauteur",
            name: "Cable Lateral Raise (Wrist Height)",
            aliases: ["élévation latérale poulie", "elevation laterale poulie poignet", "cable lateral raise"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Poulie placée à hauteur du poignet pour un profil de résistance optimal au début du mouvement. Pense à pousser le mur loin de toi."
        ),
        ExerciseSeed(
            id: "elevations-laterales-machine",
            name: "Machine Lateral Raise",
            aliases: ["élévations latérales machine", "elevation laterale machine", "machine side raise"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Coudes bien calés contre les coussins. Monte de manière fluide sans à-coup et retiens la descente pendant 2 secondes."
        ),
        ExerciseSeed(
            id: "elevations-frontales-halteres",
            name: "Dumbbell Front Raise",
            aliases: ["élévations frontales haltères", "elevation frontale halteres", "front raise"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.chest],
            equipment: .dumbbell,
            notes: "Buste immobile, monte les haltères devant toi jusqu'à hauteur d'yeux en prise neutre ou pronation sans balancer les hanches."
        ),
        ExerciseSeed(
            id: "face-pull-corde",
            name: "Cable Face Pull",
            aliases: ["face pull", "tirage visage corde", "facepull"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .cable,
            notes: "Poulie à hauteur du visage. Tire vers le front en écartant la corde et en réalisant une rotation externe des épaules."
        ),
        ExerciseSeed(
            id: "oiseau-buste-penche-halteres",
            name: "Bent-Over Dumbbell Rear Delt Fly",
            aliases: ["oiseau buste penché haltères", "oiseau halteres", "rear delt fly", "reverse fly db"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: .dumbbell,
            notes: "Buste presque parallèle au sol ou appuyé sur banc. Lève les bras sur les côtés en ciblant le faisceau postérieur."
        ),
        ExerciseSeed(
            id: "tirage-menton-poulie",
            name: "Cable Upright Row (Rope)",
            aliases: ["tirage menton poulie", "tirage menton corde", "upright row cable"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back, .arms],
            equipment: .cable,
            notes: "Tire les coudes vers le haut et légèrement sur les côtés avec une corde pour préserver la mobilité des poignets et des épaules."
        ),
        ExerciseSeed(
            id: "shoulder-press-machine",
            name: "Machine Shoulder Press",
            aliases: ["shoulder press machine", "développé épaules machine", "presse epaules"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms],
            equipment: .machine,
            notes: "Siège réglé pour aligner les poignées avec les oreilles. Parfait pour accumuler du volume lourd en toute sécurité."
        ),
        ExerciseSeed(
            id: "pike-push-up",
            name: "Pike Push-Up",
            aliases: ["pompes pike", "pompes épaules", "pike pushup"],
            primaryMuscle: .shoulders,
            secondaryMuscles: [.arms, .chest],
            equipment: .bodyweight,
            notes: "Hanches levées en V inversé. Descends le sommet de la tête devant tes mains puis repousse fort dans l'axe du buste."
        )
    ]

    // MARK: - Arms (28)

    private static let arms: [ExerciseSeed] = [
        ExerciseSeed(
            id: "recline-dumbbell-curl",
            name: "Recline Dumbbell Curl",
            aliases: ["curl incliné banc arrière", "curl allongé haltères", "incline recline curl", "biceps etire halteres"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Assis bien adossé sur un banc incliné (45–60°), épaules en arrière. Garde les coudes verticaux et fixes pour placer la longue portion du biceps en étirement maximal dès le bas.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-bayesian-cable-curl",
            name: "Cuffed Bayesian Cable Curl",
            aliases: ["curl bayesian manchette", "bayesian curl cuff", "curl poulie dos manchette"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Dos à la poulie basse, manchette attachée au poignet ou avant-bras. Élimine la fatigue du grip et garde le coude en arrière du buste pour un étirement optimal du biceps.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-triceps-extension",
            name: "Cuffed Triceps Extension",
            aliases: ["extension triceps manchette", "triceps pushdown cuff", "cuff triceps poulie"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette sur poulie haute, coude calé près du buste. Pousse vers le bas en verrouillant complètement l'extension sans tension inutile dans le poignet.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-overhead-triceps-extension",
            name: "Cuffed Overhead Triceps Extension",
            aliases: ["extension triceps nuque manchette", "overhead triceps cuff", "longue portion triceps cuff"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Dos à la poulie avec manchette, bras au-dessus de la tête. Étire profondément la longue portion du triceps derrière la nuque puis étends proprement le coude.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-cross-body-extension",
            name: "Cuffed Cross-Body Cable Extension",
            aliases: ["extension croisée triceps manchette", "cross body extension cuff", "triceps travers corps poulie"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette à la poulie haute, bras en travers du torse. Aligne parfaitement le câble avec l'avant-bras pour une extension du triceps fluide et sans limite de grip.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "jm-press-barre",
            name: "JM Press (Barbell)",
            aliases: ["jm press barre", "développé jm barre", "triceps jm barre"],
            primaryMuscle: .arms,
            secondaryMuscles: [.chest, .shoulders],
            equipment: .barbell,
            notes: "Hybride entre développé serré et barre au front. Descends la barre vers le haut du cou/menton en laissant les avant-bras se replier sur les biceps, puis pousse explosif.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "jm-press-smith-machine",
            name: "JM Press (Smith Machine)",
            aliases: ["jm press smith", "jm press machine", "développé jm smith"],
            primaryMuscle: .arms,
            secondaryMuscles: [.chest, .shoulders],
            equipment: .machine,
            notes: "Même trajectoire contrôlée qu'à la barre libre, avec la stabilité guidée de la Smith machine pour charger lourd en toute confiance.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "jm-press-halteres",
            name: "JM Press (Dumbbell)",
            aliases: ["jm press haltères", "jm press halteres", "db jm press"],
            primaryMuscle: .arms,
            secondaryMuscles: [.chest, .shoulders],
            equipment: .dumbbell,
            notes: "Prise neutre respectueuse des poignets et coudes. Descends les haltères vers l'arrière des épaules/clavicules avant d'étendre les coudes.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "bayesian-cable-curl",
            name: "Bayesian Cable Curl",
            aliases: ["curl bayesian", "curl poulie dos", "curl etire poulie"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Dos à la poulie basse, un pas en avant pour placer l'épaule en extension. Garde le coude fixe derrière le buste pour étirer maximalement le biceps.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "katana-triceps-extension",
            name: "Katana Triceps Extension",
            aliases: ["extension katana", "katana triceps poulie", "overhead cross cable triceps"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Deux câbles croisés derrière toi à hauteur de hanche/épaule. Étends les bras en diagonale au-dessus des épaules pour cibler la longue portion sans gêne articulaire.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "preacher-curl-unilateral",
            name: "Single-Arm Preacher Curl",
            aliases: ["curl pupitre unilatéral", "preacher curl unilateral", "larry scott un bras", "scott curl"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Aisselle bien calée sur le pupitre, contrôle la descente sans verrouiller brutalement le coude. Tension énorme en position étirée.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "overhead-cable-triceps-extension",
            name: "Overhead Cable Triceps Extension",
            aliases: ["extension triceps nuque poulie", "extension au dessus tete poulie", "overhead triceps rope"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Dos à la poulie (corde ou deux poignées), coudes pointant en avant/haut. Étire profondément la longue portion derrière la tête puis tends complètement.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cross-body-cable-extension",
            name: "Cross-Body Cable Triceps Extension",
            aliases: ["extension croisée poulie", "cross body triceps", "extension triceps travers"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Poulie haute sans accessoire ou avec manchette. Tire en travers du corps en alignant la trajectoire du câble avec le coude pour une isolation pure.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "curl-barre-ez",
            name: "EZ-Bar Curl",
            aliases: ["curl barre ez", "curl ez", "biceps barre ez", "ez curl"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "La prise semi-supination soulage les poignets. Coudes près des côtes, évite tout balancement du bas du dos."
        ),
        ExerciseSeed(
            id: "curl-barre-droite",
            name: "Straight Bar Bicep Curl",
            aliases: ["curl barre droite", "curl barre", "barbell curl", "bb curl"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "Supination complète pour recruter fort les deux chefs du biceps. Contrôle la négative jusqu'à l'extension quasi totale."
        ),
        ExerciseSeed(
            id: "curl-halteres-alterne",
            name: "Alternating Dumbbell Curl",
            aliases: ["curl haltères alterné", "curl halteres", "db curl", "bicep curl"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Pivote progressivement l'auriculaire vers l'extérieur en montant pour une supination maximale."
        ),
        ExerciseSeed(
            id: "curl-incline-halteres",
            name: "Incline Dumbbell Curl",
            aliases: ["curl incliné haltères", "curl incline halteres", "incline db curl"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Banc à 45–60°, épaules bien plaquées contre le dossier. Garde les coudes verticaux pour maintenir l'étirement du biceps."
        ),
        ExerciseSeed(
            id: "curl-marteau-halteres",
            name: "Dumbbell Hammer Curl",
            aliases: ["curl marteau haltères", "curl marteau", "hammer curl", "prise neutre biceps"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Prise neutre pour cibler le brachial et le brachio-radial. Garde les poignets solides et contrôle le retour."
        ),
        ExerciseSeed(
            id: "curl-pupitre-machine",
            name: "Machine Preacher Curl",
            aliases: ["curl pupitre machine", "larry scott machine", "preacher curl machine"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Tension constante et stabilité maximale. Descends sous contrôle et contracte fortement en haut sans soulever les coudes."
        ),
        ExerciseSeed(
            id: "curl-poulie-basse",
            name: "Cable Bar Curl",
            aliases: ["curl poulie basse", "curl barre poulie", "cable curl"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Un léger pas en arrière maintient la tension même en position basse. Mouvement fluide et propre."
        ),
        ExerciseSeed(
            id: "curl-araignee-halteres",
            name: "Dumbbell Spider Curl",
            aliases: ["curl araignée", "spider curl halteres", "curl banc incline ventre"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Ventre appuyé sur banc incliné, bras pendant à la verticale. Pic de contraction très fort en haut du mouvement."
        ),
        ExerciseSeed(
            id: "skullcrusher-barre-ez",
            name: "EZ-Bar Skullcrusher",
            aliases: ["barre au front", "skullcrusher ez", "skull crusher", "extension triceps allongé"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "Amène la barre légèrement derrière la tête plutôt que sur le front pour garder une tension constante sur les triceps."
        ),
        ExerciseSeed(
            id: "developpe-couche-prise-serree",
            name: "Close-Grip Barbell Bench Press",
            aliases: ["développé couché prise serrée", "dc prise serree", "close grip bench", "cgbp"],
            primaryMuscle: .arms,
            secondaryMuscles: [.chest, .shoulders],
            equipment: .barbell,
            notes: "Mains écartées à largeur d'épaules, coudes rentrés près du buste. Excellent mouvement de surcharge mécanique pour les triceps."
        ),
        ExerciseSeed(
            id: "triceps-pushdown-corde",
            name: "Rope Triceps Pushdown",
            aliases: ["extension triceps corde", "pushdown corde", "triceps poulie corde", "rope pushdown"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Coudes fixes le long du corps. Écarte les extrémités de la corde en bas pour verrouiller complètement la contraction."
        ),
        ExerciseSeed(
            id: "triceps-pushdown-barre",
            name: "Straight-Bar Triceps Pushdown",
            aliases: ["extension triceps barre poulie", "pushdown barre droite", "bar pushdown"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Léger penchement en avant, épaules basses. Permet d'utiliser plus de charge qu'à la corde tout en gardant un contrôle strict."
        ),
        ExerciseSeed(
            id: "dips-triceps",
            name: "Triceps Dips",
            aliases: ["dips triceps", "dips buste droit", "parallel bar dips triceps"],
            primaryMuscle: .arms,
            secondaryMuscles: [.chest, .shoulders],
            equipment: .bodyweight,
            notes: "Buste aussi vertical que possible et coudes serrés vers l'arrière pour transférer l'effort sur les triceps."
        ),
        ExerciseSeed(
            id: "dips-banc",
            name: "Bench Dips",
            aliases: ["dips sur banc", "dips banc", "triceps bench dips"],
            primaryMuscle: .arms,
            secondaryMuscles: [.shoulders],
            equipment: .bodyweight,
            notes: "Dos proche du banc, descends sans dépasser les 90° de flexion de coude si tes épaules sont sensibles."
        ),
        ExerciseSeed(
            id: "wrist-curl-barre",
            name: "Barbell Wrist Curl",
            aliases: ["curl poignets barre", "avant-bras barre", "wrist curl", "forearms"],
            primaryMuscle: .arms,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "Avant-bras posés sur les cuisses ou un banc, paumes vers le haut. Roule la barre jusqu'au bout des doigts puis enroule les poignets."
        )
    ]

    // MARK: - Legs (25)

    private static let legs: [ExerciseSeed] = [
        ExerciseSeed(
            id: "cuffed-cable-kickback",
            name: "Cuffed Cable Glute Kickback",
            aliases: ["kickback fessier poulie", "extension hanche cheville", "cable kickback cuff", "glute kickback"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette de cheville sur poulie basse, buste légèrement incliné et gainé. Étends la hanche vers l'arrière et légèrement vers l'extérieur en contractant fort le grand fessier sans cambrer.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "cuffed-cable-hip-abduction",
            name: "Cuffed Cable Hip Abduction",
            aliases: ["abduction hanche poulie", "moyen fessier poulie cheville", "cable hip abduction cuff"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Manchette à la cheville, appui stable sur le montant. Écarte la jambe sur le côté et légèrement vers l'arrière pour isoler le moyen fessier avec une tension constante.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "pendulum-squat",
            name: "Pendulum Squat",
            aliases: ["squat pendule", "pendulum", "machine pendulum squat"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Pieds bas/moyens sur la plateforme. Exploite l'énorme flexion de genou et le soutien dorsal pour détruire les quadriceps sans fatigue lombaire.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "hack-squat",
            name: "Hack Squat",
            aliases: ["hack squat machine", "squat guidé", "quads machine"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Dos et fessiers plaqués au dossier, pieds plutôt bas si la mobilité de cheville le permet. Descends profondément sous contrôle.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "belt-squat",
            name: "Belt Squat",
            aliases: ["squat ceinture", "belt squat machine", "squat sans charge dos"],
            primaryMuscle: .legs,
            secondaryMuscles: [.abs],
            equipment: .machine,
            notes: "Charge suspendue à la ceinture : zéro compression vertébrale. Parfait pour accumuler du volume intense sur les quadriceps et fessiers.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "sissy-squat",
            name: "Sissy Squat",
            aliases: ["squat sissy", "isolation quadriceps", "droit femoral"],
            primaryMuscle: .legs,
            secondaryMuscles: [.abs],
            equipment: .bodyweight,
            notes: "Hanches verrouillées en extension, pousse les genoux loin en avant en penchant le buste en arrière. Étirement maximal du droit fémoral.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "bulgarian-split-squat",
            name: "Bulgarian Split Squat",
            aliases: ["squat bulgare", "fente bulgare", "bss", "split squat halteres"],
            primaryMuscle: .legs,
            secondaryMuscles: [.abs],
            equipment: .dumbbell,
            notes: "Pied arrière posé sans forcer dessus. Buste droit et genou avant loin pour cibler les quads, ou buste penché pour accentuer les fessiers.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "seated-leg-curl",
            name: "Seated Leg Curl",
            aliases: ["leg curl assis", "ischios assis machine", "curl ischios assis"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Hanches fléchies pour placer les ischios en position étirée (hypertrophie supérieure). Cale bien la sangle sur les cuisses et contrôle le retour.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "nordic-hamstring-curl",
            name: "Nordic Hamstring Curl",
            aliases: ["nordic curl", "curl nordique ischios", "excentrique ischios"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .bodyweight,
            notes: "Chevilles fixées, hanches alignées. Retiens la chute vers l'avant le plus lentement possible avec les ischios avant de repousser au sol.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "hip-thrust-machine",
            name: "Hip Thrust Machine",
            aliases: ["hip thrust machine", "fessiers machine", "glute drive"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Sangle bien ajustée sur les hanches, menton rentré. Pousse à travers les talons et marque une forte contraction fessière en haut sans cambrer.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "deficit-romanian-deadlift",
            name: "Deficit Romanian Deadlift",
            aliases: ["rdl déficit", "soulevé jambes tendues deficit", "deficit rdl", "ischios barre"],
            primaryMuscle: .legs,
            secondaryMuscles: [.back],
            equipment: .barbell,
            notes: "Debout sur un petit plateau ou disques. Pousse les hanches vers l'arrière, barre collée aux jambes, jusqu'à un étirement intense des ischios.",
            isTrending: true
        ),
        ExerciseSeed(
            id: "squat-barre-high-bar",
            name: "Back Squat (High Bar)",
            aliases: ["squat barre", "squat high bar", "back squat", "sqt", "squat"],
            primaryMuscle: .legs,
            secondaryMuscles: [.abs, .back],
            equipment: .barbell,
            notes: "Barre haute sur les trapèzes, torse gainé. Descends sous la parallèle en gardant les genoux alignés avec les pointes de pieds."
        ),
        ExerciseSeed(
            id: "front-squat-barre",
            name: "Front Squat",
            aliases: ["squat avant", "front squat barre", "squat clavicules"],
            primaryMuscle: .legs,
            secondaryMuscles: [.abs, .back],
            equipment: .barbell,
            notes: "Coudes hauts, buste très vertical. Sollicite fortement les quadriceps et le haut du dos."
        ),
        ExerciseSeed(
            id: "romanian-deadlift-barre",
            name: "Romanian Deadlift (RDL)",
            aliases: ["soulevé de terre roumain", "souleve jambes tendues", "sdt roumain", "rdl barre"],
            primaryMuscle: .legs,
            secondaryMuscles: [.back],
            equipment: .barbell,
            notes: "Genoux légèrement fléchis et figés. Tout le mouvement vient de la charnière de hanche, dos plat du début à la fin."
        ),
        ExerciseSeed(
            id: "hip-thrust-barre",
            name: "Barbell Hip Thrust",
            aliases: ["hip thrust barre", "relevé bassin barre", "pont fessier barre"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .barbell,
            notes: "Omoplates appuyées sur le banc, tibias verticaux en haut. Monte le bassin jusqu'à l'extension complète en rétroversion."
        ),
        ExerciseSeed(
            id: "leg-press-45",
            name: "45° Leg Press",
            aliases: ["presse à cuisses", "presse 45", "leg press", "presse jambes"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Descends le maximum d'amplitude sans décoller le bas du dos du dossier. Ne verrouille pas brutalement les genoux en haut."
        ),
        ExerciseSeed(
            id: "leg-extension",
            name: "Leg Extension",
            aliases: ["extension jambes", "leg ext", "quadriceps machine"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Penche légèrement le dossier en arrière si possible pour étirer le droit fémoral. Marque une pause en extension complète."
        ),
        ExerciseSeed(
            id: "lying-leg-curl",
            name: "Lying Leg Curl",
            aliases: ["leg curl allongé", "ischios allongé machine", "prone leg curl"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Plaque le bassin contre le banc pour éviter de cambrer. Tire les talons vers les fessiers et freine la descente."
        ),
        ExerciseSeed(
            id: "adductor-machine",
            name: "Hip Adduction Machine",
            aliases: ["adducteurs machine", "adducteurs", "inner thigh machine"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Contrôle l'ouverture pour profiter d'un étirement progressif, puis referme fermement les jambes sans à-coup."
        ),
        ExerciseSeed(
            id: "abductor-machine",
            name: "Hip Abduction Machine",
            aliases: ["abducteurs machine", "abducteurs", "outer thigh machine", "moyen fessier machine"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Buste droit ou légèrement penché vers l'avant pour accentuer le moyen et grand fessier. Pause d'une seconde en ouverture."
        ),
        ExerciseSeed(
            id: "fentes-marchees-halteres",
            name: "Dumbbell Walking Lunge",
            aliases: ["fentes marchées haltères", "fentes marchees", "walking lunges", "fentes"],
            primaryMuscle: .legs,
            secondaryMuscles: [.abs],
            equipment: .dumbbell,
            notes: "Fais des pas stables, effleure le sol avec le genou arrière et pousse dans toute la plante du pied avant."
        ),
        ExerciseSeed(
            id: "goblet-squat",
            name: "Goblet Squat",
            aliases: ["squat gobelet", "goblet squat haltere"],
            primaryMuscle: .legs,
            secondaryMuscles: [.abs],
            equipment: .dumbbell,
            notes: "Haltère contre le sternum, coudes entre les genoux en bas. Excellent pour perfectionner la profondeur de squat."
        ),
        ExerciseSeed(
            id: "rdl-halteres",
            name: "Dumbbell Romanian Deadlift",
            aliases: ["rdl haltères", "soulevé roumain haltères", "db rdl", "ischios halteres"],
            primaryMuscle: .legs,
            secondaryMuscles: [.back],
            equipment: .dumbbell,
            notes: "Haltères glissant le long des cuisses. Garde les épaules abaissées et remonte en contractant fort les fessiers."
        ),
        ExerciseSeed(
            id: "mollets-debout-machine",
            name: "Standing Calf Raise Machine",
            aliases: ["mollets debout machine", "mollets debout", "standing calf raise", "calf raises"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Marque une pause de 2 secondes en bas en étirement complet (crucial pour les mollets), puis pousse haut sur les gros orteils."
        ),
        ExerciseSeed(
            id: "mollets-assis-machine",
            name: "Seated Calf Raise Machine",
            aliases: ["mollets assis machine", "mollets assis", "soleaire machine", "seated calf raise"],
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Genoux fléchis pour cibler le soléaire. Même règle : pause franche en bas en étirement et amplitude totale."
        )
    ]

    // MARK: - Abs (13)

    private static let abs: [ExerciseSeed] = [
        ExerciseSeed(
            id: "crunch-poulie-haute",
            name: "Cable Kneeling Crunch",
            aliases: ["crunch poulie haute", "crunch a genoux poulie", "cable crunch", "abdos poulie"],
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .cable,
            notes: "Corde près des oreilles, hanches fixes. Enroule la colonne vertébrale en rapprochant la cage thoracique du bassin (ne tire pas avec les bras)."
        ),
        ExerciseSeed(
            id: "hanging-leg-raise",
            name: "Hanging Leg Raise",
            aliases: ["relevé de jambes suspendu", "releve jambes barre", "hlr", "abdos barre fixe"],
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .bodyweight,
            notes: "L'essentiel est d'enrouler le bassin vers le haut (rétroversion), pas simplement de lever les cuisses. Évite le balancement."
        ),
        ExerciseSeed(
            id: "ab-wheel-rollout",
            name: "Ab Wheel Rollout",
            aliases: ["roue abdominale", "ab wheel", "rollout abdos"],
            primaryMuscle: .abs,
            secondaryMuscles: [.shoulders, .back],
            equipment: .bodyweight,
            notes: "Garde le bassin légèrement en rétroversion et les fessiers serrés. Déroule aussi loin que tu peux sans creuser le bas du dos."
        ),
        ExerciseSeed(
            id: "crunch-machine",
            name: "Machine Crunch",
            aliases: ["crunch machine", "abdos machine lestee", "ab crunch machine"],
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .machine,
            notes: "Permet une surcharge progressive précise sur les grands droits. Expire fort en enroulant le buste et contrôle le retour."
        ),
        ExerciseSeed(
            id: "gainage-planche",
            name: "Forearm Plank",
            aliases: ["planche ventrale", "gainage planche", "plank", "gainage"],
            primaryMuscle: .abs,
            secondaryMuscles: [.shoulders],
            equipment: .bodyweight,
            notes: "Coudes sous les épaules, fessiers et abdos contractés au maximum comme si tu voulais rapprocher coudes et orteils."
        ),
        ExerciseSeed(
            id: "gainage-lateral",
            name: "Side Plank",
            aliases: ["planche latérale", "gainage lateral", "obliques gainage"],
            primaryMuscle: .abs,
            secondaryMuscles: [.shoulders],
            equipment: .bodyweight,
            notes: "Corps aligné de la tête aux pieds, hanches hautes. Cible la stabilité des obliques et du carré des lombes."
        ),
        ExerciseSeed(
            id: "woodchopper-poulie",
            name: "Cable Woodchopper",
            aliases: ["woodchopper poulie", "bucheron poulie", "rotation obliques poulie"],
            primaryMuscle: .abs,
            secondaryMuscles: [.shoulders],
            equipment: .cable,
            notes: "Rotation initiée par le tronc, bras presque tendus. Contrôle aussi bien la phase de tirage que le retour."
        ),
        ExerciseSeed(
            id: "pallof-press-poulie",
            name: "Cable Pallof Press",
            aliases: ["pallof press", "anti-rotation poulie", "gainage poulie"],
            primaryMuscle: .abs,
            secondaryMuscles: [.shoulders],
            equipment: .cable,
            notes: "Exercice d'anti-rotation. Tends les bras droit devant le sternum et résiste à la traction latérale du câble sans bouger les épaules."
        ),
        ExerciseSeed(
            id: "dead-bug",
            name: "Dead Bug",
            aliases: ["insecte mort", "deadbug", "gainage dos sol"],
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .bodyweight,
            notes: "Bas du dos plaqué au sol en permanence. Allonge simultanément un bras et la jambe opposée lentement en expirant."
        ),
        ExerciseSeed(
            id: "dragon-flag",
            name: "Dragon Flag",
            aliases: ["drapeau dragon", "abdos bruce lee", "dragonflag"],
            primaryMuscle: .abs,
            secondaryMuscles: [.back],
            equipment: .bodyweight,
            notes: "Appui sur le haut du dos/omoplates. Garde le corps parfaitement rigide des épaules aux pieds pendant la descente lente."
        ),
        ExerciseSeed(
            id: "crunch-decline-leste",
            name: "Weighted Decline Crunch",
            aliases: ["crunch décliné lesté", "crunch banc decline", "situp decline"],
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .bodyweight,
            notes: "Disque ou haltère tenu sur la poitrine. Concentre-toi sur la flexion de la colonne plutôt que de remonter tout le buste."
        ),
        ExerciseSeed(
            id: "toes-to-bar",
            name: "Toes to Bar",
            aliases: ["orteils a la barre", "t2b", "toes-to-bar"],
            primaryMuscle: .abs,
            secondaryMuscles: [.back],
            equipment: .bodyweight,
            notes: "Suspendu à la barre, enroule activement le bassin et amène les orteils vers la barre avec une descente contrôlée."
        ),
        ExerciseSeed(
            id: "russian-twist-haltere",
            name: "Dumbbell Russian Twist",
            aliases: ["russian twist", "rotation russe haltere", "obliques assis"],
            primaryMuscle: .abs,
            secondaryMuscles: [],
            equipment: .dumbbell,
            notes: "Buste incliné en arrière, dos neutre. Tourne les épaules de chaque côté plutôt que de simplement balancer les mains."
        )
    ]
}
