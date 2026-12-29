local _, ns = ...
if not ns.Speaks("fr") then return end

ns.T.fr = {
    -- Amounts and money
    POINT = ",", COMMA = " ", MILLION = "m", THOUSAND = "k", GOLD = "o", SILVER = "a", COPPER = "c",
    -- Window
    T_DAMAGE = "Dégâts", T_HEALING = "Soins", T_TAKEN = "Subis", T_OTHER = "Divers", FARM = "Farm", GATHER = "Récolte", SETTINGS = "Réglages", ON = "oui", OFF = "non",
    COMBAT = "Combat", METER = "Compteur de combat", METER_PLACE = "Place du compteur", OWN_PLACE = "à part", FOR_CHAT = "à la place du chat",
    CHAT_NOTE = "À la place du chat : visible quand le chat est replié", METER_SIZE = "Taille du compteur", METER_MOVE = "Déplacer le compteur",
    MOVE_NOTE = "Avec la croix ou le doigt, la place est ensuite à part", NUMBERS = "Dégâts chiffrés avec icônes", YIELDS = "s'effacent",
    NUMBERS_RIVAL = "%s est actif et montre les chiffres", LANE = "Où sont les chiffres", LANE_MOB = "au-dessus de l'ennemi", LANE_SIDE = "à côté du héros", NUM_SIZE = "Taille des chiffres",
    SAMPLE = "Montrer un exemple", TAKEN_ON = "Dégâts subis", TAKEN_NOTE = "À gauche du héros", GAME_NUMBERS = "Chiffres du jeu", HIDDEN = "cachés", SHOWN = "visibles",
    RUMBLE = "Vibration sur un critique", FARM_PLATE = "Panneau de farm", FARM_NOTE = "Coupé : le compte continue", FARM_PLACE = "Place du panneau", BY_XP = "près de la barre d'XP",
    FARM_SIZE = "Taille du panneau", FARM_MOVE = "Déplacer le panneau", VENDOR_ONLY = "Tout au prix du marchand", VENDOR_ONLY_D = "Sans enchères : seulement ce que paie un marchand",
    AUTO_PAUSE = "Pause en ville et en absence", REPAIRS_OFF = "Déduire les réparations", CONS_OFF = "Déduire les consommables", CONS_OFF_D = "Nourriture, eau et potions utilisées pendant la session",
    MAIL = "Compter courrier et enchères", MAIL_D = "D'habitude coupé : ce n'est pas du butin", GROUND = "Dessiner au sol", GROUND_NONE = "Il manque les dossiers PocketNeats_Ground, le reste marche",
    GROUND_D = "Coupé : seulement panneau, minicarte et carte, plus léger pour la console", PRICE = "Prix au-dessus des lieux", PRICE_D = "Ce que rapporte en moyenne un filon ou une plante",
    HIGH = "Lieux au-dessus de ma compétence", HIGH_D = "Montre aussi ce que tu ne peux pas encore récolter", PINS = "Anneaux sur la minicarte", GATHER_PLATE = "Panneau de récolte",
    GATHER_PLATE_D = "Visible seulement pendant la récolte", GATHER_PLACE = "Place du panneau de récolte", OVER_FARM = "au-dessus du farm", GATHER_SIZE = "Taille du panneau de récolte",
    GATHER_MOVE = "Déplacer le panneau de récolte", SUPPLIES = "Consommables", STRIP = "Bande de consommables", STRIP_D = "À gauche de la barre d'XP, un toucher l'utilise", STRIP_WHAT = "Que montrer",
    WHAT_ALL = "tout dans les sacs", WHAT_BOUGHT = "les achetés", STRIP_WHAT_D = "Achetés : ce qui vient de l'onglet Provisions de Pocket Helper", STRIP_PLACE = "Place de la bande",
    STRIP_SIZE = "Taille de la bande", STRIP_ROW = "Icônes par rangée", STRIP_ROW_D = "Les autres font une seconde rangée au-dessus", STRIP_MOVE = "Déplacer la bande", WINDOW = "Fenêtre",
    MACRO = "Créer une macro pour la barre", MACRO_D = "Un bouton de la barre ouvre cette fenêtre", RESET = "Recommencer « Total »", RESET_SAY = "Le compte recommence",
    EUI = "Compteur d'EllesmereUI", PRESS_AGAIN = "appuie encore", IS_ON = "actif", EUI_SAY = "Désactivé. Un autre appui recharge l'interface (ou /reload)",
    EUI_D = "Deux compteurs, c'est un de trop, appuie pour le désactiver", MACRO_THERE = "La macro Neats est déjà dans la liste des macros",
    MACRO_DONE = "La macro Neats est prête : pose-la sur une barre depuis la liste des macros", MACRO_FULL = "Échec : la liste des macros générales est pleine", PER_SECOND = "%s par seconde",
    HOW_VENDOR = "marchand", HOW_AUCTION = "enchères", HOW_DISENCHANT = "désenchantement", HOW_SLOW = "se vend mal, prix du marchand", HOW_FORCED = "marchand, ton choix", HOW_MADE = "fabriqué",
    HOW_USED = "utilisé pour fabriquer", HOW_QUEST = "pour une quête", HOW_NOPRICE = "pas de prix aux enchères, prix du marchand", HOW_UNKNOWN = "pas de prix", COINS = "Pièces", COINS_D = "ramassées avec le butin",
    PIECES_AT = "%s à %s", PIECES = "x%s", COSTS = "Dépenses", REPAIR = "réparations %s", CONSUMABLES = ", consommables %s", LOOT_EMPTY = "Encore rien. Ramasse du butin et le compte part seul",
    PER_HOUR = "%s par heure", BY_AUCTION = "dont selon les enchères", TOTAL = "total %s", RUNS = ", passages : ", PLACES_EMPTY = "Les lieux où tu as farmé seront ici", PLACES = "Lieux : ",
    HIDDEN_NOW = "Le jeu montrera les chiffres après le combat", OTHER_EMPTY = "Ici, personne n'a interrompu, dissipé ni péri", NO_METER = "Le compteur du jeu est indisponible",
    FIGHT_EMPTY = "Rien dans ce combat", NO_SPELLS = "Le jeu n'a pas donné le détail par technique", PLACE_OF = "%de sur %d", OLDER = "< combat d'avant", NEWER = "combat d'après >",
    MOVE_METER = "Déplace le compteur avec la croix ou le doigt", SAVE = "Enregistrer", CANCEL = "Annuler", ALL_TIME = "Total", NO_FIGHTS = "Pas encore de combat", THIS_SESSION = "< cette session",
    MY_PLACES = "mes lieux >", WHERE_FARMED = "Où tu as farmé", SESSION = "Session, %s", PICK_TITLE = "Que récolter sur la boucle", CHANGE = "Modifier", DETAILS = "Détails",
    BY_FIGHTS = "Par combat", ON_SCREEN = "À l'écran", TO_SCREEN = "Vers l'écran", AT_AUCTION = "Enchères", AT_VENDOR = "Marchand", BY_SUM = "Par total", BY_HOUR = "Par heure",
    GO_ON = "Continuer", PAUSE = "Pause", SURE = "Sûr ?", NEW_SESSION = "Nouvelle", SKILL_FIRST = "Compétence", GOLD_FIRST = "L'or d'abord", ON_MAP = "Sur la carte", BACK = "Retour",
    CLOSE = "Fermer", MOVE_FARM = "Déplace le panneau de farm avec la croix ou le doigt", MOVE_GATHER = "Déplace le panneau de récolte avec la croix ou le doigt",
    MOVE_STRIP = "Déplace la bande de consommables avec la croix ou le doigt", DAMAGE_METER = "Compteur de dégâts", KEY_TOGGLE = "Ouvrir le compteur de combat", KEY_FARM = "Ouvrir le farm",
    KEY_GATHER = "Récolte : suivre une boucle ou arrêter", KEY_NEXT = "Consommable suivant", SLASH_SET = "reglages", SLASH_FARM = "ferme", SLASH_GATHER = "recolte", SLASH_TEST = "exemple",
    -- FarmPlate
    P_MANUAL = "pause", P_AFK = "absent", P_RESTING = "repos", NO_LOOT = "pas de butin", PER_H = "%s/h",
    -- Supplies
    H = "%dh", M = "%dm", S = "%ds",
    -- GatherPlate
    SAMPLE_NODE = "Mage royal", PLACE_N = "lieu %d sur %d", METRES = "%d m",
    -- Data
    T_INTERRUPTS = "Interruptions", T_DISPELS = "Dissipations", T_DEATHS = "Morts", FIGHT = "Combat", WEAPON_HIT = "Coup d'arme", ABILITY = "Technique ", HIT = "Coup", ME = "Moi",
    -- Meter
    RATE_RAW = "%.0f/s", RATE = "%s/s", YOU = "Toi", GROUP = "Groupe", DAMAGE = "%s dégâts", TARGET_NAME = "Nom de la cible", WITH_BEFORE = "Avec le combat d'avant",
    DAMAGE_MORE = "%s+ dégâts", COUNTING = "je compte...", NO_COUNT = "Pas de compteur", PLACE_BY_DAMAGE = "%de sur %d en dégâts", EMPTY = "Encore vide",
    -- Numbers
    MISS = "raté",
    -- Gather/Host
    NEAR_N = "lieux : %d", RIVAL = "Les trajets sont déjà menés par ", AFTER_FIGHT = "Après le combat : appuie alors encore", LOOP_OFF = "Tout est coupé sur cette boucle",
    GATHER_OFF = "Récolte coupée.", LEADING = "Je te guide sur la boucle : %s.", SHOWING = "Je montre les lieux autour.", KIND_ORE = "Minerai", KIND_BOTH = "Plantes et minerai", KIND_HERB = "Plantes",
    IN_HOUR = "par heure", IN_TEN = "en 10 min", TO_SKILL = "de compétence", LAP = "boucle %s min", LAP_ROW = "%s min", STOP_NEAR = "Arrêter : lieux autour de moi", SHOW_NEAR = "Montrer les lieux autour de moi",
    RUNNING = "En cours", NEAR_ONLY = "Sans trajet, seulement ce qui est proche", FINISH = "Arrêter", SHOW = "Montrer", ROUTE = "Trajet : ", HERE = "Ici : ", PASSED = "Passés %d sur %d",
    SKIP_THIS = "Passer ce lieu", SKIP = "Passer", NEXT_IS = "Ensuite sur la boucle : ", TURN = "Aller dans l'autre sens", TURN_D = "La même boucle à l'envers", TURN_DO = "Demi-tour",
    LEAD = "Guider sur la boucle", LEAD_ME = "Me guider", PICK = "Choisir", PICKED_N = "Choisis %d sur %d", WITHOUT = ", sans : ", ELSEWHERE = "Où récolter encore",
    GATHERING = "récolter", PASS_BY = "laisser", DONT = "Laisser", DO = "Récolter", LOOP_DONE = "Boucle finie", NOT_GROWN = "rien de neuf n'a poussé", LOW_SKILL = "compétence trop basse",
    NOTHING_NEAR = "Rien à côté", SEARCHING = "je cherche des lieux autour", NEARBY = "lieux proches : %d", NO_DATA = "pas de données",
    ENGINE = {
        ABSORB = "Absorbé", ABSORBED = "absorbé", ABSORBED_N = "%s absorbés", AUTO = "Attaque automatique", BLOCK = "Bloqué", BLOCKED = "bloqué", BLOCKED_N = "%s bloqués",
        CRUSHING = "écrasant", DEFLECT = "Dévié", DODGE = "Esquivé", EVADE = "Évité", GLANCING = "éraflé", IMMUNE = "Insensible", MISFIRE = "Tir raté", MISS = "Raté",
        PARRY = "Paré", PET = "Familier", REFLECT = "Renvoyé", RESIST = "Résisté", RESISTED = "résisté", RESISTED_N = "%s résistés", UNNAMED = "Sans nom",
        UNNAMED_HEAL = "Soin sans nom", UNNAMED_X = "Sans nom : %s", B_LOG = "Journal de combat sur « Mes actions »", B_START = "Démarrer Pocket Neats",
        H_HIDE = "Clic droit : le cacher jusqu'à la prochaine connexion.", H_STOP = "Clic droit : ne plus demander tant que ce filtre est choisi.",
        X_ALONE = "Seul, tes coups s'affichent sans elles. En groupe, Pocket Neats a besoin de ces lignes pour distinguer tes coups de ceux des autres.",
        X_CHANGE = "le clic n'a pas pu changer le journal de combat. Ouvre son onglet et choisis toi-même « Mes actions » (un addon de chat peut cacher l'onglet).",
        X_CLICK = "clique sur %s en haut de l'écran. Cela nomme tes saignements et, en groupe, écarte les coups des autres.",
        X_CLICK_KEY = "clique sur %s en haut de l'écran (ou appuie sur %s). Cela nomme tes saignements et, en groupe, écarte les coups des autres.",
        X_FILTER = "Ton journal de combat n'est pas sur « Mes actions » : le jeu n'envoie donc à Pocket Neats aucune ligne pour tes attaques, et il doit deviner le sort d'après le moment.",
        X_LINES = "Pocket Neats n'a pas pu activer seul les lignes de combat du jeu. Ce clic ouvre une fois l'onglet du journal de combat et revient, ce qui les lance.",
        X_ON = "ton journal de combat est sur « %s » : le jeu n'envoie aucune ligne pour tes attaques et les sorts peuvent être mal nommés. Clique sur %s en haut de l'écran ou choisis « Mes actions » dans l'onglet du journal.",
        X_OPENS = "Ce clic ouvre l'onglet du journal de combat, choisit « Mes actions » et revient. Le jeu s'en souvient.",
        X_TAB = "le clic n'a pas pu ouvrir l'onglet du journal de combat. Un addon de chat (comme Chattynator) peut le cacher, et on ne peut pas vraiment le contourner. Seul, tes coups s'affichent quand même ; en groupe, ceux des autres peuvent passer pour les tiens. Clic droit sur le bouton pour le cacher.",
    },
}
