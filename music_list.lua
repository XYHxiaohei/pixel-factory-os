-- ============================================================
-- Pixel Music 云端歌单 (music_list.lua)
-- 只放歌名、可选文件夹名(folder)和 .dfpwm 直链（例如 catbox.moe），纯文本仅几百字节！
-- 在 cc.lua 的 PLAYLIST_URL 填入本文件的 GitHub Raw 直链后：
--   每次开机或在点唱机屏幕点「刷新 / Scan」都会自动同步最新歌单，
--   所有歌曲直接在线流式播放，0 字节不占服务器电脑硬盘！
-- ============================================================

return {
    -- 按下面格式一行加一首（去掉开头的 -- 注释即可生效；不写 folder 自动归入「默认」）：
    -- { name = "Last4ever", folder = "深夜收尾", url = "https://files.catbox.moe/xxxxxx.dfpwm" },
    -- { name = "晴天",      folder = "华语",     url = "https://files.catbox.moe/yyyyyy.dfpwm" },
    -- { name = "打上花火",  folder = "日语",     url = "https://files.catbox.moe/zzzzzz.dfpwm" },
}
