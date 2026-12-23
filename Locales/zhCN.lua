local L = LibStub("AceLocale-3.0"):NewLocale("PersonalPlayerNotes", "zhCN")
if not L then
    return
end

-- White        |cffffffff
-- Red          |cffff0000
-- Light Blue   |c0000ffff
-- Yellow       |cffffd700
-- Orange       |cffff8c00
-- Black        |c00000000
-- GOLDENROD    |cFFDAA520
-- TAN          |cFFD2B48C

L["PPN"] = "关注名单"
L["PPN_DEBUG"] = "|cffff0000[关注名单]|cffffffff"
L["PPN_PRINT"] = "|cffffd700[关注名单]|cffffffff"

L["PPN_NA"] = "不适用"

L["PPN_DISABLE"] = "正在禁用..."

L["PPN_MENU_TITLE"] = "Personal Player Notes"
L["PPN_MENU_SETTINGS"] = "设置选项"
L["PPN_MENU_REASONS"] = "分组分类设置"
L["PPN_MENU_LISTED_PLAYERS"] = "已关注的玩家"
L["PPN_MENU_PROFILES"] = "配置文件"
L["PPN_MENU_CHANGELOG"] = "更新日志"

L["PPN_CONFIG_VERSION"] = "版本:"
L["PPN_CONFIG_REASONS"] = "分组分类:"
L["PPN_CONFIG_LISTEDPLAYERS"] = "玩家名字:"
L["PPN_CONFIG_REFRESH"] = "正在重新加载配置..."
L["PPN_CONFIG_CHECK_OLD_DATA"] = "正在检查历史数据..."
L["PPN_CONFIG_ADDED_OLD_DATA"] = "已添加历史数据:"
L["PPN_CONFIG_DUPLICATE_DATA"] = "找到重复数据:"
L["PPN_CONFIG_MIGRATE"] =
    "ShitList插件现已更名为Personal Player Notes. 你想把原Shitlist插件的配置文件迁移至Personal Player Notes吗?"
L["PPN_CONFIG_MIGRATE_YES"] = "是"
L["PPN_CONFIG_MIGRATE_NO"] = "否"
L["PPN_CONFIG_MIGRATE_DONE"] = "Shitlist配置文件已迁移至Personal Player Notes."

L["PPN_INFO_COMMANDS_TITLE"] = "命令"
L["PPN_INFO_COMMANDS_DESC"] = "所有可用的斜杠命令"
L["PPN_INFO_COMMANDS_1"] = "|cFFD2B48C/ppn|cffffffff - Open Blizzard options."
L["PPN_INFO_COMMANDS_2"] = "|cFFD2B48C/ppno|cffffffff or |cFFD2B48C/ppnoptions|cffffffff - 更改选项."
L["PPN_INFO_COMMANDS_3"] = "|cFFD2B48C/ppnr|cffffffff or |cFFD2B48C/ppnreasons|cffffffff - 编辑分组分类."
L["PPN_INFO_COMMANDS_4"] = "|cFFD2B48C/ppnp|cffffffff or |cFFD2B48C/ppnplayers|cffffffff - 编辑玩家信息."
L["PPN_INFO_COMMANDS_5"] = "|cFFD2B48C/ppnm|cffffffff or |cFFD2B48C/ppnminimap|cffffffff - 小地图图标开关."
L["PPN_INFO_ABOUT_TITLE"] = "关于"
L["PPN_INFO_ABOUT_VERSION"] = "版本"
L["PPN_INFO_ABOUT_AUTHOR"] = "作者"
L["PPN_INFO_ABOUT_CATEGORY"] = "插件类型"
L["PPN_INFO_ABOUT_LOCALIZATION"] = "本地化"
L["PPN_INFO_ABOUT_LICENSE"] = "许可证"
L["PPN_INFO_ABOUT_WEB"] = "发布网站"

L["PPN_SETTINGS"] = "设置选项"
L["PPN_SETTINGS_TITLE"] = "关注名单 - 设置选项"
L["PPN_SETTINGS_MINIMAP"] = "小地图图标"
L["PPN_SETTINGS_MINIMAP_ICON"] = "隐藏图标"
L["PPN_SETTINGS_MINIMAP_ICON_DESC"] = "显示或隐藏小地图图标"
L["PPN_SETTINGS_MINIMAP_POS"] = "图标位置"
L["PPN_SETTINGS_MINIMAP_POS_DESC"] = "调整小地图图标位置"

L["PPN_SETTINGS_CONTEXT_MENU"] = "右键菜单"
L["PPN_SETTINGS_CONTEXT_MENU_DESC"] =
    "选择在哪些位置右键点击玩家时显示添加/编辑关注名单的菜单选项."
L["PPN_SETTINGS_CONTEXT_MENU_PARTY"] = "小队和团队成员"
L["PPN_SETTINGS_CONTEXT_MENU_PARTY_DESC"] =
    "右键点击小队或团队成员时显示菜单选项, 包括目标/焦点框体正显示小队/团队成员时."
L["PPN_SETTINGS_CONTEXT_MENU_FRIENDS"] = "好友列表"
L["PPN_SETTINGS_CONTEXT_MENU_FRIENDS_DESC"] = "右键点击你的好友列表中的条目时显示菜单选项."
L["PPN_SETTINGS_CONTEXT_MENU_CHAT"] = "聊天"
L["PPN_SETTINGS_CONTEXT_MENU_CHAT_DESC"] =
    "右键点击聊天消息中的玩家名字, 或频道/社区/公会名单中的玩家名字时显示菜单选项."

L["PPN_SETTINGS_GROUP_FINDER"] = "队伍查找器"
L["PPN_SETTINGS_LFG_NOTES"] = "显示队伍查找器备注"
L["PPN_SETTINGS_LFG_NOTES_DESC"] = "在支持的队伍查找器提示中显示已保存的分类和备注。"
L["PPN_SETTINGS_LFG_CLASS_COLORS"] = "按职业颜色显示玩家姓名"
L["PPN_SETTINGS_LFG_CLASS_COLORS_DESC"] =
    "在队伍查找器备注中使用职业颜色显示玩家姓名；无法读取职业信息时显示为白色。"

L["PPN_SETTINGS_ALERT"] = "提示音"
L["PPN_SETTINGS_ALERT_DESC"] = "配置当发现已关注的玩家时播放的提示音"
L["PPN_SETTINGS_ALERT_ENABLED"] = "启用提示音"
L["PPN_SETTINGS_ALERT_ENABLED_DESC"] =
    "勾选此选项以启用提示音功能. 当发现已关注的玩家时, 将播放配置的提示音."
L["PPN_SETTINGS_ALERT_MESSAGE"] = "提示消息"
L["PPN_SETTINGS_ALERT_MESSAGE_X"] = "水平偏移"
L["PPN_SETTINGS_ALERT_MESSAGE_X_DESC"] = "相对于默认位置的水平偏移。正值向右移动。"
L["PPN_SETTINGS_ALERT_MESSAGE_Y"] = "垂直偏移"
L["PPN_SETTINGS_ALERT_MESSAGE_Y_DESC"] = "相对于默认位置的垂直偏移。正值向上移动。"
L["PPN_SETTINGS_ALERT_MESSAGE_PREVIEW"] = "预览"
L["PPN_SETTINGS_ALERT_FLASH"] = "屏幕闪光"
L["PPN_SETTINGS_ALERT_FADE_IN"] = "淡入（秒）"
L["PPN_SETTINGS_ALERT_HOLD"] = "停留（秒）"
L["PPN_SETTINGS_ALERT_FADE_OUT"] = "淡出（秒）"
L["PPN_SETTINGS_ALERT_SESSION_ONLY"] = "每次会话仅一次"
L["PPN_SETTINGS_ALERT_SESSION_ONLY_DESC"] =
    "每个已关注的玩家在本次会话中只提示一次, 而不是每隔提示间隔秒数重复提示. 在 /reload 或切换配置文件后重置."
L["PPN_SETTINGS_ALERT_SOUNDS"] = "声音列表"
L["PPN_SETTINGS_ALERT_SOUNDS_DESC"] =
    "选择全局默认要播放的声音. 分组分类和已关注的玩家可以各自设置自己的声音来覆盖此设置."
L["PPN_SOUND_TEST"] = "试听"
L["PPN_SOUND_TEST_DESC"] = "试听此处实际会播放的声音."
L["PPN_SOUND_INHERIT"] = "使用默认"
L["PPN_SETTINGS_ALERT_DELAY"] = "提示间隔"
L["PPN_SETTINGS_ALERT_DELAY_DESC"] =
    "设置在为同一玩家播放下一个提示音之前需要等待的时间(秒). 这有助于防止在短时间内重复播放相同的提示音."

L["PPN_SETTINGS_CUSTOM"] = "自定义"

L["PPN_SETTINGS_SOUNDS"] = "声音"
L["PPN_SETTINGS_SOUNDS_DESC"] =
    "添加你自己的提示音. 将 .mp3 或 .ogg 声音文件放入本插件的 Sounds 文件夹, 重启游戏, 然后在下方输入其文件名, 即可在任意声音下拉菜单中选择它."
L["PPN_SETTINGS_SOUND_ADD"] = "添加自定义声音"
L["PPN_SETTINGS_SOUND_ADD_DESC"] =
    "输入你自行放入本插件 Sounds 文件夹内的声音文件名(需带 .mp3 或 .ogg 后缀). 确认后即可在任意声音下拉菜单中选择."
L["PPN_SETTINGS_SOUND_SELECT"] = "你的自定义声音"
L["PPN_SOUND_REMOVE_CUSTOM"] = "删除"
L["PPN_SOUND_REMOVE_CUSTOM_DESC"] =
    "从自定义声音列表中删除选中的条目. 使用该声音的提示将恢复为默认声音."

L["PPN_SETTINGS_ICONS"] = "图标"
L["PPN_SETTINGS_ICONS_DESC"] =
    "为分组分类和已关注的玩家添加你自己的图标. 将图标图片文件(.blp, .jpg/.jpeg, .png 或 .tga, 尺寸需为2的幂, 例如 32x32 或 64x64)放入本插件的 Images 文件夹, 重启游戏, 然后在下方输入其文件名, 即可在图标选择器中选择它."
L["PPN_SETTINGS_ICON_ADD"] = "添加自定义图标"
L["PPN_SETTINGS_ICON_ADD_DESC"] =
    "输入你自行放入本插件 Images 文件夹内的图标图片文件名(需带扩展名). 确认后即可在图标选择器中选择."
L["PPN_SETTINGS_ICON_SELECT"] = "你的自定义图标"
L["PPN_ICON_REMOVE_CUSTOM"] = "删除"
L["PPN_ICON_REMOVE_CUSTOM_DESC"] = "从自定义图标列表中删除选中的条目."

L["PPN_REASONS_TITLE"] = "关注名单 - 分组分类设置"
L["PPN_REASONS"] = "现有分组分类"
L["PPN_REASON"] = "添加或编辑分组分类"
L["PPN_REASON_DESCRIPTION"] = "添加,编辑或删除关注名单分组分类\n"
L["PPN_REASON_REMOVE"] = "删除分组"
L["PPN_REASON_REMOVE_CONFIRMATION"] = "您确定要删除:\n|cffffd700"
L["PPN_REASON_COLOR"] = "选择颜色(此分组在鼠标提示中的颜色)"
L["PPN_REASON_ALERT_ENABLED"] = "启用分组提示音"
L["PPN_REASON_ALERT_ENABLED_DESC"] =
    "当前分组提示音效开关. 启用后, 当发现此分组内的玩家时, 将播放配置的提示音."
L["PPN_REASON_SOUND"] = "声音"
L["PPN_REASON_SOUND_DESC"] =
    '为此分组内的所有玩家设置专属提示音, 覆盖全局声音. 保持"使用默认"则使用全局提示音.'
L["PPN_REASON_ICON"] = "图标"
L["PPN_REASON_ICON_DESC"] =
    "点击打开游戏内图标选择器. 点击其中的 无 按钮可清除图标. 当玩家未设置专属图标时, 会回退使用该分组图标."
L["PPN_DEFAULT_REASON"] = "默认"

L["PPN_LISTED_PLAYERS_TITLE"] = "关注名单 - 已关注的玩家"
L["PPN_LISTED_PLAYERS"] = "已关注的玩家"
L["PPN_LISTED_PLAYER"] = "已关注的玩家"
L["PPN_LISTED_PLAYER_REMOVE"] = "取消关注玩家"
L["PPN_LISTED_PLAYER_REMOVE_CONFIRMATION"] = "你确定要从关注名单里删除:\n|cffffd700"
L["PPN_LISTED_PLAYER_NAME"] = "玩家名称"
L["PPN_LISTED_PLAYER_REALM"] = "所在服务器"
L["PPN_LISTED_PLAYER_FIRST_NAME"] = "名字"
L["PPN_LISTED_PLAYER_LAST_NAME"] = "姓氏"
L["PPN_LISTED_PLAYER_REASON"] = "分组分类"
L["PPN_LISTED_PLAYER_DESCRIPTION"] = "附加描述"
L["PPN_LISTED_PLAYER_COLOR"] = "文字颜色(此附加描述在鼠标提示中的颜色)"
L["PPN_LISTED_PLAYER_ALERT_ENABLED"] = "启用玩家提示音"
L["PPN_LISTED_PLAYER_ALERT_ENABLED_DESC"] =
    "为该玩家启用或禁用提示音, 与该玩家所在分组分类的提示音开关相互独立. 只要其中一个已启用, 该玩家就会触发提示音, 且玩家自身的设置优先."
L["PPN_LISTED_PLAYER_CENTER_INHERIT"] = "使用全局设置"
L["PPN_LISTED_PLAYER_CENTER_ON"] = "开启"
L["PPN_LISTED_PLAYER_CENTER_OFF"] = "关闭"
L["PPN_LISTED_PLAYER_SOUND"] = "声音"
L["PPN_LISTED_PLAYER_SOUND_DESC"] =
    '为该玩家设置专属提示音, 覆盖分组分类(或全局)的声音, 优先级最高. 保持"使用默认"则不覆盖.'
L["PPN_LISTED_PLAYER_ICON"] = "图标"
L["PPN_LISTED_PLAYER_ICON_DESC"] = "点击打开游戏内图标选择器. 点击其中的 无 按钮可清除图标."
L["PPN_LISTED_PLAYERS_EXAMPLE_NAME"] = "变异骷髅"
L["PPN_LISTED_PLAYERS_EXAMPLE_REALM"] = "灰烬使者"
L["PPN_LISTED_PLAYERS_EXAMPLE_DESC"] = "关注名单汉化先行者!RESPECT!"

L["PPN_POPUP_ADD"] = "添加到关注名单"
L["PPN_POPUP_EDIT"] = "编辑关注信息"
L["PPN_POPUP_NEW_ADDED"] = "已成功添加到关注名单"
L["PPN_ICON_PICKER_TITLE"] = "选择图标"
L["PPN_ICON_PICKER_NONE"] = "无"

L["PPN_MINIMAP_TOOLTIP_TITLE"] = "关注名单"
L["PPN_MINIMAP_TOOLTIP_RIGHT_CLICK"] = "|cFFD2B48C 右键点击|cff00ff00 打开插件选项."
L["PPN_MINIMAP_TOOLTIP_LEFT_CLICK"] = "|cFFD2B48C 左键点击|cff00ff00 打开全局设置."
L["PPN_MINIMAP_TOOLTIP_SHIFT_LEFT_CLICK"] = "|cFFD2B48C SHIFT+左键点击|cff00ff00 管理分组分类."
L["PPN_MINIMAP_TOOLTIP_CTRL_LEFT_CLICK"] = "|cFFD2B48C CTRL+左键点击|cff00ff00 查看已关注的玩家."

L["PPN_SETTINGS_TOOLTIP_TEXT"] = "鼠标提示文本"
L["PPN_SETTINGS_LFG_PLAYER_NAME_FONT"] = "队伍查找器玩家姓名字体"
L["PPN_SETTINGS_LFG_PLAYER_NAME_SIZE"] = "队伍查找器玩家姓名字号"
L["PPN_SETTINGS_LFG_REASON_FONT"] = "队伍查找器分类字体"
L["PPN_SETTINGS_LFG_REASON_SIZE"] = "队伍查找器分类字号"
L["PPN_SETTINGS_LFG_DESCRIPTION_FONT"] = "队伍查找器描述字体"
L["PPN_SETTINGS_LFG_DESCRIPTION_SIZE"] = "队伍查找器描述字号"
L["PPN_SETTINGS_TOOLTIP_REASON_FONT"] = "鼠标提示分类字体"
L["PPN_SETTINGS_TOOLTIP_REASON_SIZE"] = "鼠标提示分类字号"
L["PPN_SETTINGS_TOOLTIP_DESCRIPTION_FONT"] = "鼠标提示描述字体"
L["PPN_SETTINGS_TOOLTIP_DESCRIPTION_SIZE"] = "鼠标提示描述字号"
L["PPN_SETTINGS_FONT_SIZE_DESC"] = "初始显示默认提示框文字字号。更改后将使用固定字号。"
L["PPN_FONT_INHERIT"] = "继承现有字体"
L["PPN_FONT_FRIZ"] = "Friz Quadrata"
L["PPN_FONT_INTER"] = "Inter Black"
L["PPN_FONT_MORPHEUS"] = "Morpheus"
L["PPN_FONT_NIMROD"] = "Nimrod MT"
L["PPN_FONT_SKURRI"] = "Skurri"
L["PPN_FONT_ARIAL"] = "Arial Narrow"
L["PPN_SETTINGS_FONTS"] = "字体"
L["PPN_SETTINGS_FONTS_DESC"] =
    "添加你自己的字体. 将 .ttf 或 .otf 字体文件放入本插件的 Fonts 文件夹, 重启游戏, 然后在下方输入其文件名, 即可在任意字体下拉菜单中选择它."
L["PPN_SETTINGS_FONT_ADD"] = "添加自定义字体"
L["PPN_SETTINGS_FONT_ADD_DESC"] =
    "输入你自行放入本插件 Fonts 文件夹内的字体文件名(需带 .ttf 或 .otf 后缀). 确认后即可在任意字体下拉菜单中选择."
L["PPN_SETTINGS_FONT_SELECT"] = "你的自定义字体"
L["PPN_FONT_REMOVE_CUSTOM"] = "删除"
L["PPN_FONT_REMOVE_CUSTOM_DESC"] =
    "从自定义字体列表中删除选中的条目. 使用该字体的文字将恢复为现有字体."
L["PPN_FONT_INVALID_NAME"] = "请只输入 .ttf 或 .otf 字体的文件名."
L["PPN_FONT_NOT_LOADED"] =
    "无法加载字体 %s. 请确认该文件位于本插件的 Fonts 文件夹内, 然后重启游戏."
