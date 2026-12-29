local _, ns = ...
if not ns.Speaks("es") then return end

ns.T.es = {
    -- Amounts and money
    POINT = ",", COMMA = ".", MILLION = "m", THOUSAND = "k", GOLD = "o", SILVER = "p", COPPER = "c",
    -- Window
    T_DAMAGE = "Daño", T_HEALING = "Sanación", T_TAKEN = "Recibido", T_OTHER = "Otros", FARM = "Farmeo", GATHER = "Recoger", SETTINGS = "Ajustes", ON = "sí", OFF = "no",
    COMBAT = "Combate", METER = "Medidor de combate", METER_PLACE = "Lugar del medidor", OWN_PLACE = "propio", FOR_CHAT = "en lugar del chat",
    CHAT_NOTE = "En lugar del chat: se ve con el chat plegado", METER_SIZE = "Tamaño del medidor", METER_MOVE = "Mover el medidor",
    MOVE_NOTE = "Con la cruceta o el dedo, después el lugar es propio", NUMBERS = "Números de daño con iconos", YIELDS = "ceden",
    NUMBERS_RIVAL = "%s está activo y muestra los números", LANE = "Dónde van los números", LANE_MOB = "sobre el enemigo", LANE_SIDE = "junto a tu héroe", NUM_SIZE = "Tamaño de los números",
    SAMPLE = "Ver números de ejemplo", TAKEN_ON = "Daño recibido", TAKEN_NOTE = "A la izquierda del héroe", GAME_NUMBERS = "Números del juego", HIDDEN = "ocultos", SHOWN = "visibles",
    RUMBLE = "Vibración con un crítico", FARM_PLATE = "Placa de farmeo", FARM_NOTE = "Apagada: sigue contando", FARM_PLACE = "Lugar de la placa", BY_XP = "junto a la barra de PX",
    FARM_SIZE = "Tamaño de la placa", FARM_MOVE = "Mover la placa", VENDOR_ONLY = "Todo a precio de vendedor", VENDOR_ONLY_D = "Sin subasta: solo lo que da un vendedor",
    AUTO_PAUSE = "Pausa en ciudad y al ausentarse", REPAIRS_OFF = "Restar reparaciones", CONS_OFF = "Restar consumibles", CONS_OFF_D = "Comida, agua y pociones usadas en la sesión",
    MAIL = "Contar correo y subasta", MAIL_D = "Normalmente apagado: no es botín", GROUND = "Dibujar en el suelo", GROUND_NONE = "Faltan las carpetas PocketNeats_Ground, lo demás funciona",
    GROUND_D = "Apagado: solo placa, minimapa y mapa, más ligero para la consola", PRICE = "Precio sobre los puntos", PRICE_D = "Lo que da de media una veta o una hierba",
    HIGH = "Puntos por encima de mi habilidad", HIGH_D = "Muestra también lo que aún no puedes recoger", PINS = "Anillos en el minimapa", GATHER_PLATE = "Placa de recolección",
    GATHER_PLATE_D = "Se ve solo con la recolección activa", GATHER_PLACE = "Lugar de la placa de recolección", OVER_FARM = "sobre la de farmeo", GATHER_SIZE = "Tamaño de la placa de recolección",
    GATHER_MOVE = "Mover la placa de recolección", SUPPLIES = "Consumibles", STRIP = "Barra de consumibles", STRIP_D = "A la izquierda de la barra de PX, un toque lo usa", STRIP_WHAT = "Qué mostrar",
    WHAT_ALL = "todo lo de las bolsas", WHAT_BOUGHT = "los comprados", STRIP_WHAT_D = "Comprados: lo que vino de la pestaña Provisiones de Pocket Helper", STRIP_PLACE = "Lugar de la barra",
    STRIP_SIZE = "Tamaño de la barra", STRIP_ROW = "Iconos por fila", STRIP_ROW_D = "El resto forma una segunda fila arriba", STRIP_MOVE = "Mover la barra", WINDOW = "Ventana",
    MACRO = "Crear una macro para la barra", MACRO_D = "Un botón de la barra abre esta ventana", RESET = "Empezar \"Total\" de nuevo", RESET_SAY = "La cuenta empieza de nuevo",
    EUI = "Medidor de EllesmereUI", PRESS_AGAIN = "pulsa otra vez", IS_ON = "activo", EUI_SAY = "Desactivado. Otra pulsación recarga la interfaz (o /reload)",
    EUI_D = "No hacen falta dos medidores, pulsa para desactivarlo", MACRO_THERE = "La macro Neats ya está en la lista de macros",
    MACRO_DONE = "La macro Neats está lista: ponla en una barra desde la lista de macros", MACRO_FULL = "No se pudo: la lista de macros generales está llena", PER_SECOND = "%s por segundo",
    HOW_VENDOR = "vendedor", HOW_AUCTION = "subasta", HOW_DISENCHANT = "desencantar", HOW_SLOW = "se vende mal, a precio de vendedor", HOW_FORCED = "vendedor, tu elección", HOW_MADE = "fabricado",
    HOW_USED = "usado para fabricar", HOW_QUEST = "para una misión", HOW_NOPRICE = "sin precio de subasta, a precio de vendedor", HOW_UNKNOWN = "sin precio", COINS = "Monedas", COINS_D = "recogidas con el botín",
    PIECES_AT = "%s a %s", PIECES = "%s uds.", COSTS = "Gastos", REPAIR = "reparación %s", CONSUMABLES = ", consumibles %s", LOOT_EMPTY = "Aún nada. Recoge botín y la cuenta empieza sola",
    PER_HOUR = "%s por hora", BY_AUCTION = "de ello, por subasta", TOTAL = "total %s", RUNS = ", recorridos: ", PLACES_EMPTY = "Aquí se reunirán los sitios donde farmeaste", PLACES = "Sitios: ",
    HIDDEN_NOW = "El juego mostrará los números tras el combate", OTHER_EMPTY = "Aquí nadie interrumpió, disipó ni murió", NO_METER = "El medidor del juego no está disponible ahora",
    FIGHT_EMPTY = "Nada en este combate", NO_SPELLS = "El juego no dio el desglose por habilidades", PLACE_OF = "%d.º de %d", OLDER = "< combate anterior", NEWER = "combate siguiente >",
    MOVE_METER = "Mueve el medidor con la cruceta o el dedo", SAVE = "Guardar", CANCEL = "Cancelar", ALL_TIME = "Total", NO_FIGHTS = "Aún no hay combates", THIS_SESSION = "< esta sesión",
    MY_PLACES = "mis sitios >", WHERE_FARMED = "Dónde farmeaste", SESSION = "Sesión, %s", PICK_TITLE = "Qué recoger en la ruta", CHANGE = "Cambiar", DETAILS = "Detalles",
    BY_FIGHTS = "Por combate", ON_SCREEN = "En pantalla", TO_SCREEN = "A pantalla", AT_AUCTION = "Subasta", AT_VENDOR = "Vendedor", BY_SUM = "Por total", BY_HOUR = "Por hora",
    GO_ON = "Continuar", PAUSE = "Pausa", SURE = "¿Seguro?", NEW_SESSION = "Nueva sesión", SKILL_FIRST = "Habilidad", GOLD_FIRST = "Oro primero", ON_MAP = "En el mapa", BACK = "Atrás",
    CLOSE = "Cerrar", MOVE_FARM = "Mueve la placa de farmeo con la cruceta o el dedo", MOVE_GATHER = "Mueve la placa de recolección con la cruceta o el dedo",
    MOVE_STRIP = "Mueve la barra de consumibles con la cruceta o el dedo", DAMAGE_METER = "Medidor de daño", KEY_TOGGLE = "Abrir el medidor de combate", KEY_FARM = "Abrir el farmeo",
    KEY_GATHER = "Recolección: seguir la ruta o parar", KEY_NEXT = "Siguiente consumible", SLASH_SET = "ajustes", SLASH_FARM = "farmeo", SLASH_GATHER = "recoger", SLASH_TEST = "ejemplo",
    -- FarmPlate
    P_MANUAL = "pausa", P_AFK = "ausente", P_RESTING = "descanso", NO_LOOT = "aún sin botín", PER_H = "%s/h",
    -- Supplies
    H = "%dh", M = "%dm", S = "%ds",
    -- GatherPlate
    SAMPLE_NODE = "Marregal", PLACE_N = "punto %d de %d", METRES = "%d m",
    -- Data
    T_INTERRUPTS = "Interrupciones", T_DISPELS = "Disipaciones", T_DEATHS = "Muertes", FIGHT = "Combate", WEAPON_HIT = "Golpe de arma", ABILITY = "Habilidad ", HIT = "Golpe", ME = "Yo",
    -- Meter
    RATE_RAW = "%.0f/s", RATE = "%s/s", YOU = "Tú", GROUP = "Grupo", DAMAGE = "%s de daño", TARGET_NAME = "Nombre del objetivo", WITH_BEFORE = "Con el combate anterior",
    DAMAGE_MORE = "%s+ de daño", COUNTING = "contando...", NO_COUNT = "Sin medidor", PLACE_BY_DAMAGE = "%d.º de %d en daño", EMPTY = "Aún vacío",
    -- Numbers
    MISS = "fallo",
    -- Gather/Host
    NEAR_N = "puntos: %d", RIVAL = "Las rutas ya las guía ", AFTER_FIGHT = "Tras el combate: pulsa entonces otra vez", LOOP_OFF = "Todo está desactivado en esta ruta",
    GATHER_OFF = "Recolección apagada.", LEADING = "Te guío por la ruta: %s.", SHOWING = "Muestro los puntos de alrededor.", KIND_ORE = "Mineral", KIND_BOTH = "Hierbas y mineral", KIND_HERB = "Hierbas",
    IN_HOUR = "por hora", IN_TEN = "en 10 min", TO_SKILL = "de habilidad", LAP = "vuelta %s min", LAP_ROW = "%s min", STOP_NEAR = "Terminar: puntos cercanos", SHOW_NEAR = "Mostrar puntos cercanos",
    RUNNING = "En marcha", NEAR_ONLY = "Sin ruta, solo lo cercano", FINISH = "Terminar", SHOW = "Mostrar", ROUTE = "Ruta: ", HERE = "Aquí: ", PASSED = "Pasados %d de %d",
    SKIP_THIS = "Saltar este punto", SKIP = "Saltar", NEXT_IS = "Siguiente en la ruta: ", TURN = "Ir en el otro sentido", TURN_D = "La misma ruta, al revés", TURN_DO = "Dar la vuelta",
    LEAD = "Guiar por la ruta", LEAD_ME = "Guiarme", PICK = "Elegir", PICKED_N = "Elegidos %d de %d", WITHOUT = ", sin: ", ELSEWHERE = "Dónde más merece la pena",
    GATHERING = "recoger", PASS_BY = "pasar", DONT = "No recoger", DO = "Recoger", LOOP_DONE = "Ruta terminada", NOT_GROWN = "aún no ha crecido nada nuevo", LOW_SKILL = "falta habilidad",
    NOTHING_NEAR = "Nada cerca", SEARCHING = "busco puntos alrededor", NEARBY = "puntos cerca: %d", NO_DATA = "sin datos",
    ENGINE = {
        ABSORB = "Absorbe", ABSORBED = "absorbido", ABSORBED_N = "%s absorbido", AUTO = "Ataque automático", BLOCK = "Bloqueo", BLOCKED = "bloqueado", BLOCKED_N = "%s bloqueado",
        CRUSHING = "aplastante", DEFLECT = "Desviado", DODGE = "Esquivado", EVADE = "Evadido", GLANCING = "de refilón", IMMUNE = "Inmune", MISFIRE = "Errado", MISS = "Fallo",
        PARRY = "Parada", PET = "Mascota", REFLECT = "Reflejado", RESIST = "Resistido", RESISTED = "resistido", RESISTED_N = "%s resistido", UNNAMED = "Sin nombre",
        UNNAMED_HEAL = "Sanación sin nombre", UNNAMED_X = "Sin nombre: %s", B_LOG = "Poner el registro en \"Mis acciones\"", B_START = "Iniciar Pocket Neats",
        H_HIDE = "Clic derecho: ocultarlo hasta que vuelvas a entrar.", H_STOP = "Clic derecho: no preguntar más mientras uses este filtro.",
        X_ALONE = "En solitario tus golpes se ven sin ellas. En grupo, Pocket Neats necesita esas líneas para distinguir tus golpes de los demás.",
        X_CHANGE = "el clic no pudo cambiar el registro de combate. Abre su pestaña y elige tú \"Mis acciones\" (un addon de chat puede ocultar la pestaña).",
        X_CLICK = "haz clic en %s arriba en la pantalla. Da nombre a tus sangrados y, en grupo, deja fuera los golpes ajenos.",
        X_CLICK_KEY = "haz clic en %s arriba en la pantalla (o pulsa %s). Da nombre a tus sangrados y, en grupo, deja fuera los golpes ajenos.",
        X_FILTER = "Tu registro de combate no está en \"Mis acciones\", así que el juego no envía a Pocket Neats líneas de tus ataques y tiene que adivinar el hechizo por el momento.",
        X_LINES = "Pocket Neats no pudo activar por sí mismo las líneas de combate del juego. Este clic abre una vez la pestaña del registro y vuelve, y con eso empiezan.",
        X_ON = "tu registro de combate está en \"%s\", así que el juego no envía líneas de tus ataques y los hechizos pueden tener mal el nombre. Haz clic en %s arriba en la pantalla o elige \"Mis acciones\" en la pestaña del registro.",
        X_OPENS = "Este clic abre la pestaña del registro, elige \"Mis acciones\" y vuelve. El juego lo recuerda.",
        X_TAB = "el clic no pudo abrir la pestaña del registro de combate. Un addon de chat (como Chattynator) puede ocultarla, y no hay forma real de evitarlo. En solitario tus golpes se ven igual; en grupo, los ajenos pueden verse como tuyos. Clic derecho en el botón para ocultarlo.",
    },
}
