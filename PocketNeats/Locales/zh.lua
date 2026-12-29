local _, ns = ...
if not ns.Speaks("zh") then return end

ns.T.zh = {
    -- Amounts and money
    POINT = ".", COMMA = ",", MILLION = "m", THOUSAND = "k", GOLD = "金", SILVER = "银", COPPER = "铜",
    -- Window
    T_DAMAGE = "伤害", T_HEALING = "治疗", T_TAKEN = "承受", T_OTHER = "其他", FARM = "刷金", GATHER = "采集", SETTINGS = "设置", ON = "开", OFF = "关",
    COMBAT = "战斗", METER = "战斗统计", METER_PLACE = "统计的位置", OWN_PLACE = "自定义", FOR_CHAT = "代替聊天",
    CHAT_NOTE = "代替聊天：聊天收起时显示", METER_SIZE = "统计的大小", METER_MOVE = "移动统计",
    MOVE_NOTE = "用方向键或手指，之后成为自定义位置", NUMBERS = "带图标的伤害数字", YIELDS = "让出",
    NUMBERS_RIVAL = "%s 已启用，由它显示数字", LANE = "数字的位置", LANE_MOB = "怪物上方", LANE_SIDE = "角色旁边", NUM_SIZE = "数字大小",
    SAMPLE = "显示示例数字", TAKEN_ON = "我受到的伤害", TAKEN_NOTE = "在角色左侧", GAME_NUMBERS = "游戏自带数字", HIDDEN = "隐藏", SHOWN = "显示",
    RUMBLE = "暴击时震动", FARM_PLATE = "刷金面板", FARM_NOTE = "关闭后仍会统计", FARM_PLACE = "面板的位置", BY_XP = "在经验条旁",
    FARM_SIZE = "面板的大小", FARM_MOVE = "移动面板", VENDOR_ONLY = "全部按商人价格", VENDOR_ONLY_D = "不计拍卖行：只算商人给的价",
    AUTO_PAUSE = "在城市或离开时暂停", REPAIRS_OFF = "扣除修理费", CONS_OFF = "扣除消耗品", CONS_OFF_D = "本次使用的食物、水和药水",
    MAIL = "计入邮件和拍卖", MAIL_D = "通常关闭：这不是战利品", GROUND = "在地面上绘制", GROUND_NONE = "缺少 PocketNeats_Ground 文件夹，其他功能正常",
    GROUND_D = "关闭：只有面板、小地图和地图，掌机更轻松", PRICE = "采集点上的价格", PRICE_D = "矿脉或草药的平均收益",
    HIGH = "超出我技能的采集点", HIGH_D = "也显示还不能采集的", PINS = "小地图上的圆环", GATHER_PLATE = "采集面板",
    GATHER_PLATE_D = "仅在采集开启时显示", GATHER_PLACE = "采集面板的位置", OVER_FARM = "在刷金面板上方", GATHER_SIZE = "采集面板的大小",
    GATHER_MOVE = "移动采集面板", SUPPLIES = "消耗品", STRIP = "消耗品栏", STRIP_D = "在经验条左侧，点击使用", STRIP_WHAT = "显示什么",
    WHAT_ALL = "背包里全部", WHAT_BOUGHT = "购买的", STRIP_WHAT_D = "购买的：来自 Pocket Helper 的“消耗品”页", STRIP_PLACE = "消耗品栏的位置",
    STRIP_SIZE = "消耗品栏的大小", STRIP_ROW = "每行图标数", STRIP_ROW_D = "其余的在上方排成第二行", STRIP_MOVE = "移动消耗品栏", WINDOW = "窗口",
    MACRO = "为动作条创建宏", MACRO_D = "用动作条按钮打开此窗口", RESET = "重新开始“全部”统计", RESET_SAY = "已重新开始统计",
    EUI = "EllesmereUI 的统计", PRESS_AGAIN = "再按一次", IS_ON = "已启用", EUI_SAY = "已停用。再按一次重新加载界面（或 /reload）",
    EUI_D = "不需要两个统计，按下可停用它", MACRO_THERE = "宏 Neats 已在宏列表中",
    MACRO_DONE = "宏 Neats 已创建：请从宏列表拖到动作条", MACRO_FULL = "失败：通用宏列表已满", PER_SECOND = "每秒 %s",
    HOW_VENDOR = "商人", HOW_AUCTION = "拍卖行", HOW_DISENCHANT = "分解", HOW_SLOW = "不好卖，按商人价格", HOW_FORCED = "商人，你的选择", HOW_MADE = "制造",
    HOW_USED = "用于制造", HOW_QUEST = "任务用", HOW_NOPRICE = "没有拍卖价，按商人价格", HOW_UNKNOWN = "没有价格", COINS = "金币", COINS_D = "拾取获得",
    PIECES_AT = "%s 个，单价 %s", PIECES = "%s 个", COSTS = "支出", REPAIR = "修理 %s", CONSUMABLES = "，消耗品 %s", LOOT_EMPTY = "还没有内容。拾取战利品后会自动统计",
    PER_HOUR = "每小时 %s", BY_AUCTION = "其中按拍卖行", TOTAL = "共 %s", RUNS = "，次数：", PLACES_EMPTY = "你刷过的地方会列在这里", PLACES = "地点：",
    HIDDEN_NOW = "战斗结束后游戏才显示数字", OTHER_EMPTY = "这里没有人打断、驱散或死亡", NO_METER = "游戏的统计现在不可用",
    FIGHT_EMPTY = "这场战斗没有内容", NO_SPELLS = "游戏没有给出技能明细", PLACE_OF = "第 %d / %d", OLDER = "< 更早的战斗", NEWER = "更晚的战斗 >",
    MOVE_METER = "用方向键或手指移动统计", SAVE = "保存", CANCEL = "取消", ALL_TIME = "全部", NO_FIGHTS = "还没有战斗", THIS_SESSION = "< 本次",
    MY_PLACES = "我的地点 >", WHERE_FARMED = "刷过的地方", SESSION = "本次，%s", PICK_TITLE = "在路线上采集什么", CHANGE = "更改", DETAILS = "明细",
    BY_FIGHTS = "按战斗", ON_SCREEN = "已在屏幕上", TO_SCREEN = "放到屏幕", AT_AUCTION = "按拍卖行", AT_VENDOR = "按商人", BY_SUM = "按总计", BY_HOUR = "按小时",
    GO_ON = "继续", PAUSE = "暂停", SURE = "确定？", NEW_SESSION = "重新开始", SKILL_FIRST = "技能优先", GOLD_FIRST = "金币优先", ON_MAP = "在地图上", BACK = "返回",
    CLOSE = "关闭", MOVE_FARM = "用方向键或手指移动刷金面板", MOVE_GATHER = "用方向键或手指移动采集面板",
    MOVE_STRIP = "用方向键或手指移动消耗品栏", DAMAGE_METER = "伤害统计", KEY_TOGGLE = "打开战斗统计", KEY_FARM = "打开刷金",
    KEY_GATHER = "采集：跟随路线或结束", KEY_NEXT = "下一个消耗品", SLASH_SET = "设置", SLASH_FARM = "刷金", SLASH_GATHER = "采集", SLASH_TEST = "示例",
    -- FarmPlate
    P_MANUAL = "暂停", P_AFK = "离开", P_RESTING = "休息", NO_LOOT = "还没有战利品", PER_H = "%s/时",
    -- Supplies
    H = "%d时", M = "%d分", S = "%d秒",
    -- GatherPlate
    SAMPLE_NODE = "魔皇草", PLACE_N = "第 %d / %d 处", METRES = "%d 码",
    -- Data
    T_INTERRUPTS = "打断", T_DISPELS = "驱散", T_DEATHS = "死亡", FIGHT = "战斗", WEAPON_HIT = "武器攻击", ABILITY = "技能 ", HIT = "攻击", ME = "我",
    -- Meter
    RATE_RAW = "%.0f/秒", RATE = "%s/秒", YOU = "你", GROUP = "队伍", DAMAGE = "%s 伤害", TARGET_NAME = "目标名称", WITH_BEFORE = "含上一场战斗",
    DAMAGE_MORE = "%s+ 伤害", COUNTING = "统计中……", NO_COUNT = "统计不可用", PLACE_BY_DAMAGE = "伤害第 %d / %d", EMPTY = "还没有内容",
    -- Numbers
    MISS = "未命中",
    -- Gather/Host
    NEAR_N = "采集点：%d", RIVAL = "路线已由此插件指引：", AFTER_FIGHT = "战斗结束后请再按一次", LOOP_OFF = "这条路线上的全部都已关闭",
    GATHER_OFF = "采集已关闭。", LEADING = "正在沿路线指引：%s。", SHOWING = "正在显示周围的采集点。", KIND_ORE = "矿石", KIND_BOTH = "草药和矿石", KIND_HERB = "草药",
    IN_HOUR = "每小时", IN_TEN = "每 10 分钟", TO_SKILL = "技能点", LAP = "一圈 %s 分钟", LAP_ROW = "一圈 %s 分钟", STOP_NEAR = "结束：周围的采集点", SHOW_NEAR = "显示周围的采集点",
    RUNNING = "进行中", NEAR_ONLY = "没有路线，只看附近", FINISH = "结束", SHOW = "显示", ROUTE = "路线：", HERE = "这里：", PASSED = "已过 %d / %d",
    SKIP_THIS = "跳过这个点", SKIP = "跳过", NEXT_IS = "路线上的下一个：", TURN = "反方向走", TURN_D = "同一条路线，反着走", TURN_DO = "掉头",
    LEAD = "沿路线指引", LEAD_ME = "指引我", PICK = "选择", PICKED_N = "已选 %d / %d", WITHOUT = "，不含：", ELSEWHERE = "其他值得采集的地方",
    GATHERING = "采集", PASS_BY = "跳过", DONT = "不采集", DO = "采集", LOOP_DONE = "路线完成", NOT_GROWN = "新的还没长出来", LOW_SKILL = "技能不足",
    NOTHING_NEAR = "附近没有", SEARCHING = "正在寻找周围的点", NEARBY = "附近的点：%d", NO_DATA = "没有数据",
    ENGINE = {
        ABSORB = "吸收", ABSORBED = "被吸收", ABSORBED_N = "%s 被吸收", AUTO = "自动攻击", BLOCK = "格挡", BLOCKED = "被格挡", BLOCKED_N = "%s 被格挡",
        CRUSHING = "碾压", DEFLECT = "偏斜", DODGE = "躲闪", EVADE = "闪避", GLANCING = "偏斜", IMMUNE = "免疫", MISFIRE = "走火", MISS = "未命中",
        PARRY = "招架", PET = "宠物", REFLECT = "反射", RESIST = "抵抗", RESISTED = "被抵抗", RESISTED_N = "%s 被抵抗", UNNAMED = "未知",
        UNNAMED_HEAL = "未知治疗", UNNAMED_X = "未知 %s", B_LOG = "把战斗记录设为“我的动作”", B_START = "启动 Pocket Neats",
        H_HIDE = "右键点击：隐藏到下次登录。", H_STOP = "右键点击：使用此过滤器时不再询问。",
        X_ALONE = "单人时没有它也会显示你的攻击。组队时 Pocket Neats 需要这些信息来区分你和别人的攻击。",
        X_CHANGE = "点击未能更改战斗记录。请打开战斗记录标签并自己选择“我的动作”（聊天插件可能隐藏了该标签）。",
        X_CLICK = "请点击屏幕上方的 %s。它会显示你的流血效果名称，并在组队时排除别人的攻击。",
        X_CLICK_KEY = "请点击屏幕上方的 %s（或按 %s）。它会显示你的流血效果名称，并在组队时排除别人的攻击。",
        X_FILTER = "你的战斗记录不在“我的动作”，所以游戏没有把你的攻击信息发给 Pocket Neats，它只能按时间猜测是哪个法术。",
        X_LINES = "Pocket Neats 无法自行开启游戏的战斗信息。点击会打开一次战斗记录标签再切换回来，从而开启它们。",
        X_ON = "你的战斗记录在“%s”，所以游戏不发送你的攻击信息，法术名称可能有误。请点击屏幕上方的 %s，或在战斗记录标签中选择“我的动作”。",
        X_OPENS = "点击会打开战斗记录标签，选择“我的动作”再切换回来。游戏会记住这个设置。",
        X_TAB = "点击未能打开游戏的战斗记录标签。聊天插件（如 Chattynator）可能隐藏了它，没有办法绕过。单人时仍会显示你的攻击；组队时别人的攻击可能显示成你的。右键点击按钮可隐藏它。",
    },
}
