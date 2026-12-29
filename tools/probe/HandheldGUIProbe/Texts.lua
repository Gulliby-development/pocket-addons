local _, ns = ...

local en = {
	TITLE = "Pad button probe",
	layout = "1. Place of the block", layout_d = "Edit Mode layout, up by this much. Needs a reload.",
	scale = "2. Size of the block", scale_d = "All pad buttons together, percent.",
	halves = "3. Size of the button groups", halves_d = "D-pad and ABXY apart from the rest, percent.",
	anchors = "4. L2 and R2 rows apart", anchors_d = "How far the side rows move outwards.",
	spread = "5. D-pad and ABXY apart", spread_d = "May jump back when pressed in a fight.",
	ON = "On", OFF = "Off", WAIT = "after the fight",
	ALIVE = "All works", DEAD = "Buttons died", RELOAD = "Reload", ALLOFF = "All off",
	NOPAD = "The pad buttons are not on the screen. Switch the gamepad mode on.",
	OK = "Holds. Fights: %d, slipped in a fight: %d, blocked: %d",
	IDLE = "Switch on one step, play, then press one of the two buttons below.",
	NOTED = "Noted.", NEEDRELOAD = "Press Reload to finish.",
	E_API = "The game gives no Edit Mode layouts.", E_FULL = "Five account layouts already: no room for one more.",
	E_SYSTEM = "The layout has no pad block.", E_BACK = "Your old layout was not found: pick it in Edit Mode.",
	E_FAIL = "The game refused: %s",
}
local ru = {
	TITLE = "Проба кнопок геймпада",
	layout = "1. Место всего блока", layout_d = "Через режим правки, выше на столько. Нужна перезагрузка.",
	scale = "2. Размер всего блока", scale_d = "Все кнопки геймпада вместе, проценты.",
	halves = "3. Размер групп кнопок", halves_d = "Отдельно крестовина и ABXY, проценты.",
	anchors = "4. Раздвинуть ряды L2 и R2", anchors_d = "На сколько боковые ряды уходят к краям.",
	spread = "5. Раздвинуть крестовину и ABXY", spread_d = "В бою при нажатии может прыгать назад.",
	ON = "Вкл", OFF = "Выкл", WAIT = "после боя",
	ALIVE = "Всё работает", DEAD = "Кнопки умерли", RELOAD = "Перезагрузить", ALLOFF = "Выключить всё",
	NOPAD = "Кнопок геймпада нет на экране. Включи режим геймпада.",
	OK = "Держится. Боёв: %d, сбилось в бою: %d, блокировок: %d",
	IDLE = "Включи один шаг, поиграй и нажми одну из двух кнопок ниже.",
	NOTED = "Записано.", NEEDRELOAD = "Нажми «Перезагрузить», чтобы закончить.",
	E_API = "Игра не даёт раскладки режима правки.", E_FULL = "Уже пять общих раскладок, для новой нет места.",
	E_SYSTEM = "В раскладке нет блока геймпада.", E_BACK = "Прежняя раскладка не нашлась: выбери её в режиме правки.",
	E_FAIL = "Игра отказала: %s",
}
local mine = GetLocale() == "ruRU" and ru or en
ns.L = setmetatable({}, { __index = function(_, k) return mine[k] or en[k] or k end })
ns.TEXTS = { en = en, ru = ru }
