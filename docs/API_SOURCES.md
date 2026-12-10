# 原版同源接口（从 APK 反编译提取，jadx 全量 25,693 个类）

| 工具 | 原版接口 | 现在 |
|---|---|---|
| 4K 壁纸 / 壁纸搜索 / 壁纸详情 | https://api.yujn.cn/api/4k.php（13 个分类，type=json&id=） | 已接，分类可切 |
| 8K 壁纸 | https://api.yujn.cn/api/8kbz.php?type=json | 已接 |
| Cosplay / 二次元 | https://api.yujn.cn/api/cosplay.php?type=json | 已接（多图专辑） |
| 黑丝图 | http://api.yujn.cn/api/heisi.php?type=json | 已接 |
| 樱花图集 / 头像 | https://api.yujn.cn/api/sjtp.php?type=json | 已接 |
| 自拍 | http://api.yujn.cn/api/hlx_zipai.php?type=json | 已接（原来标 iOS 不支持） |
| 随机美女 / 随机图 | http://service.picasso.adesk.com/v1/vertical/vertical | 已接 |
| 火车票 | https://api.yujn.cn/api/hc.php | 已接（实时车次/票价/余票） |
| 公众号文章解析 | https://api.yujn.cn/api/weixin.php?url= | 已接 |
| 音乐搜索 / 网易云解析 / 汽水解 | http://listen.53at.com/audio/audio.json | 已接（原版音乐库，可播放） |
| 堆糖图集 | https://www.duitang.com/napi/blog/list/by_search/ | 已接 |
| 必应壁纸 | https://cn.bing.com（HPImageArchive） | 已接 |
| 天气 | https://ssql68r.fangdongtan.cn（带 sign，未还原）→ 改用 open-meteo | 等效 |
| 金价 | /api/goldprice/（base 待定位） | 仍走搜索 |
| IP 归属地 | /api/ip/high/（base 待定位）→ 改用 ip-api | 等效 |

反编译产物：D:\A\work\jadx_out（25,693 个 .java），接口层在 com/shixin/simple/api。
