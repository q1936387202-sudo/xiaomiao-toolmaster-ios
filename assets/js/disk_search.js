/**
 * 网盘聚合搜索脚本
 *
 * 由客户端 RhinoSearchEngine 加载并在本地执行，通过 api.httpGet / api.httpPost / api.httpRequest
 * 发起真实网络请求，搜索逻辑更新只需替换服务器上的本文件，无需发版。
 *
 * 客户端调用约定：
 *   search(keyword, page, channel)  → JSON 数组字符串
 *   getLink(rid)                    → JSON 字符串 {status, real_url}
 *
 * channel 取值：
 *   all | maoli | xueba | xiongdi | xiaobaipan | up1 | up2 | hulu | vxat | qianfan
 *
 * 每条结果结构：
 *   { title, url, time, info, sourceButton, type }
 *   type: 0=直链  1=详情页(需调 getLink)
 */

// ==================== 工具函数 ====================

/**
 * 从 HTML 中提取第一个 start~end 之间的文本
 */
function getBetween(html, start, end) {
    var s = html.indexOf(start);
    if (s === -1) return '';
    s += start.length;
    var e = html.indexOf(end, s);
    if (e === -1) return '';
    return html.substring(s, e);
}

/**
 * 从 HTML 中提取所有 start~end 之间的文本，返回数组
 */
function getBetweenAll(html, start, end) {
    var result = [];
    var offset = 0;
    while (true) {
        var s = html.indexOf(start, offset);
        if (s === -1) break;
        s += start.length;
        var e = html.indexOf(end, s);
        if (e === -1) break;
        result.push(html.substring(s, e));
        offset = e + end.length;
    }
    return result;
}

/**
 * 去除 HTML 标签
 */
function delHtmlTags(str) {
    return str.replace(/<[^>]+>/g, '').replace(/\s+/g, ' ').trim();
}

/**
 * 千帆搜索激活码
 */
var QF_CODE = '659247';

/**
 * 黑名单词过滤（猫狸/UP云搜用）
 */
var UP_BLACKLIST = ['莆田', 'gpt', 'GPT', '<strong>', '万象'];
function isBlocked(title) {
    for (var i = 0; i < UP_BLACKLIST.length; i++) {
        if (title.indexOf(UP_BLACKLIST[i]) !== -1) return true;
    }
    return false;
}

/**
 * 构建单条结果对象
 * @param {string} title
 * @param {string} url
 * @param {string} time
 * @param {string} sourceButton  显示在按钮上的来源名称
 * @param {string} info          简介/大小等附加信息
 * @param {number} type          0=直链  1=详情页
 */
function makeItem(title, url, time, sourceButton, info, type) {
    return {
        title: title || '',
        url: url || '',
        time: time || '',
        info: info || '',
        sourceButton: sourceButton || '',
        type: type || 0
    };
}

// ==================== 各搜索源 ====================

/**
 * 猫狸云盘  hunhepan.com
 * type = 0（直链）
 */
function searchMaoli(keyword, page) {
    var result = [];
    try {
        var body = api.httpPost(
            'https://hunhepan.com/open/search/disk',
            JSON.stringify({ q: keyword, page: page, size: 10, time: 'year', type: '', exact: true }),
            'application/json; charset=UTF-8'
        );
        if (!body) return result;
        var json = JSON.parse(body);
        var list = (json.data && json.data.list) ? json.data.list : [];
        for (var i = 0; i < list.length; i++) {
            var item = list[i];
            var diskUrl = item.link || '';
            var title   = item.disk_name || '';
            var time    = '分享日期:' + (item.shared_time || '');
            if (isBlocked(title)) continue;
            result.push(makeItem(delHtmlTags(title), diskUrl, time, '猫狸云盘', '', 0));
        }
    } catch (e) {
        api.log('searchMaoli error: ' + e);
    }
    return result;
}

/**
 * 学霸盘  xuebapan.com
 * type = 1（需调 getLink 获取真实链接）
 */
function searchXueba(keyword, page) {
    var result = [];
    try {
        var url  = 'https://www.xuebapan.com/s/' + api.urlEncode(keyword) + '-' + page + '.html';
        // ===== DEBUG：改用 httpRequest 拿到完整响应（含 HTTP 状态码） =====
        var resp = api.httpRequest({ url: url, method: 'GET',
            headers: { 'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36' }
        });
        var respObj = JSON.parse(resp);
        api.log('searchXueba HTTP code=' + respObj.code + ' body前300=' + (respObj.body || '').substring(0, 300));
        var body = respObj.body || '';
        // ===== END DEBUG =====
        if (!body) return result;
        var wrap  = getBetween(body, '<div class="result-wrap">', '<div class="pager-wrap">');
        api.log('searchXueba wrap前200=' + wrap.substring(0, 200));
        var items = getBetweenAll(wrap, '<div class="resource-item-wrap valid">', '</div></div></div>');
        for (var i = 0; i < items.length; i++) {
            var data  = items[i];
            var time  = '分享日期:' + getBetween(data, '<p class="time">', '</p>');
            var all   = getBetween(data, '<a class="valid"', '</h3>');
            var href  = getBetween(all, 'href="', '"');
            var title = delHtmlTags(getBetween(data, '>', '</a>'));
            var diskUrl = 'https://www.xuebapan.com' + href;
            result.push(makeItem(title, diskUrl, time, '学霸盘', '', 1));
        }
    } catch (e) {
        api.log('searchXueba error: ' + e);
    }
    return result;
}

/**
 * 兄弟盘  xiongdipan.com
 * type = 1（详情页 /s/{hash}，需调 getLink 获取提取码）
 *
 * 搜索 URL: /search?page={page}&k={keyword}&s={sort}&t={type}
 *   s: 0=默认排序 1=时间排序 2=完全匹配
 *   t: -1=全部 1=视频 2=音乐 3=图片 4=文档 5=压缩包 6=其他 7=文件夹
 *
 * 反爬机制：首次请求返回 JS 挑战页，需要：
 *   1. 提取 start_load("token") 中的 hex token
 *   2. AES-CBC 加密 token（key=IV="1234567812345678"，PKCS7 填充）
 *   3. 设置 cookie ck_ml_sea_=<密文hex>
 *   4. 带着 cookie 重新请求原始 URL
 */
function searchXiongdi(keyword, page) {
    var result = [];
    try {
        var searchPath = '/search?page=' + page + '&k=' + api.urlEncode(keyword) + '&s=0&t=-1';
        var url = 'https://xiongdipan.com' + searchPath;
        api.log('searchXiongdi: url=' + url);

        // 1. 首次请求（可能返回 JS 挑战页）
        var UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
        var resp = api.httpRequest({
            url: url,
            method: 'GET',
            headers: { 'User-Agent': UA, 'Referer': 'https://xiongdipan.com/' }
        });
        var respObj = JSON.parse(resp);
        var body = respObj.body || '';
        api.log('searchXiongdi: HTTP code=' + respObj.code + ', bodyLen=' + body.length + ', 前200=' + body.substring(0, 200));

        // 2. 检测是否为 JS 挑战页（包含 start_load 调用）
        var tokenMatch = body.match(/start_load\("([0-9a-f]+)"\)/);
        if (tokenMatch) {
            api.log('searchXiongdi: 检测到 JS 挑战页，开始绕过');
            var token = tokenMatch[1];

            // AES-CBC 加密（通过 Rhino 调用 Java javax.crypto）
            var keyStr = '1234567812345678';
            var keyBytes = new java.lang.String(keyStr).getBytes('UTF-8');
            var secretKey = new javax.crypto.spec.SecretKeySpec(keyBytes, 'AES');
            var ivSpec = new javax.crypto.spec.IvParameterSpec(keyBytes);
            var cipher = javax.crypto.Cipher.getInstance('AES/CBC/PKCS5Padding');
            cipher.init(javax.crypto.Cipher.ENCRYPT_MODE, secretKey, ivSpec);
            var plainBytes = new java.lang.String(token).getBytes('UTF-8');
            var encrypted = cipher.doFinal(plainBytes);

            // 转 hex
            var hex = '';
            for (var j = 0; j < encrypted.length; j++) {
                var b = encrypted[j] & 0xff;
                hex += ('0' + java.lang.Integer.toHexString(b)).slice(-2);
            }

            var cookieVal = 'ck_ml_sea_=' + hex;
            api.log('searchXiongdi: cookie 已生成, len=' + hex.length);

            // 3. 带着 cookie 重新请求
            resp = api.httpRequest({
                url: url,
                method: 'GET',
                headers: {
                    'User-Agent': UA,
                    'Referer': 'https://xiongdipan.com/',
                    'Cookie': cookieVal
                }
            });
            respObj = JSON.parse(resp);
            body = respObj.body || '';
            api.log('searchXiongdi: 二次请求 HTTP code=' + respObj.code + ', bodyLen=' + body.length);
        }

        if (!body) {
            api.log('searchXiongdi: 响应为空');
            return result;
        }

        // 4. 解析搜索结果
        var items = getBetweenAll(body, '<a href="/s/', '</a>');
        api.log('searchXiongdi: <a> 片段数=' + items.length);

        for (var i = 0; i < items.length; i++) {
            var seg = items[i];
            // 提取 hash（到第一个引号）
            var hashEnd = seg.indexOf('"');
            if (hashEnd === -1) continue;
            var hash = seg.substring(0, hashEnd);
            if (!hash || hash.indexOf('/') !== -1) continue;

            // 提取标题（正则直接匹配 content-title div 内的纯文本）
            var titleMatch = seg.match(/content-title[^>]*>([\s\S]*?)<\/div>/);
            var title = titleMatch ? delHtmlTags(titleMatch[1]).trim() : '';
            if (!title) continue;

            // 提取底部信息（时间、格式、大小）
            var bottomRaw = getBetween(seg, 'van-card__bottom', '</div>');
            var time = '';
            var info = '';
            var timeMatch = bottomRaw.match(/时间:\s*([\d-]+)/);
            if (timeMatch) {
                time = '分享日期:' + timeMatch[1];
            } else {
                // 解析不到时间时用今天的日期
                var now = new Date();
                var mm = ('0' + (now.getMonth() + 1)).slice(-2);
                var dd = ('0' + now.getDate()).slice(-2);
                time = '分享日期:' + now.getFullYear() + '-' + mm + '-' + dd;
            }
            var sizeMatch = bottomRaw.match(/大小:\s*([^\s<]+)/);
            var formatMatch = bottomRaw.match(/格式:\s*<b>([^<]+)<\/b>/);
            if (formatMatch) info = formatMatch[1];
            if (sizeMatch) info = (info ? info + ' ' : '') + sizeMatch[1];

            var diskUrl = 'https://xiongdipan.com/s/' + hash;
            result.push(makeItem(title, diskUrl, time, '兄弟盘', info, 1));
        }
        api.log('searchXiongdi: 解析完成, 共 ' + result.length + ' 条结果');
    } catch (e) {
        api.log('searchXiongdi error: ' + e);
    }
    return result;
}

/**
 * 千帆搜索  pan.qianfan.app
 * type = 0（直链，/share/{id} 跳转到实际网盘）
 *
 * 搜索 URL: /search/?q={keyword}&page={page}&pan=all&type=all
 *   pan: all(聚合) aliyundrive baidu quark lanzou cloud189 xunlei
 *   type: all folder video audio image document software archive other
 *
 * 需要激活 cookie: code=659247
 *
 * HTML 结构：
 *   <div class="search-item">
 *     <a href="/share/{id}" target="_blank">
 *       <h2 class="search-title"><img ...>标题</h2>
 *     </a>
 *     <div class="search-des"><p>描述...</p></div>
 *     <div class="search-note">
 *       <div class="search-file-size">文件大小: 88.43 GB</div>
 *       <div class="search-file-num">数量: 26</div>
 *       <div class="search-creator">分享者</div>
 *     </div>
 *   </div>
 */
function searchQianfan(keyword, page) {
    var result = [];
    try {
        var url = 'https://pan.qianfan.app/search/?q=' + api.urlEncode(keyword) + '&page=' + page + '&pan=all&type=all';
        api.log('searchQianfan: url=' + url);
        var UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
        var resp = api.httpRequest({
            url: url,
            method: 'GET',
            headers: {
                'User-Agent': UA,
                'Referer': 'https://pan.qianfan.app/',
                'Cookie': 'code=' + QF_CODE
            }
        });
        var respObj = JSON.parse(resp);
        var body = respObj.body || '';
        api.log('searchQianfan: HTTP code=' + respObj.code + ', bodyLen=' + body.length);
        if (!body) {
            api.log('searchQianfan: 响应为空');
            return result;
        }

        // 检查是否被重定向到激活页
        if (body.indexOf('立即激活') !== -1) {
            api.log('searchQianfan: 激活码已失效');
            return result;
        }

        // 按 <div class="search-item"> 拆分
        var rawItems = body.split('<div class="search-item">');
        api.log('searchQianfan: 候选片段数=' + (rawItems.length - 1));

        for (var i = 1; i < rawItems.length; i++) {
            var seg = rawItems[i];

            // 提取链接 /share/xxx
            var shareId = getBetween(seg, 'href="/share/', '"');
            if (!shareId) continue;

            // 提取标题（<h2 class="search-title"> 中的文本，去掉 img 标签）
            var titleMatch = seg.match(/search-title[^>]*>([\s\S]*?)<\/h2>/);
            var title = titleMatch ? delHtmlTags(titleMatch[1]).trim() : '';
            if (!title) continue;
            // 截断过长标题
            if (title.length > 80) title = title.substring(0, 80) + '...';

            // 提取文件大小
            var fileSize = getBetween(seg, 'search-file-size">', '</div>');
            fileSize = fileSize.replace('文件大小:', '').trim();

            // 提取文件数量
            var fileNum = getBetween(seg, 'search-file-num">', '</div>');
            fileNum = fileNum.replace('数量:', '').trim();

            // 提取分享者
            var creator = '';
            var creatorMatch = seg.match(/search-creator[^>]*>([\s\S]*?)<\/div>/);
            if (creatorMatch) creator = delHtmlTags(creatorMatch[1]).trim();

            var diskUrl = 'https://pan.qianfan.app/share/' + shareId;
            var time = fileSize ? '大小:' + fileSize : '';
            var info = creator || '';
            if (fileNum) info = (info ? ' ' : '') + fileNum + '个文件';

            result.push(makeItem(title, diskUrl, time, '千帆搜索', info, 1));
        }
        api.log('searchQianfan: 解析完成, 共 ' + result.length + ' 条结果');
    } catch (e) {
        api.log('searchQianfan error: ' + e);
    }
    return result;
}

/**
 * 小白盘  xiaobaipan.com
 * type = 0
 */
function searchXiaobaipan(keyword, page) {
    var result = [];
    try {
        var url  = 'http://www.xiaobaipan.com/search-' + api.urlEncode(keyword) + '-' + page + '.html';
        var body = api.httpGet(url);
        if (!body) return result;
        var items = getBetweenAll(body, '<h4 class="job-title" >', '</h4>');
        var time  = '分享日期:' + new Date().toISOString().slice(0, 10);
        for (var i = 0; i < items.length; i++) {
            var data  = items[i];
            var href  = getBetween(data, 'href="', '"');
            var title = delHtmlTags(getBetween(data, 'html">', '<').replace("'color:red;'", ''));
            var diskUrl = 'http://www.xiaobaipan.com' + href;
            result.push(makeItem(title, diskUrl, time, '小白盘', '', 0));
        }
    } catch (e) {
        api.log('searchXiaobaipan error: ' + e);
    }
    return result;
}

/**
 * UP云搜1  upyunso.com
 * 原始接口返回 base64 编码的 JSON
 * type = 0
 */
function searchUp1(keyword, page) {
    var result = [];
    try {
        var url = 'https://www.upyunso.com/search?keyword=' + api.urlEncode(keyword) + '&page=' + page;
        var body = api.httpRequest({
            url: url,
            method: 'GET',
            headers: { 'Referer': 'https://www.upyunso.com/' }
        });
        body = JSON.parse(body).body || '';
        if (!body) return result;
        var decoded = api.base64Decode(body.trim());
        if (!decoded) decoded = body;
        var json  = JSON.parse(decoded);
        var items = (json.result && json.result.items) ? json.result.items : [];
        for (var i = 0; i < items.length; i++) {
            var item  = items[i];
            var title = (item.title || '').replace(/<em>/g, '').replace(/<\/em>/g, '');
            if (isBlocked(title)) continue;
            result.push(makeItem(title, item.page_url || '', item.insert_time || '', 'UP云搜1', '', 0));
        }
    } catch (e) {
        api.log('searchUp1 error: ' + e);
    }
    return result;
}

/**
 * UP云搜2  upyunso2.com
 * type = 0
 */
function searchUp2(keyword, page) {
    var result = [];
    try {
        var url = 'https://www.upyunso2.com/search?keyword=' + api.urlEncode(keyword) + '&page=' + page;
        var body = api.httpRequest({
            url: url,
            method: 'GET',
            headers: { 'Referer': 'https://www.upyunso.com/' }
        });
        body = JSON.parse(body).body || '';
        if (!body) return result;
        var decoded = api.base64Decode(body.trim());
        if (!decoded) decoded = body;
        var json  = JSON.parse(decoded);
        var items = (json.result && json.result.items) ? json.result.items : [];
        for (var i = 0; i < items.length; i++) {
            var item  = items[i];
            var title = (item.title || '').replace(/<em>/g, '').replace(/<\/em>/g, '');
            if (isBlocked(title)) continue;
            result.push(makeItem(title, item.page_url || '', item.insert_time || '', 'UP云搜2', '', 0));
        }
    } catch (e) {
        api.log('searchUp2 error: ' + e);
    }
    return result;
}

/**
 * 蓝奏云（葫芦）
 * type = 0
 */
function searchHulu(keyword, page) {
    var result = [];
    try {
        var url  = 'https://www.lanzuoapp.com/api/search?page=' + page + '&keyword=' + api.urlEncode(keyword);
        var body = api.httpPost(url, '', 'application/x-www-form-urlencoded');
        if (!body) return result;
        var json     = JSON.parse(body);
        var gameapps = json.gameapps || [];
        for (var i = 0; i < gameapps.length; i++) {
            var item   = gameapps[i];
            var title  = (item.apptitle || '').replace(/破解/g, '绿色');
            var info   = (item.appdesc  || '').replace(/破解/g, '绿色').substring(0, 10);
            var diskUrl = (item.localurl && item.localurl.url) ? item.localurl.url : '';
            result.push(makeItem(title, diskUrl, info, '蓝奏云3', item.applogo || '', 0));
        }
    } catch (e) {
        api.log('searchHulu error: ' + e);
    }
    return result;
}

/**
 * 蓝奏云2（vxat.com）
 * type = 0
 */
function searchVxat(keyword, page) {
    var result = [];
    try {
        var url  = 'https://www.vxat.com/?page=' + page + '&s=' + api.urlEncode(keyword);
        var body = api.httpPost(url, '', 'application/x-www-form-urlencoded');
        if (!body) return result;
        var body1 = getBetween(body, '<div data-async="append">', 'data-async-link>加载更多</a>');
        var items = getBetweenAll(body1, '<div class="post-img">', '</span> </footer>');
        for (var i = 0; i < items.length; i++) {
            var data   = items[i];
            var title  = getBetween(data, 'title="', '"').replace(/破解/g, '绿色');
            var image  = getBetween(data, '<img src="', '"');
            var info   = getBetween(data, '<p class="post-text">', '</p>').replace(/破解/g, '绿色');
            var diskUrl = getBetween(data, 'href="', '"');
            result.push(makeItem(title, diskUrl, info, '蓝奏云2', image, 0));
        }
    } catch (e) {
        api.log('searchVxat error: ' + e);
    }
    return result;
}

// ==================== 学霸盘详情页解析 ====================

/**
 * 获取学霸盘详情页真实链接和提取码
 * 对应 Java: getXueBaDetails
 * @param {string} detailUrl  学霸盘详情页 URL
 * @return {object} { status, real_url, extraction_code }
 */
function getXuebaDetail(detailUrl) {
    try {
        var body = String(api.httpGet(detailUrl) || '');
        if (!body) return { status: 'error', real_url: '', extraction_code: '', message: '请求失败' };
        var extraction = String(getBetween(body, '<span id="pwd">', '</span>'));
        var btnHtml    = String(getBetween(body, '<a class="button1"', '</a>'));
        var href       = String(getBetween(btnHtml, ' href="', '"'));
        var realUrl    = 'https://www.xuebapan.com' + href;
        // 不要把 body 放进返回对象，只返回必要字段（纯 JS 原始类型）
        return {
            status: 'success',
            real_url: realUrl,
            extraction_code: extraction
        };
    } catch (e) {
        api.log('getXuebaDetail error: ' + e);
        return { status: 'error', real_url: '', extraction_code: '', message: String(e) };
    }
}

// ==================== 兄弟盘详情页解析 ====================

/**
 * 获取兄弟盘下载链接和提取码
 *
 * 兄弟盘详情页 /s/{hash} 的 HTML 中包含：
 *   - 标题、类型、分享时间
 *   - 密码（提取码）：<van-cell title="密码"><b style="color: red">xxxx</b></van-cell>
 *   - 下载按钮触发 window.open("/cv/{hash}")
 *
 * 下载流程：
 *   /cv/{hash} 端点在真实浏览器中会 302 重定向到实际网盘链接（百度网盘等）。
 *   该端点验证浏览器指纹（_bid cookie 由 FingerprintJS 生成），在机器人环境中会被拦截。
 *   但在用户真实手机浏览器中可以正常工作，因此直接返回 /cv/{hash} URL 交由浏览器打开。
 *
 * @param {string} detailUrl  兄弟盘详情页 URL（https://xiongdipan.com/s/{hash}）
 * @return {object} { status, real_url, extraction_code }
 */
function getXiongdiDetail(detailUrl) {
    var XD_UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
    try {
        api.log('getXiongdiDetail: url=' + detailUrl);

        // 提取 hash 用于生成 ck_ml_sea_ cookie
        var hashMatch = detailUrl.match(/\/s\/([A-Za-z0-9]+)$/);
        var hash = hashMatch ? hashMatch[1] : '';

        // 1. 先请求搜索页解决 JS 挑战（获取 ck_ml_sea_ cookie）
        var ckCookie = '';
        var searchResp = api.httpRequest({
            url: 'https://xiongdipan.com/search?page=1&k=test&s=0&t=-1',
            method: 'GET',
            headers: { 'User-Agent': XD_UA, 'Referer': 'https://xiongdipan.com/' }
        });
        var searchObj = JSON.parse(searchResp);
        var searchBody = searchObj.body || '';

        var tokenMatch = searchBody.match(/start_load\("([0-9a-f]+)"\)/);
        if (tokenMatch) {
            var token = tokenMatch[1];
            var keyStr = '1234567812345678';
            var keyBytes = new java.lang.String(keyStr).getBytes('UTF-8');
            var secretKey = new javax.crypto.spec.SecretKeySpec(keyBytes, 'AES');
            var ivSpec = new javax.crypto.spec.IvParameterSpec(keyBytes);
            var cipher = javax.crypto.Cipher.getInstance('AES/CBC/PKCS5Padding');
            cipher.init(javax.crypto.Cipher.ENCRYPT_MODE, secretKey, ivSpec);
            var plainBytes = new java.lang.String(token).getBytes('UTF-8');
            var encrypted = cipher.doFinal(plainBytes);
            var hex = '';
            for (var j = 0; j < encrypted.length; j++) {
                var b = encrypted[j] & 0xff;
                hex += ('0' + java.lang.Integer.toHexString(b)).slice(-2);
            }
            ckCookie = 'ck_ml_sea_=' + hex;
        }

        // 2. 带 cookie 请求详情页
        var headers = { 'User-Agent': XD_UA, 'Referer': 'https://xiongdipan.com/' };
        if (ckCookie) headers['Cookie'] = ckCookie;

        var resp = api.httpRequest({
            url: detailUrl,
            method: 'GET',
            headers: headers
        });
        var respObj = JSON.parse(resp);
        var body = respObj.body || '';
        if (!body) return { status: 'error', real_url: '', message: '详情页请求失败' };

        // 3. 提取提取码（密码字段）
        // 格式：<van-cell title="密码"><b style="color: red">xxxx</b></van-cell>
        // 或：<b style="color: red;">xxxx</b>
        var codeMatch = body.match(/title="密码"[^>]*>[\s\S]*?<b[^>]*>([\s\S]*?)<\/b>/);
        var extractionCode = codeMatch ? String(codeMatch[1].trim()) : '';

        // 4. 提取标题
        var titleMatch = body.match(/<h3[^>]*>([\s\S]*?)<\/h3>/);
        var title = titleMatch ? String(titleMatch[1].trim()) : '';

        api.log('getXiongdiDetail: code=' + extractionCode + ', title=' + title);

        // 5. 提取分享时间
        var timeMatch = body.match(/分享时间[\s\S]*?>([\d-]+)</);
        var time = timeMatch ? String(timeMatch[1].trim()) : '';

        // 返回 /cv/{hash} 下载链接，浏览器打开后会 302 重定向到真实网盘 URL
        // 在用户真实手机浏览器中指纹验证可以通过，extraction_code 由客户端展示
        var cvUrl = 'https://xiongdipan.com/cv/' + hash;
        api.log('getXiongdiDetail: cvUrl=' + cvUrl);

        return {
            status: 'success',
            real_url: cvUrl,
            extraction_code: extractionCode,
            title: title,
            time: time
        };
    } catch (e) {
        api.log('getXiongdiDetail error: ' + e);
        return { status: 'error', real_url: '', extraction_code: '', message: String(e) };
    }
}

// ==================== 主入口（客户端调用） ====================

/**
 * 搜索主函数
 * @param {string} keyword  关键词
 * @param {number} page     页码
 * @param {string} channel  来源：all | maoli | xueba | xiongdi | xiaobaipan | up1 | up2 | hulu | vxat | qianfan
 * @return {string}         JSON 数组字符串
 */
function search(keyword, page, channel) {
    var result = [];
    try {
        channel = channel || 'all';
        page    = page    || 1;
        switch (channel) {
            case 'maoli':      result = searchMaoli(keyword, page);      break;
            case 'xueba':      result = searchXueba(keyword, page);      break;
            case 'xiongdi':    result = searchXiongdi(keyword, page);    break;
            case 'xiaobaipan': result = searchXiaobaipan(keyword, page); break;
            case 'up1':        result = searchUp1(keyword, page);        break;
            case 'up2':        result = searchUp2(keyword, page);        break;
            case 'hulu':       result = searchHulu(keyword, page);       break;
            case 'vxat':       result = searchVxat(keyword, page);       break;
            case 'qianfan':    result = searchQianfan(keyword, page);    break;
            case 'all':
            default:
                result = result
                    .concat(searchMaoli(keyword, page))
                    .concat(searchXueba(keyword, page))
                    .concat(searchUp1(keyword, page))
                    .concat(searchUp2(keyword, page))
                    .concat(searchXiongdi(keyword, page))
                    .concat(searchXiaobaipan(keyword, page))
                    .concat(searchHulu(keyword, page))
                    .concat(searchVxat(keyword, page))
                    .concat(searchQianfan(keyword, page));
                break;
        }
    } catch (e) {
        api.log('search error: ' + e);
    }
    return JSON.stringify(result);
}

/**
 * 千帆搜索：自动激活并提取真实网盘链接
 *
 * 反爬机制：
 *   1. 分享页需要 code cookie（激活码），否则返回激活页
 *   2. data-url 中的 base64 被插入了假字符，元素 id 属性标记了假字符的位置
 *   3. id 中的每个字符：如果是数字则跳过，如果是字母(A-F)则解析为16进制位置
 *
 * 自动激活流程：
 *   检测到激活页 → 提取 CSRF token → POST /activate/ → 重新请求分享页
 *
 * @param {string} detailUrl  千帆分享页 URL
 * @return {object} { status, real_url, extraction_code }
 */
function getQianfanDetail(detailUrl) {
    var QF_UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

    try {
        api.log('getQianfanDetail: url=' + detailUrl);

        // ── Step 1: 带 code cookie 请求分享页 ──
        var resp = api.httpRequest({
            url: detailUrl,
            method: 'GET',
            headers: {
                'User-Agent': QF_UA,
                'Referer': 'https://pan.qianfan.app/',
                'Cookie': 'code=' + QF_CODE
            }
        });
        var respObj = JSON.parse(resp);
        var body = respObj.body || '';
        if (!body) return { status: 'error', real_url: '', message: '分享页请求失败' };

        // ── Step 2: 检测是否为激活页，自动激活 ──
        if (body.indexOf('立即激活') !== -1) {
            api.log('getQianfanDetail: 检测到激活页，开始自动激活');

            // 提取 CSRF token（页面 JS 中嵌入的）
            var csrfMatch = body.match(/csrfmiddlewaretoken:\s*'([^']+)'/);
            if (!csrfMatch) {
                return { status: 'error', real_url: '', message: '无法提取 CSRF token' };
            }
            var csrf = csrfMatch[1];
            api.log('getQianfanDetail: csrf=' + csrf.substring(0, 20) + '...');

            // POST /code/ 提交激活码
            var actResp = api.httpRequest({
                url: 'https://pan.qianfan.app/code/',
                method: 'POST',
                headers: {
                    'User-Agent': QF_UA,
                    'Content-Type': 'application/x-www-form-urlencoded',
                    'Referer': detailUrl,
                    'Cookie': 'csrftoken=' + csrf,
                    'X-CSRFToken': csrf
                },
                body: 'csrfmiddlewaretoken=' + encodeURIComponent(csrf) + '&code=' + QF_CODE
            });
            var actObj = JSON.parse(actResp);
            var actBody = actObj.body || '';
            api.log('getQianfanDetail: 激活响应 code=' + actObj.code + ', body=' + actBody.substring(0, 100));

            // 判断激活是否成功
            var actSuccess = false;
            try {
                var actJson = JSON.parse(actBody);
                actSuccess = (actJson.code === 1);
            } catch (e2) {
                // 非 JSON 响应，可能 403 等
            }
            if (!actSuccess) {
                return { status: 'error', real_url: '', message: '自动激活失败，激活码可能已过期' };
            }
            api.log('getQianfanDetail: 激活成功，重新请求分享页');

            // 重新请求分享页（此时 code cookie 已生效）
            resp = api.httpRequest({
                url: detailUrl,
                method: 'GET',
                headers: {
                    'User-Agent': QF_UA,
                    'Referer': 'https://pan.qianfan.app/',
                    'Cookie': 'code=' + QF_CODE
                }
            });
            respObj = JSON.parse(resp);
            body = respObj.body || '';
            if (!body) return { status: 'error', real_url: '', message: '激活后重新请求失败' };
        }

        // ── Step 3: 从分享页 HTML 中提取真实链接 ──
        // 注意：服务器返回的属性可能是 data-url="value" 或 data-url=value（无引号）
        var elMatch = body.match(/<div[^>]*class="[^"]*pan-url[^"]*"[^>]*>/);
        if (!elMatch) return { status: 'error', real_url: '', message: '未找到资源链接元素' };
        var el = elMatch[0];
        api.log('getQianfanDetail: el=' + el);

        // 提取 data-url（兼容有引号和无引号两种格式）
        var dataUrlMatch = el.match(/data-url=(?:"([^"]+)"|([^\s>]+))/);
        if (!dataUrlMatch) return { status: 'error', real_url: '', message: '未找到 data-url' };
        var b64 = dataUrlMatch[1] || dataUrlMatch[2];

        // 提取 id（兼容有引号和无引号两种格式）
        var idMatch = el.match(/id=(?:"([^"]+)"|([^\s>]+))/);
        var idVal = idMatch ? (idMatch[1] || idMatch[2]) : '';
        api.log('getQianfanDetail: raw data-url=' + b64 + ', id=' + idVal);

        // ── Step 4: 根据 id 解析假字符位置，从 base64 中移除 ──
        // 与千帆前端 pan.qianfan.js 的 loadUrl 函数保持一致：
        //   遍历 id 的每个字符，非数字字符（A-F）解析为 16 进制位置值，
        //   按顺序逐个从 base64 字符串中删除对应位置的字符。
        // ⚠️ 关键：必须按 id 字符顺序（左→右）逐个删除，每次删除后索引偏移，
        //   不能先收集位置再降序批量删除，否则会删错位置导致解码乱码。
        var idChars = idVal.split('');
        for (var i = 0; i < idChars.length; i++) {
            var ch = idChars[i];
            // isNaN(parseInt(ch)) 判断是否为非数字字符（即字母）
            if (isNaN(parseInt(ch))) {
                var pos = parseInt(ch, 16);
                b64 = b64.substring(0, pos) + b64.substring(pos + 1);
            }
        }

        api.log('getQianfanDetail: id=' + idVal + ', cleanB64=' + b64);

        // ── Step 5: 解码清理后的 base64 ──
        // 注意：api.base64Decode 返回 Java String，必须用 String() 转为原生 JS string，
        // 否则 JSON.stringify 会递归遍历 Java 对象属性链导致栈溢出 (Rhino NativeJSON crash)
        var decoded = String(api.base64Decode(b64) || '');
        if (!decoded || decoded.indexOf('http') !== 0) {
            return { status: 'error', real_url: '', message: '链接解码失败: ' + decoded.substring(0, 50) };
        }

        api.log('getQianfanDetail: 解析成功 → ' + decoded);
        return { status: 'success', real_url: decoded, extraction_code: '' };
    } catch (e) {
        api.log('getQianfanDetail error: ' + e);
        return { status: 'error', real_url: '', message: String(e) };
    }
}

/**
 * 获取真实链接
 * type=1 的结果点击时调用，根据 URL 域名分发到对应解析器
 * @param {string} rid  即搜索结果中的 url 字段（详情页地址）
 * @return {string}     JSON 字符串 {status, real_url, extraction_code}
 */
function getLink(rid) {
    try {
        if (rid.indexOf('qianfan.app') !== -1) {
            var detail = getQianfanDetail(rid);
            return JSON.stringify(detail);
        }
        if (rid.indexOf('xiongdipan.com') !== -1) {
            var detail = getXiongdiDetail(rid);
            return JSON.stringify(detail);
        }
        var detail = getXuebaDetail(rid);
        return JSON.stringify(detail);
    } catch (e) {
        api.log('getLink error: ' + e);
        return JSON.stringify({ status: 'error', real_url: '', message: String(e) });
    }
}
