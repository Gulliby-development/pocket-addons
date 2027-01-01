local _, ns = ...
if not ns.Speaks("zh") then return end

ns.T.zh = {
    core = {
        TWIN = "请停用旧插件 Handheld GUI：它现在是 Pocket GUI。",
        KEY_OPEN = "打开设置", KEY_CHAT = "收起或显示聊天",
    },
    setup = {
        ON = "开", OFF = "关", BUSY = "等待", BROKE = "错误",
        CLASH = "%s 功能相同。请停用它，或点这里让两者都运行", BROKEN = "出错了，重新加载前保持关闭",
        HAS = "有自己的设置", CHOOSE = "选择", CHANGE = "更改", SETTINGS = "设置", CLOSE = "关闭", BACK_KEY = "返回",
        YES = "是", NO = "否",
        MORE = "下面还有 %d 个", FIRST = "回到顶部",
        O_preset = "方案", O_style = "样式", O_size = "大小", O_debuffSize = "减益图标大小", O_casts = "施法详情", O_threat = "威胁",
        O_debuffs = "你的减益", O_class = "玩家使用职业颜色", O_friendly = "友方姓名板保持原样", O_mark = "目标上的金色标记", O_health = "血条上显示数字",
        O_square = "方形小地图", O_header = "地图上方的游戏信息行", O_fold = "插件的地图按钮放进菜单", O_friends = "地图旁显示在线好友", O_auras = "增益使用我们的样式",
        O_quests = "任务列表", Q_LIST = "我们的", Q_GAME = "游戏自带", Q_NONE = "无",
        O_noAuraTip = "获得增益时不弹出提示", O_noLegend = "隐藏按键说明", O_weapons = "包括武器技能",
        O_cast = "施法条", O_xp = "经验条", O_stances = "姿态和光环", O_hide = "隐藏普通动作条", O_hide_D = "仅限手柄，键盘时保留",
        O_rep = "满级时显示声望", O_note = "收到密语时显示卡片", O_note_D = "聊天收起时", O_b_chat = "按钮：聊天", O_b_swap = "按钮：位面",
        O_b_host = "按钮：主机", O_b_reload = "按钮：重载", O_b_setup = "按钮：设置",
        FRESH = "重新生成布局", FRESH_D = "以游戏的手柄布局为基础，加上你的位置",
        FRESH_ASK = "以游戏的手柄布局重新生成吗？你在游戏编辑模式里对它做的修改会丢失。这里设置的位置会保留。界面将重新加载。",
        BACK = "恢复之前的布局", BACK_D = "恢复为：%s",
        BACK_ASK = "恢复你之前的布局吗？我们的布局会留在编辑模式的列表里。界面将重新加载。",
        EXPORT = "导出设置", EXPORT_D = "一行文字，包含模块、设置和位置",
        IMPORT = "导入设置", IMPORT_D = "用一行文字覆盖你的设置并重新加载界面",
        EXPORT_HOW = "复制这一行（Ctrl+C）并保存好。", IMPORT_HOW = "把那一行粘贴到这里（Ctrl+V）再导入。你的设置会被替换。",
        DO_IMPORT = "导入并重新加载", AGAIN = "重新进行首次设置",
        ERR_fight = "战斗中无法操作。", ERR_open = "请先关闭游戏的编辑模式。", ERR_none = "游戏现在没有给出布局。",
        ERR_full = "编辑模式没有空位放新布局。请删除一个再试。", ERR_line = "这一行不是我们的或已损坏。没有任何改动。",
        CANCEL = "取消",
        G_player = "玩家", G_target = "目标", G_focus = "焦点", G_pet = "宠物", G_party = "小队", G_raid = "团队", G_pad = "手柄按键", G_cast = "施法条",
        G_stances = "姿态", G_petbar = "宠物动作条", G_map = "小地图", G_buffs = "增益", G_debuffs = "减益", G_chat = "聊天", G_tooltip = "鼠标提示",
        G_tracker = "任务", G_xp = "经验",
        WIZ_LATER = "以后再说",
        OLD_BACK = "重新启用旧插件", OLD_BACK_D = "首次设置停用的插件。将重新加载",
        LAYOUT = "布局", OWN = "%s，自定义", OWN_N = "你移动过的框体：%d。它们叠加在此布局上。", OWN_KEPT = "你的自定义位置已收起：%d。按左右键可恢复。", OWN_NONE = "移动任意框体，此布局就成为你的自定义布局。", RESET_ALL = "重置",
        RESET_ASK = "要忘记此布局里的自定义位置吗？框体：%d。一切回到最初的位置。", EDIT = "移动框体", EDIT_D = "用手指拖动，或用方向键移动", PARTS = "已启用的模块", PARTS_D = "每个模块独立运行，随时可以开关", N_OF = "%d / %d",
        MORE_PAGE = "更多", MORE_D = "导出、导入、之前的布局、首次设置", GR_fight = "战斗", GR_map = "地图和任务", GR_chat = "聊天", GR_small = "小助手", PUT = "让游戏框体使用我们的布局", UPDATE = "更新框体位置",
        UPDATE_D = "将重新加载界面。战斗中不可用。", TAP = "点这里", DONE = "完成", DONE_LOAD = "保存并重新加载", ED_ASK = "%s 保留新位置    %s 全部还原", ED_KEYS = "%s 框体    %s 移动    %s 大小    %s 精确",
        DPAD = "方向键", FINE = "精确", WIZ_WHAT = "框体将按 %s 屏幕摆放。", WIZ_OLD = "以下功能相同的插件将停用：%s", WIZ_NOTE = "界面只重新加载一次。\n在设置的“更多”里可以全部还原。", PUT_NOW = "开始设置",
        SCALE_D = "位置按 100%% 缩放设计，你的是 %d%%：框体间距可能变小或变大。", AGAIN_D = "摆放框体，停用旧插件", LATER_WIZ = "首次设置在 /pg 的“更多”里等你。",
    },
    bars = {
        TITLE = "状态条", CAST = "施法条", XP = "经验条", STANCES = "姿态和光环", LEVEL = "%d, %d%%", RATE = "%s 经验/时",
        REP = "%s：%d%%", BROKEN = "被打断",
    },
    chat = {
        PART = "聊天和触摸按钮", TOUCH = "触摸按钮", CHAT = "聊天", SWAP = "位面", HOST_ON = "主机", HOST_OFF = "主机",
        RELOAD = "重载", SETUP = "设置", AGAIN = "再点", WHISPER = "新的密语", FROM = "%s 悄悄地说",
    },
    map = {
        TITLE = "地图和任务", QUESTS = "任务", READY = "可以交任务", FAILED = "失败", MORE = "还有 %d 个", TRACK = "点击：指引到此任务",
        ADDONS = "插件按钮", ADDONS_TIP = "点击：在菜单中显示全部",
    },
    friends = {
        FRIENDS = "在线好友", NONE = "现在没有人在线。", INVITE = "邀请入队", WRITE = "发送消息", BACK = "返回",
        LEVEL = "%d 级", SENT = "已发送", LOCKED = "游戏现在不允许发送消息。", TIP = "点击：查看谁在线", HOW = "输入后按回车",
    },
    guide = {
        TITLE = "Polestar 攻略", LOOK = "预览后面", LOOT = "拾取：%s", LOOT_OF = "拾取：%s（%s）", THEN = "然后：%s", THEN_N = "然后：%s，还有 %d 个", MORE = "还有 %d 个目标",
        PICK = "选择攻略", PICK_D = "Polestar 没有打开攻略", PAUSED = "攻略已暂停", GO_ON = "继续", ENDED = "这个攻略已完成", ASKS = "Polestar 有个问题", ASK_GROUP = "这需要组队，做吗？", ASK_DUNGEON = "地下城：%s，去吗？", YES = "做", NO = "不做",
        FOLD = "回到小攻略", SKIP = "跳过", SURE = "确定？", UNDO = "撤销", GUIDES = "攻略", FULL = "Polestar", DONE = "已完成 %d",
        O_goals = "同时显示的目标", O_note = "攻略提示", O_note_D = "有多少空间就显示多少；点击可收起为两行", O_next = "接下来的内容",
        O_quests = "我们的任务列表", Q_HIDE = "隐藏", Q_UNDER = "放得下就在下面", O_quests_D = "攻略指引时",
        O_fight = "战斗中缩小", O_fight_D = "只显示当前目标", O_arrow = "Polestar 箭头放在我们的位置", O_arrow_D = "在上方，不挡我们的框体",
        O_macro = "用目标宏代替按钮", O_macro_D = "通用宏 PolestarTarget，可放到任意按键",
        O_look = "箭头使用我们的样式", O_look_D = "Polestar 找路，我们来画",
        O_buttons = "Polestar 按钮放在我们的位置", O_buttons_D = "任务物品、目标、炉石", NONE = "Polestar 未加载：没有可显示的内容", ARROW = "Polestar：箭头", BUTTONS = "Polestar：按钮",
    },
    plates = {
        PART = "姓名板", solo = "单人", dungeon = "地下城", large = "大号", own = "自定义",
        thin = "细", modern = "现代", block = "方块", cast = "突出施法",
    },
    units = {
        TITLE = "单位框体", TOT = "目标的目标", AURAS = "目标效果", DEAD = "死亡", GHOST = "灵魂", OFFLINE = "离线",
    },
    padbar = {
        NAMES = "手柄按键上不显示宏名称",
    },
    extras = {
        HINTS = "减少手柄提示", QUIET = "静默拦截提示", SKILL = "技能提升", CRAFT = "专业助手", PET = "宠物喂食宏",
        BAGS = "手柄模式的背包栏", RANGE = "超出范围变红", MAP = "地图上的插件标记",
        BLOCKED = "操作被拦截", BLOCKED_N = "被拦截的操作：%d", BLOCKED_SAY = "%s 的操作被游戏拒绝，只有游戏自己能执行：%s。重新加载即可恢复。",
        ADDON = "某个插件", RELOAD = "重载", CAPPED = "该学习下一级了", CAN = "可以制作：%d", CANNOT = "材料还不够", ANY = "商人那里都有",
        BUY = "购买", MISS = "缺少", BEST = "最适合卖给商人：%s x%d，%s", NOROOM = "此角色没有空位放新的宏。",
    },
    tempo = {
        TITLE = "循环助手（Tempo）", NONE = "Tempo 未加载",
    },
    tip = {
        TITLE = "简短的生物提示",
    },
    zoom = {
        TITLE = "镜头：放大和缩小",
    },
}
