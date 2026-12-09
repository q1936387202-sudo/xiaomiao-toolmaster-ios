/// 接口清单：全部从原版 APK（com.xiaomiao.toolmaster）dex 字符串表中提取。
/// 提取命令见 tools/extract/README.md，原始清单见 docs/endpoints.json。
class Ep {
  // 网盘 / 资源聚合（8yy 系列，原版 DiskSearch、Zhuyunso、PanMaster 使用）
  static const diskSearchIndex = 'http://8yy.app/api/disk_search/disk_search.js';
  static const diskSearchMeta = 'http://metacube.8yy.app/api.json';
  static const magnetApi = 'http://www.8yy.app/superso-magnetic/api/';
  static const magnetVerify = 'https://api-magnet.1fooai.com/api/v1/verify/magnetic?appname=all_inclusive';
  static const panMaster = 'https://8yy.app/zy-king/xiaomiao.php';
  static const vpanSearch = 'http://www.vpansou.com/query?wd=';
  static const zhuyunso = 'http://newapi.if4.ttyt.cc/json/search?keywords=';
  static const huluxiaGame = 'http://search.huluxia.com/game/search/ANDROID/4.1.5';

  // 音乐
  static const musicApi = 'http://api-music.1fooai.com/api/musicApi.php?app=';
  static const kuwoLrc = 'http://m.kuwo.cn/newh5/singles/songinfoandlrc?musicId=';

  // 壁纸 / 图片
  static const wallpaperSearch = 'http://so.picasso.adesk.com/v1/search/wallpaper/resource/';
  static const wallpaperCategory = 'http://service.videowp.adesk.com/v1/aibizhi/category?adult=false&first=1';
  static const liveWallpaper = 'http://wallpaper.soutushenqi.com/api/v2/liveWp/list';
  static const zhhainiaoWallpaper = 'https://mobile-wallpaper-api.zhhainiao.com';
  static const duitangSearch = 'http://www.duitang.com/napi/blog/list/by_search/?include_fields=album&kw=';
  static const huabanSearch = 'http://api.huaban.com/search?q=';

  // 视频解析 / 工具
  static const videoParseMore = 'http://company.1foo.com/index.php?r=video/parseMore&paging=';
  static const magnetToList = 'http://company.1foo.com/index.php?r=xl/magnet2List&hash=';
  static const file2Url = 'http://company.1foo.com/index.php?r=xl/file2Url&hash=';
  static const shortVideoParse = 'http://company.1foo.com/index.php?r=video/parse';
  static const idPhoto = 'https://ai-toolkit-web.8yy.app/api/idphoto';
  static const idPhotoDocs = 'https://ai-toolkit-web.8yy.app/api/idphoto/docs';
  static const imageEnhance = 'https://aip.baidubce.com/rest/2.0/image-process/v1/image_definition_enhance?access_token=';

  // AI 助手
  static const aiAgent = 'http://api.1foo.com/ai_agent/api.php';
  static const aiAgentSearch = 'http://api.1foo.com/ai_agent/search.php';
  static const aiAgentDetail = 'http://api.1foo.com/ai_agent/details.php';

  // 资讯 / 生活
  static const tianapi = 'https://apis.tianapi.com';
  static const dailyQuote = 'http://api.yujn.cn/api/ren.php?type=text&name=';
}
