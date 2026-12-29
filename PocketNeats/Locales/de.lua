local _, ns = ...
if not ns.Speaks("de") then return end

ns.T.de = {
    -- Amounts and money
    POINT = ",", COMMA = ".", MILLION = "m", THOUSAND = "k", GOLD = "g", SILVER = "s", COPPER = "k",
    -- Window
    T_DAMAGE = "Schaden", T_HEALING = "Heilung", T_TAKEN = "Erlitten", T_OTHER = "Weiteres", FARM = "Farmen", GATHER = "Sammeln", SETTINGS = "Optionen", ON = "an", OFF = "aus",
    COMBAT = "Kampf", METER = "Kampfzähler", METER_PLACE = "Platz des Zählers", OWN_PLACE = "eigener", FOR_CHAT = "statt des Chats",
    CHAT_NOTE = "Statt des Chats: sichtbar, solange der Chat eingeklappt ist", METER_SIZE = "Größe des Zählers", METER_MOVE = "Zähler verschieben",
    MOVE_NOTE = "Mit Steuerkreuz oder Finger, danach ist der Platz ein eigener", NUMBERS = "Schadenszahlen mit Symbolen", YIELDS = "treten zurück",
    NUMBERS_RIVAL = "%s ist an und zeigt die Zahlen", LANE = "Ort der Zahlen", LANE_MOB = "über dem Gegner", LANE_SIDE = "neben dem Helden", NUM_SIZE = "Größe der Zahlen",
    SAMPLE = "Beispielzahlen zeigen", TAKEN_ON = "Schaden an mir", TAKEN_NOTE = "Links vom Helden", GAME_NUMBERS = "Zahlen des Spiels", HIDDEN = "versteckt", SHOWN = "sichtbar",
    RUMBLE = "Vibration bei kritischem Treffer", FARM_PLATE = "Farmanzeige", FARM_NOTE = "Aus: gezählt wird trotzdem", FARM_PLACE = "Platz der Anzeige", BY_XP = "an der EP-Leiste",
    FARM_SIZE = "Größe der Anzeige", FARM_MOVE = "Anzeige verschieben", VENDOR_ONLY = "Alles zum Händlerpreis", VENDOR_ONLY_D = "Ohne Auktionshaus: nur was der Händler zahlt",
    AUTO_PAUSE = "Pause in der Stadt und bei Abwesenheit", REPAIRS_OFF = "Reparaturen abziehen", CONS_OFF = "Verbrauchsgüter abziehen", CONS_OFF_D = "Essen, Wasser und Tränke der Sitzung",
    MAIL = "Post und Auktionen mitzählen", MAIL_D = "Meist aus: das ist keine Beute", GROUND = "Auf den Boden zeichnen", GROUND_NONE = "Die Ordner PocketNeats_Ground fehlen, alles andere läuft",
    GROUND_D = "Aus: nur Anzeige, Minikarte und Karte, leichter für den Handheld", PRICE = "Preis über den Stellen", PRICE_D = "Was eine Ader oder ein Kraut im Schnitt bringt",
    HIGH = "Stellen über meiner Fertigkeit", HIGH_D = "Zeigt auch, was du noch nicht sammeln kannst", PINS = "Ringe auf der Minikarte", GATHER_PLATE = "Sammelanzeige",
    GATHER_PLATE_D = "Nur sichtbar, solange das Sammeln läuft", GATHER_PLACE = "Platz der Sammelanzeige", OVER_FARM = "über der Farmanzeige", GATHER_SIZE = "Größe der Sammelanzeige",
    GATHER_MOVE = "Sammelanzeige verschieben", SUPPLIES = "Verbrauchsgüter", STRIP = "Leiste der Verbrauchsgüter", STRIP_D = "Links der EP-Leiste, Tippen benutzt", STRIP_WHAT = "Was gezeigt wird",
    WHAT_ALL = "alles in den Taschen", WHAT_BOUGHT = "die gekauften", STRIP_WHAT_D = "Gekauft: was vom Reiter Vorräte in Pocket Helper kam", STRIP_PLACE = "Platz der Leiste",
    STRIP_SIZE = "Größe der Leiste", STRIP_ROW = "Symbole pro Reihe", STRIP_ROW_D = "Die übrigen bilden darüber eine zweite Reihe", STRIP_MOVE = "Leiste verschieben", WINDOW = "Fenster",
    MACRO = "Makro für die Leiste erstellen", MACRO_D = "Ein Knopf auf der Leiste öffnet dieses Fenster", RESET = "„Gesamt“ neu beginnen", RESET_SAY = "Die Zählung beginnt neu",
    EUI = "Zähler von EllesmereUI", PRESS_AGAIN = "noch einmal drücken", IS_ON = "an", EUI_SAY = "Ausgeschaltet. Noch ein Druck lädt das Interface neu (oder /reload)",
    EUI_D = "Zwei Zähler braucht es nicht, drücke, um ihn auszuschalten", MACRO_THERE = "Das Makro Neats steht schon in der Makroliste",
    MACRO_DONE = "Das Makro Neats ist fertig: ziehe es aus der Makroliste auf eine Leiste", MACRO_FULL = "Fehlgeschlagen: die Liste der allgemeinen Makros ist voll", PER_SECOND = "%s pro Sekunde",
    HOW_VENDOR = "Händler", HOW_AUCTION = "Auktion", HOW_DISENCHANT = "Entzaubern", HOW_SLOW = "verkauft sich schlecht, zum Händlerpreis", HOW_FORCED = "Händler, deine Wahl", HOW_MADE = "hergestellt",
    HOW_USED = "fürs Handwerk verbraucht", HOW_QUEST = "für eine Quest", HOW_NOPRICE = "kein Auktionspreis, zum Händlerpreis", HOW_UNKNOWN = "kein Preis", COINS = "Münzen", COINS_D = "mit der Beute aufgehoben",
    PIECES_AT = "%s Stück zu %s", PIECES = "%s Stück", COSTS = "Ausgaben", REPAIR = "Reparatur %s", CONSUMABLES = ", Verbrauchsgüter %s", LOOT_EMPTY = "Noch nichts. Hebe Beute auf, dann zählt es von selbst",
    PER_HOUR = "%s pro Stunde", BY_AUCTION = "davon laut Auktion", TOTAL = "gesamt %s", RUNS = ", Läufe: ", PLACES_EMPTY = "Hier sammeln sich die Orte, an denen du gefarmt hast", PLACES = "Orte: ",
    HIDDEN_NOW = "Das Spiel zeigt die Zahlen nach dem Kampf", OTHER_EMPTY = "Hier wurde nichts unterbrochen oder gebannt, niemand starb", NO_METER = "Der Zähler des Spiels ist gerade nicht verfügbar",
    FIGHT_EMPTY = "In diesem Kampf ist nichts", NO_SPELLS = "Das Spiel gab keine Aufteilung nach Fähigkeiten", PLACE_OF = "%d. von %d", OLDER = "< früherer Kampf", NEWER = "späterer Kampf >",
    MOVE_METER = "Verschiebe den Zähler mit Steuerkreuz oder Finger", SAVE = "Speichern", CANCEL = "Abbrechen", ALL_TIME = "Gesamt", NO_FIGHTS = "Noch keine Kämpfe", THIS_SESSION = "< diese Sitzung",
    MY_PLACES = "meine Orte >", WHERE_FARMED = "Wo du gefarmt hast", SESSION = "Sitzung, %s", PICK_TITLE = "Was auf der Runde sammeln", CHANGE = "Ändern", DETAILS = "Details",
    BY_FIGHTS = "Je Kampf", ON_SCREEN = "Auf Schirm", TO_SCREEN = "Zum Schirm", AT_AUCTION = "Auktion", AT_VENDOR = "Händler", BY_SUM = "Nach Summe", BY_HOUR = "Nach Stunde",
    GO_ON = "Weiter", PAUSE = "Pause", SURE = "Sicher?", NEW_SESSION = "Neue Sitzung", SKILL_FIRST = "Fertigkeit", GOLD_FIRST = "Gold zuerst", ON_MAP = "Auf Karte", BACK = "Zurück",
    CLOSE = "Schließen", MOVE_FARM = "Verschiebe die Farmanzeige mit Steuerkreuz oder Finger", MOVE_GATHER = "Verschiebe die Sammelanzeige mit Steuerkreuz oder Finger",
    MOVE_STRIP = "Verschiebe die Leiste der Verbrauchsgüter mit Steuerkreuz oder Finger", DAMAGE_METER = "Schadenszähler", KEY_TOGGLE = "Kampfzähler öffnen", KEY_FARM = "Farmen öffnen",
    KEY_GATHER = "Sammeln: Runde folgen oder beenden", KEY_NEXT = "Nächstes Verbrauchsgut", SLASH_SET = "optionen", SLASH_FARM = "farmen", SLASH_GATHER = "sammeln", SLASH_TEST = "beispiel",
    -- FarmPlate
    P_MANUAL = "Pause", P_AFK = "abwesend", P_RESTING = "Rast", NO_LOOT = "noch keine Beute", PER_H = "%s/h",
    -- Supplies
    H = "%dh", M = "%dm", S = "%ds",
    -- GatherPlate
    SAMPLE_NODE = "Maguskönigskraut", PLACE_N = "Stelle %d von %d", METRES = "%d m",
    -- Data
    T_INTERRUPTS = "Unterbrechungen", T_DISPELS = "Bannungen", T_DEATHS = "Tode", FIGHT = "Kampf", WEAPON_HIT = "Waffentreffer", ABILITY = "Fähigkeit ", HIT = "Treffer", ME = "Ich",
    -- Meter
    RATE_RAW = "%.0f/s", RATE = "%s/s", YOU = "Du", GROUP = "Gruppe", DAMAGE = "%s Schaden", TARGET_NAME = "Name des Ziels", WITH_BEFORE = "Mit dem Kampf davor",
    DAMAGE_MORE = "%s+ Schaden", COUNTING = "zähle...", NO_COUNT = "Kein Zähler", PLACE_BY_DAMAGE = "%d. von %d nach Schaden", EMPTY = "Noch leer",
    -- Numbers
    MISS = "verfehlt",
    -- Gather/Host
    NEAR_N = "%d Stellen", RIVAL = "Die Routen führt schon ", AFTER_FIGHT = "Nach dem Kampf: dann noch einmal drücken", LOOP_OFF = "Auf dieser Runde ist alles ausgeschaltet",
    GATHER_OFF = "Sammeln ist aus.", LEADING = "Ich führe dich im Kreis: %s.", SHOWING = "Ich zeige die Stellen ringsum.", KIND_ORE = "Erz", KIND_BOTH = "Kräuter und Erz", KIND_HERB = "Kräuter",
    IN_HOUR = "pro Stunde", IN_TEN = "in 10 Min.", TO_SKILL = "Fertigkeit", LAP = "Runde %s Min.", LAP_ROW = "%s Min.", STOP_NEAR = "Beenden: Stellen um mich", SHOW_NEAR = "Stellen um mich zeigen",
    RUNNING = "Läuft gerade", NEAR_ONLY = "Ohne Route, nur was nahe ist", FINISH = "Beenden", SHOW = "Zeigen", ROUTE = "Route: ", HERE = "Hier: ", PASSED = "Geschafft %d von %d",
    SKIP_THIS = "Diese Stelle auslassen", SKIP = "Auslassen", NEXT_IS = "Als Nächstes: ", TURN = "Andersherum gehen", TURN_D = "Dieselbe Runde rückwärts", TURN_DO = "Umkehren",
    LEAD = "Im Kreis führen", LEAD_ME = "Führen", PICK = "Wählen", PICKED_N = "Gewählt %d von %d", WITHOUT = ", ohne: ", ELSEWHERE = "Wo es sich noch lohnt",
    GATHERING = "sammeln", PASS_BY = "auslassen", DONT = "Auslassen", DO = "Sammeln", LOOP_DONE = "Runde geschafft", NOT_GROWN = "Neues ist noch nicht gewachsen", LOW_SKILL = "Fertigkeit zu niedrig",
    NOTHING_NEAR = "Nichts in der Nähe", SEARCHING = "suche Stellen ringsum", NEARBY = "Stellen nahebei: %d", NO_DATA = "keine Daten",
    ENGINE = {
        ABSORB = "Absorbiert", ABSORBED = "absorbiert", ABSORBED_N = "%s absorbiert", AUTO = "Automatischer Angriff", BLOCK = "Geblockt", BLOCKED = "geblockt", BLOCKED_N = "%s geblockt",
        CRUSHING = "schmetternd", DEFLECT = "Abgewehrt", DODGE = "Ausgewichen", EVADE = "Entkommen", GLANCING = "gestreift", IMMUNE = "Immun", MISFIRE = "Fehlschuss", MISS = "Verfehlt",
        PARRY = "Pariert", PET = "Begleiter", REFLECT = "Reflektiert", RESIST = "Widerstanden", RESISTED = "widerstanden", RESISTED_N = "%s widerstanden", UNNAMED = "Unbenannt",
        UNNAMED_HEAL = "Unbenannte Heilung", UNNAMED_X = "Unbenannt: %s", B_LOG = "Kampflog auf „Meine Aktionen“ stellen", B_START = "Pocket Neats starten",
        H_HIDE = "Rechtsklick versteckt es bis zur nächsten Anmeldung.", H_STOP = "Rechtsklick beendet die Nachfrage, solange dieser Filter gewählt ist.",
        X_ALONE = "Allein erscheinen deine Treffer auch ohne sie. In der Gruppe braucht Pocket Neats diese Zeilen, um deine Treffer von fremden zu unterscheiden.",
        X_CHANGE = "der Klick konnte das Kampflog nicht ändern. Öffne den Reiter Kampflog und wähle dort selbst „Meine Aktionen“ (ein Chat-Addon kann den Reiter verbergen).",
        X_CLICK = "klicke oben am Bildschirm auf %s. Das benennt deine Blutungen und lässt in der Gruppe fremde Treffer weg.",
        X_CLICK_KEY = "klicke oben am Bildschirm auf %s (oder drücke %s). Das benennt deine Blutungen und lässt in der Gruppe fremde Treffer weg.",
        X_FILTER = "Dein Kampflog steht nicht auf „Meine Aktionen“, daher schickt das Spiel Pocket Neats keine Zeile zu deinen Angriffen, und es muss den Zauber am Zeitpunkt erraten.",
        X_LINES = "Pocket Neats konnte die Kampfzeilen des Spiels nicht selbst einschalten. Dieser Klick öffnet einmal den Reiter Kampflog und wechselt zurück, das startet sie.",
        X_ON = "dein Kampflog steht auf „%s“, daher schickt das Spiel keine Zeile zu deinen Angriffen, und Zauber können falsch benannt sein. Klicke oben am Bildschirm auf %s oder wähle „Meine Aktionen“ im Reiter Kampflog.",
        X_OPENS = "Dieser Klick öffnet den Reiter Kampflog, wählt „Meine Aktionen“ und wechselt zurück. Das Spiel merkt es sich.",
        X_TAB = "der Klick konnte den Reiter Kampflog nicht öffnen. Ein Chat-Addon (wie Chattynator) kann ihn verbergen, umgehen lässt sich das nicht. Allein erscheinen deine Treffer trotzdem; in der Gruppe können fremde Treffer als deine erscheinen. Rechtsklick auf den Knopf versteckt ihn.",
    },
}
