local _, ns = ...
if not ns.Speaks("pl") then return end

ns.T.pl = {
    -- Amounts and money
    POINT = ",", COMMA = " ", MILLION = "m", THOUSAND = "k", GOLD = "z", SILVER = "s", COPPER = "m",
    -- Window
    T_DAMAGE = "Obrażenia", T_HEALING = "Leczenie", T_TAKEN = "Otrzymane", T_OTHER = "Inne", FARM = "Farmienie", GATHER = "Zbieranie", SETTINGS = "Opcje", ON = "wł.", OFF = "wył.",
    COMBAT = "Walka", METER = "Licznik walki", METER_PLACE = "Miejsce licznika", OWN_PLACE = "własne", FOR_CHAT = "zamiast czatu",
    CHAT_NOTE = "Zamiast czatu: widoczny, gdy czat jest zwinięty", METER_SIZE = "Rozmiar licznika", METER_MOVE = "Przesuń licznik",
    MOVE_NOTE = "Krzyżakiem lub palcem, potem miejsce jest własne", NUMBERS = "Liczby obrażeń z ikonami", YIELDS = "ustępują",
    NUMBERS_RIVAL = "Włączony jest %s, to on pokazuje liczby", LANE = "Gdzie są liczby", LANE_MOB = "nad wrogiem", LANE_SIDE = "obok bohatera", NUM_SIZE = "Rozmiar liczb",
    SAMPLE = "Pokaż przykładowe liczby", TAKEN_ON = "Obrażenia zadane mnie", TAKEN_NOTE = "Na lewo od bohatera", GAME_NUMBERS = "Liczby z gry", HIDDEN = "ukryte", SHOWN = "widoczne",
    RUMBLE = "Wibracja przy krytyku", FARM_PLATE = "Tabliczka farmienia", FARM_NOTE = "Wyłączona: i tak liczy", FARM_PLACE = "Miejsce tabliczki", BY_XP = "przy pasku PD",
    FARM_SIZE = "Rozmiar tabliczki", FARM_MOVE = "Przesuń tabliczkę", VENDOR_ONLY = "Wszystko po cenie handlarza", VENDOR_ONLY_D = "Bez aukcji: tylko tyle, ile da handlarz",
    AUTO_PAUSE = "Pauza w mieście i gdy odejdę", REPAIRS_OFF = "Odejmuj naprawy", CONS_OFF = "Odejmuj zużycie", CONS_OFF_D = "Jedzenie, woda i mikstury zużyte w sesji",
    MAIL = "Licz pocztę i aukcje", MAIL_D = "Zwykle wyłączone: to nie łup", GROUND = "Rysuj na ziemi", GROUND_NONE = "Brakuje folderów PocketNeats_Ground, reszta działa",
    GROUND_D = "Wyłączone: tylko tabliczka, minimapa i mapa, lżej dla konsoli", PRICE = "Cena nad miejscami", PRICE_D = "Ile średnio daje żyła lub zioło",
    HIGH = "Miejsca ponad moją umiejętność", HIGH_D = "Pokazuj też to, czego jeszcze nie zbierzesz", PINS = "Kółka na minimapie", GATHER_PLATE = "Tabliczka zbierania",
    GATHER_PLATE_D = "Widoczna tylko podczas zbierania", GATHER_PLACE = "Miejsce tabliczki zbierania", OVER_FARM = "nad farmieniem", GATHER_SIZE = "Rozmiar tabliczki zbierania",
    GATHER_MOVE = "Przesuń tabliczkę zbierania", SUPPLIES = "Zużywalne", STRIP = "Pasek zużywalnych", STRIP_D = "Na lewo od paska PD, dotknięcie używa", STRIP_WHAT = "Co pokazywać",
    WHAT_ALL = "wszystko z toreb", WHAT_BOUGHT = "kupione", STRIP_WHAT_D = "Kupione: to, co pochodzi z karty Zapasy w Pocket Helper", STRIP_PLACE = "Miejsce paska",
    STRIP_SIZE = "Rozmiar paska", STRIP_ROW = "Ikon w rzędzie", STRIP_ROW_D = "Reszta tworzy drugi rząd wyżej", STRIP_MOVE = "Przesuń pasek", WINDOW = "Okno",
    MACRO = "Zrób makro na pasek", MACRO_D = "Przycisk na pasku otwiera to okno", RESET = "Zacznij „Cały czas” od nowa", RESET_SAY = "Liczenie zaczęte od nowa",
    EUI = "Licznik EllesmereUI", PRESS_AGAIN = "naciśnij ponownie", IS_ON = "włączony", EUI_SAY = "Wyłączony. Kolejne naciśnięcie przeładuje interfejs (lub /reload)",
    EUI_D = "Dwa liczniki to o jeden za dużo, naciśnij, by go wyłączyć", MACRO_THERE = "Makro Neats jest już na liście makr",
    MACRO_DONE = "Makro Neats gotowe: przeciągnij je na pasek z listy makr", MACRO_FULL = "Nie udało się: lista ogólnych makr jest pełna", PER_SECOND = "%s na sekundę",
    HOW_VENDOR = "handlarz", HOW_AUCTION = "aukcja", HOW_DISENCHANT = "odczarowanie", HOW_SLOW = "słabo schodzi, cena handlarza", HOW_FORCED = "handlarz, twój wybór", HOW_MADE = "zrobione",
    HOW_USED = "zużyte na rzemiosło", HOW_QUEST = "do zadania", HOW_NOPRICE = "brak ceny z aukcji, cena handlarza", HOW_UNKNOWN = "brak ceny", COINS = "Monety", COINS_D = "podniesione z łupem",
    PIECES_AT = "%s szt. po %s", PIECES = "%s szt.", COSTS = "Wydatki", REPAIR = "naprawa %s", CONSUMABLES = ", zużycie %s", LOOT_EMPTY = "Na razie pusto. Podnieś łup, a liczenie ruszy samo",
    PER_HOUR = "%s na godzinę", BY_AUCTION = "z tego według aukcji", TOTAL = "razem %s", RUNS = ", przejścia: ", PLACES_EMPTY = "Tu zbiorą się miejsca, gdzie farmisz", PLACES = "Miejsca: ",
    HIDDEN_NOW = "Gra pokaże liczby po walce", OTHER_EMPTY = "Tu nikt nie przerywał, nie rozpraszał i nie zginął", NO_METER = "Licznik gry jest teraz niedostępny",
    FIGHT_EMPTY = "W tej walce pusto", NO_SPELLS = "Gra nie podała podziału na umiejętności", PLACE_OF = "%d. z %d", OLDER = "< starsza walka", NEWER = "nowsza walka >",
    MOVE_METER = "Przesuwaj licznik krzyżakiem lub palcem", SAVE = "Zapisz", CANCEL = "Anuluj", ALL_TIME = "Cały czas", NO_FIGHTS = "Nie było jeszcze walk", THIS_SESSION = "< ta sesja",
    MY_PLACES = "moje miejsca >", WHERE_FARMED = "Gdzie farmisz", SESSION = "Sesja, %s", PICK_TITLE = "Co zbierać na pętli", CHANGE = "Zmień", DETAILS = "Szczegóły",
    BY_FIGHTS = "Walkami", ON_SCREEN = "Na ekranie", TO_SCREEN = "Na ekran", AT_AUCTION = "Z aukcji", AT_VENDOR = "Handlarz", BY_SUM = "Po sumie", BY_HOUR = "Po godzinie",
    GO_ON = "Wznów", PAUSE = "Pauza", SURE = "Na pewno?", NEW_SESSION = "Nowa sesja", SKILL_FIRST = "Umiejętność", GOLD_FIRST = "Złoto", ON_MAP = "Na mapie", BACK = "Wstecz",
    CLOSE = "Zamknij", MOVE_FARM = "Przesuwaj tabliczkę farmienia krzyżakiem lub palcem", MOVE_GATHER = "Przesuwaj tabliczkę zbierania krzyżakiem lub palcem",
    MOVE_STRIP = "Przesuwaj pasek zużywalnych krzyżakiem lub palcem", DAMAGE_METER = "Licznik obrażeń", KEY_TOGGLE = "Otwórz licznik walki", KEY_FARM = "Otwórz farmienie",
    KEY_GATHER = "Zbieranie: prowadź po pętli lub zakończ", KEY_NEXT = "Następna rzecz zużywalna", SLASH_SET = "opcje", SLASH_FARM = "farmienie", SLASH_GATHER = "zbieranie", SLASH_TEST = "test",
    -- FarmPlate
    P_MANUAL = "pauza", P_AFK = "z dala", P_RESTING = "odpoczynek", NO_LOOT = "jeszcze bez łupu", PER_H = "%s/h",
    -- Supplies
    H = "%dh", M = "%dm", S = "%ds",
    -- GatherPlate
    SAMPLE_NODE = "Mageroyal", PLACE_N = "miejsce %d z %d", METRES = "%d m",
    -- Data
    T_INTERRUPTS = "Przerwania", T_DISPELS = "Rozproszenia", T_DEATHS = "Śmierci", FIGHT = "Walka", WEAPON_HIT = "Cios bronią", ABILITY = "Umiejętność ", HIT = "Cios", ME = "Ja",
    -- Meter
    RATE_RAW = "%.0f/s", RATE = "%s/s", YOU = "Ty", GROUP = "Drużyna", DAMAGE = "%s obrażeń", TARGET_NAME = "Nazwa celu", WITH_BEFORE = "Z poprzednią walką",
    DAMAGE_MORE = "%s+ obrażeń", COUNTING = "liczę...", NO_COUNT = "Brak licznika", PLACE_BY_DAMAGE = "%d. z %d w obrażeniach", EMPTY = "Na razie pusto",
    -- Numbers
    MISS = "pudło",
    -- Gather/Host
    NEAR_N = "miejsca: %d", RIVAL = "Trasy prowadzi już ", AFTER_FIGHT = "Po walce: naciśnij wtedy ponownie", LOOP_OFF = "Na tej pętli wszystko jest wyłączone",
    GATHER_OFF = "Zbieranie wyłączone.", LEADING = "Prowadzę po pętli: %s.", SHOWING = "Pokazuję miejsca wokół.", KIND_ORE = "Ruda", KIND_BOTH = "Zioła i ruda", KIND_HERB = "Zioła",
    IN_HOUR = "na godzinę", IN_TEN = "w 10 min", TO_SKILL = "do umiejętności", LAP = "pętla %s min", LAP_ROW = "%s min", STOP_NEAR = "Zakończ: miejsca wokół mnie", SHOW_NEAR = "Pokaż miejsca wokół mnie",
    RUNNING = "Trwa teraz", NEAR_ONLY = "Bez trasy, tylko to, co blisko", FINISH = "Zakończ", SHOW = "Pokaż", ROUTE = "Trasa: ", HERE = "Tutaj: ", PASSED = "Za tobą %d z %d",
    SKIP_THIS = "Pomiń to miejsce", SKIP = "Pomiń", NEXT_IS = "Dalej na pętli: ", TURN = "Idź w drugą stronę", TURN_D = "Ta sama pętla, ale wstecz", TURN_DO = "Zawróć",
    LEAD = "Prowadź po pętli", LEAD_ME = "Prowadź", PICK = "Wybierz", PICKED_N = "Wybrano %d z %d", WITHOUT = ", bez: ", ELSEWHERE = "Gdzie jeszcze warto zbierać",
    GATHERING = "zbieram", PASS_BY = "omijam", DONT = "Omijaj", DO = "Zbieraj", LOOP_DONE = "Pętla ukończona", NOT_GROWN = "nowe jeszcze nie wyrosło", LOW_SKILL = "za niska umiejętność",
    NOTHING_NEAR = "Nic w pobliżu", SEARCHING = "szukam miejsc wokół", NEARBY = "miejsca blisko: %d", NO_DATA = "brak danych",
    ENGINE = {
        ABSORB = "Pochłonięcie", ABSORBED = "pochłonięte", ABSORBED_N = "%s pochłonięte", AUTO = "Automatyczny atak", BLOCK = "Blok", BLOCKED = "zablokowane", BLOCKED_N = "%s zablokowane",
        CRUSHING = "miażdżące", DEFLECT = "Odbicie", DODGE = "Unik", EVADE = "Uchylenie", GLANCING = "muśnięcie", IMMUNE = "Odporny", MISFIRE = "Niewypał", MISS = "Pudło",
        PARRY = "Parowanie", PET = "Zwierzak", REFLECT = "Odesłanie", RESIST = "Opór", RESISTED = "odparte", RESISTED_N = "%s odparte", UNNAMED = "Bez nazwy",
        UNNAMED_HEAL = "Leczenie bez nazwy", UNNAMED_X = "Bez nazwy: %s", B_LOG = "Ustaw dziennik na „My actions”", B_START = "Uruchom Pocket Neats",
        H_HIDE = "Prawy przycisk: ukryj do następnego logowania.", H_STOP = "Prawy przycisk: nie pytaj, póki wybrany jest ten filtr.",
        X_ALONE = "W pojedynkę twoje ciosy widać i bez nich. W drużynie Pocket Neats potrzebuje tych wierszy, by odróżnić twoje ciosy od cudzych.",
        X_CHANGE = "kliknięcie nie zmieniło dziennika walki. Otwórz jego kartę i wybierz „My actions” samodzielnie (dodatek do czatu może ukrywać kartę).",
        X_CLICK = "kliknij %s u góry ekranu. Nazwie to twoje krwawienia, a w drużynie pominie cudze ciosy.",
        X_CLICK_KEY = "kliknij %s u góry ekranu (lub naciśnij %s). Nazwie to twoje krwawienia, a w drużynie pominie cudze ciosy.",
        X_FILTER = "Dziennik walki nie jest ustawiony na „My actions”, więc gra nie przysyła Pocket Neats wierszy o twoich atakach i musi on zgadywać czar po czasie.",
        X_LINES = "Pocket Neats nie zdołał sam włączyć wierszy walki z gry. To kliknięcie raz otworzy kartę dziennika walki i wróci, co je uruchomi.",
        X_ON = "dziennik walki jest ustawiony na „%s”, więc gra nie przysyła wierszy o twoich atakach, a czary mogą mieć złe nazwy. Kliknij %s u góry ekranu lub wybierz „My actions” na karcie dziennika.",
        X_OPENS = "To kliknięcie otwiera kartę dziennika walki, wybiera „My actions” i wraca. Gra to zapamięta.",
        X_TAB = "kliknięcie nie otworzyło karty dziennika walki. Może ją ukrywać dodatek do czatu (jak Chattynator) i nie da się tego obejść. W pojedynkę twoje ciosy i tak widać; w drużynie cudze mogą wyglądać jak twoje. Prawy przycisk na przycisku go ukryje.",
    },
}
