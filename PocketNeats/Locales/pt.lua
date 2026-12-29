local _, ns = ...
if not ns.Speaks("pt") then return end

ns.T.pt = {
    -- Amounts and money
    POINT = ",", COMMA = ".", MILLION = "m", THOUSAND = "k", GOLD = "o", SILVER = "p", COPPER = "c",
    -- Window
    T_DAMAGE = "Dano", T_HEALING = "Cura", T_TAKEN = "Recebido", T_OTHER = "Outros", FARM = "Farm", GATHER = "Coleta", SETTINGS = "Opções", ON = "sim", OFF = "não",
    COMBAT = "Combate", METER = "Medidor de combate", METER_PLACE = "Lugar do medidor", OWN_PLACE = "próprio", FOR_CHAT = "no lugar do chat",
    CHAT_NOTE = "No lugar do chat: aparece com o chat recolhido", METER_SIZE = "Tamanho do medidor", METER_MOVE = "Mover o medidor",
    MOVE_NOTE = "Com o direcional ou o dedo, depois o lugar é próprio", NUMBERS = "Números de dano com ícones", YIELDS = "cedem a vez",
    NUMBERS_RIVAL = "%s está ligado e mostra os números", LANE = "Onde ficam os números", LANE_MOB = "sobre o inimigo", LANE_SIDE = "ao lado do herói", NUM_SIZE = "Tamanho dos números",
    SAMPLE = "Mostrar números de exemplo", TAKEN_ON = "Dano em mim", TAKEN_NOTE = "À esquerda do herói", GAME_NUMBERS = "Números do jogo", HIDDEN = "ocultos", SHOWN = "visíveis",
    RUMBLE = "Vibração no crítico", FARM_PLATE = "Painel de farm", FARM_NOTE = "Desligado: continua contando", FARM_PLACE = "Lugar do painel", BY_XP = "junto à barra de XP",
    FARM_SIZE = "Tamanho do painel", FARM_MOVE = "Mover o painel", VENDOR_ONLY = "Tudo a preço de comerciante", VENDOR_ONLY_D = "Sem leilão: só o que o comerciante paga",
    AUTO_PAUSE = "Pausa na cidade e ao se ausentar", REPAIRS_OFF = "Descontar reparos", CONS_OFF = "Descontar consumíveis", CONS_OFF_D = "Comida, água e poções usadas na sessão",
    MAIL = "Contar correio e leilão", MAIL_D = "Normalmente desligado: não é saque", GROUND = "Desenhar no chão", GROUND_NONE = "Faltam as pastas PocketNeats_Ground, o resto funciona",
    GROUND_D = "Desligado: só painel, minimapa e mapa, mais leve para o portátil", PRICE = "Preço sobre os pontos", PRICE_D = "Quanto rende em média um veio ou uma erva",
    HIGH = "Pontos acima da minha perícia", HIGH_D = "Mostra também o que você ainda não coleta", PINS = "Anéis no minimapa", GATHER_PLATE = "Painel de coleta",
    GATHER_PLATE_D = "Aparece só com a coleta ligada", GATHER_PLACE = "Lugar do painel de coleta", OVER_FARM = "acima do farm", GATHER_SIZE = "Tamanho do painel de coleta",
    GATHER_MOVE = "Mover o painel de coleta", SUPPLIES = "Consumíveis", STRIP = "Faixa de consumíveis", STRIP_D = "À esquerda da barra de XP, um toque usa", STRIP_WHAT = "O que mostrar",
    WHAT_ALL = "tudo das bolsas", WHAT_BOUGHT = "os comprados", STRIP_WHAT_D = "Comprados: o que veio da aba Suprimentos do Pocket Helper", STRIP_PLACE = "Lugar da faixa",
    STRIP_SIZE = "Tamanho da faixa", STRIP_ROW = "Ícones por fileira", STRIP_ROW_D = "O resto forma uma segunda fileira acima", STRIP_MOVE = "Mover a faixa", WINDOW = "Janela",
    MACRO = "Criar macro para a barra", MACRO_D = "Um botão na barra abre esta janela", RESET = "Recomeçar \"Total\"", RESET_SAY = "A contagem recomeçou",
    EUI = "Medidor do EllesmereUI", PRESS_AGAIN = "aperte de novo", IS_ON = "ligado", EUI_SAY = "Desligado. Mais um toque recarrega a interface (ou /reload)",
    EUI_D = "Dois medidores são demais, aperte para desligá-lo", MACRO_THERE = "A macro Neats já está na lista de macros",
    MACRO_DONE = "A macro Neats está pronta: ponha-a numa barra pela lista de macros", MACRO_FULL = "Não deu: a lista de macros gerais está cheia", PER_SECOND = "%s por segundo",
    HOW_VENDOR = "comerciante", HOW_AUCTION = "leilão", HOW_DISENCHANT = "desencantar", HOW_SLOW = "vende mal, preço de comerciante", HOW_FORCED = "comerciante, sua escolha", HOW_MADE = "criado",
    HOW_USED = "usado para criar", HOW_QUEST = "para uma missão", HOW_NOPRICE = "sem preço de leilão, preço de comerciante", HOW_UNKNOWN = "sem preço", COINS = "Moedas", COINS_D = "pegas com o saque",
    PIECES_AT = "%s a %s", PIECES = "%s un.", COSTS = "Gastos", REPAIR = "reparo %s", CONSUMABLES = ", consumíveis %s", LOOT_EMPTY = "Nada ainda. Pegue um saque e a contagem começa sozinha",
    PER_HOUR = "%s por hora", BY_AUCTION = "disso, pelo leilão", TOTAL = "total %s", RUNS = ", passagens: ", PLACES_EMPTY = "Aqui ficarão os lugares onde você farmou", PLACES = "Lugares: ",
    HIDDEN_NOW = "O jogo mostra os números após o combate", OTHER_EMPTY = "Aqui ninguém interrompeu, dissipou nem morreu", NO_METER = "O medidor do jogo não está disponível agora",
    FIGHT_EMPTY = "Nada neste combate", NO_SPELLS = "O jogo não deu os dados por habilidade", PLACE_OF = "%dº de %d", OLDER = "< combate anterior", NEWER = "combate seguinte >",
    MOVE_METER = "Mova o medidor com o direcional ou o dedo", SAVE = "Salvar", CANCEL = "Cancelar", ALL_TIME = "Total", NO_FIGHTS = "Ainda não houve combate", THIS_SESSION = "< esta sessão",
    MY_PLACES = "meus lugares >", WHERE_FARMED = "Onde você farmou", SESSION = "Sessão, %s", PICK_TITLE = "O que coletar na rota", CHANGE = "Mudar", DETAILS = "Detalhes",
    BY_FIGHTS = "Por combate", ON_SCREEN = "Na tela", TO_SCREEN = "Pôr na tela", AT_AUCTION = "Leilão", AT_VENDOR = "Comerciante", BY_SUM = "Por total", BY_HOUR = "Por hora",
    GO_ON = "Continuar", PAUSE = "Pausa", SURE = "Certeza?", NEW_SESSION = "Nova sessão", SKILL_FIRST = "Perícia antes", GOLD_FIRST = "Ouro antes", ON_MAP = "No mapa", BACK = "Voltar",
    CLOSE = "Fechar", MOVE_FARM = "Mova o painel de farm com o direcional ou o dedo", MOVE_GATHER = "Mova o painel de coleta com o direcional ou o dedo",
    MOVE_STRIP = "Mova a faixa de consumíveis com o direcional ou o dedo", DAMAGE_METER = "Medidor de dano", KEY_TOGGLE = "Abrir o medidor de combate", KEY_FARM = "Abrir o farm",
    KEY_GATHER = "Coleta: seguir a rota ou parar", KEY_NEXT = "Próximo consumível", SLASH_SET = "opcoes", SLASH_FARM = "farmar", SLASH_GATHER = "coleta", SLASH_TEST = "exemplo",
    -- FarmPlate
    P_MANUAL = "pausa", P_AFK = "ausente", P_RESTING = "descanso", NO_LOOT = "ainda sem saque", PER_H = "%s/h",
    -- Supplies
    H = "%dh", M = "%dm", S = "%ds",
    -- GatherPlate
    SAMPLE_NODE = "Magi-real", PLACE_N = "ponto %d de %d", METRES = "%d m",
    -- Data
    T_INTERRUPTS = "Interrupções", T_DISPELS = "Dissipações", T_DEATHS = "Mortes", FIGHT = "Combate", WEAPON_HIT = "Golpe de arma", ABILITY = "Habilidade ", HIT = "Golpe", ME = "Eu",
    -- Meter
    RATE_RAW = "%.0f/s", RATE = "%s/s", YOU = "Você", GROUP = "Grupo", DAMAGE = "%s de dano", TARGET_NAME = "Nome do alvo", WITH_BEFORE = "Com o combate anterior",
    DAMAGE_MORE = "%s+ de dano", COUNTING = "contando...", NO_COUNT = "Sem medidor", PLACE_BY_DAMAGE = "%dº de %d em dano", EMPTY = "Ainda vazio",
    -- Numbers
    MISS = "errou",
    -- Gather/Host
    NEAR_N = "pontos: %d", RIVAL = "As rotas já são guiadas por ", AFTER_FIGHT = "Depois do combate: aperte então de novo", LOOP_OFF = "Tudo está desligado nesta rota",
    GATHER_OFF = "Coleta desligada.", LEADING = "Guiando pela rota: %s.", SHOWING = "Mostrando os pontos ao redor.", KIND_ORE = "Minério", KIND_BOTH = "Ervas e minério", KIND_HERB = "Ervas",
    IN_HOUR = "por hora", IN_TEN = "em 10 min", TO_SKILL = "de perícia", LAP = "volta %s min", LAP_ROW = "volta %s min", STOP_NEAR = "Encerrar: pontos ao meu redor", SHOW_NEAR = "Mostrar pontos ao meu redor",
    RUNNING = "Em andamento", NEAR_ONLY = "Sem rota, só o que está perto", FINISH = "Encerrar", SHOW = "Mostrar", ROUTE = "Rota: ", HERE = "Aqui: ", PASSED = "Passados %d de %d",
    SKIP_THIS = "Pular este ponto", SKIP = "Pular", NEXT_IS = "Próximo na rota: ", TURN = "Ir no outro sentido", TURN_D = "A mesma rota, ao contrário", TURN_DO = "Inverter",
    LEAD = "Guiar pela rota", LEAD_ME = "Guiar", PICK = "Escolher", PICKED_N = "Escolhidos %d de %d", WITHOUT = ", sem: ", ELSEWHERE = "Onde mais vale a pena",
    GATHERING = "coletar", PASS_BY = "deixar", DONT = "Não coletar", DO = "Coletar", LOOP_DONE = "Rota concluída", NOT_GROWN = "nada novo cresceu ainda", LOW_SKILL = "falta perícia",
    NOTHING_NEAR = "Nada por perto", SEARCHING = "procurando pontos ao redor", NEARBY = "pontos perto: %d", NO_DATA = "sem dados",
    ENGINE = {
        ABSORB = "Absorvido", ABSORBED = "absorvido", ABSORBED_N = "%s absorvido", AUTO = "Ataque automático", BLOCK = "Bloqueado", BLOCKED = "bloqueado", BLOCKED_N = "%s bloqueado",
        CRUSHING = "esmagador", DEFLECT = "Desviado", DODGE = "Esquivado", EVADE = "Evadido", GLANCING = "de raspão", IMMUNE = "Imune", MISFIRE = "Falhou", MISS = "Errou",
        PARRY = "Aparado", PET = "Ajudante", REFLECT = "Refletido", RESIST = "Resistido", RESISTED = "resistido", RESISTED_N = "%s resistido", UNNAMED = "Sem nome",
        UNNAMED_HEAL = "Cura sem nome", UNNAMED_X = "Sem nome: %s", B_LOG = "Pôr o registro em \"Minhas ações\"", B_START = "Iniciar o Pocket Neats",
        H_HIDE = "Clique direito: ocultar até você entrar de novo.", H_STOP = "Clique direito: não perguntar mais com este filtro.",
        X_ALONE = "Sozinho, seus golpes aparecem sem elas. Em grupo, o Pocket Neats precisa dessas linhas para separar os seus golpes dos outros.",
        X_CHANGE = "o clique não conseguiu mudar o registro de combate. Abra a aba dele e escolha você mesmo \"Minhas ações\" (um addon de chat pode esconder a aba).",
        X_CLICK = "clique em %s no alto da tela. Isso dá nome aos seus sangramentos e, em grupo, deixa de fora os golpes dos outros.",
        X_CLICK_KEY = "clique em %s no alto da tela (ou aperte %s). Isso dá nome aos seus sangramentos e, em grupo, deixa de fora os golpes dos outros.",
        X_FILTER = "Seu registro de combate não está em \"Minhas ações\", então o jogo não manda ao Pocket Neats linhas dos seus ataques, e ele precisa adivinhar o feitiço pelo momento.",
        X_LINES = "O Pocket Neats não conseguiu ligar sozinho as linhas de combate do jogo. Este clique abre uma vez a aba do registro de combate e volta, o que as inicia.",
        X_ON = "seu registro de combate está em \"%s\", então o jogo não manda linhas dos seus ataques e os feitiços podem ter o nome errado. Clique em %s no alto da tela ou escolha \"Minhas ações\" na aba do registro.",
        X_OPENS = "Este clique abre a aba do registro de combate, escolhe \"Minhas ações\" e volta. O jogo guarda isso.",
        X_TAB = "o clique não conseguiu abrir a aba do registro de combate. Um addon de chat (como o Chattynator) pode escondê-la, e não há como contornar. Sozinho, seus golpes aparecem mesmo assim; em grupo, os dos outros podem parecer seus. Clique direito no botão para ocultá-lo.",
    },
}
