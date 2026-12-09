import 'package:dio/dio.dart';

/// 与原版一致的请求特征（原版 OkHttp 默认 UA + 自定义头）
class Http {
  static final Dio dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    headers: {
      'User-Agent': 'okhttp/4.12.0',
      'Accept': 'application/json, text/plain, */*',
    },
  ));

  static Future<String> getText(String url, {Map<String, dynamic>? query}) async {
    final r = await dio.get<String>(
      url,
      queryParameters: query,
      options: Options(responseType: ResponseType.plain),
    );
    return r.data ?? '';
  }

  static Future<dynamic> getJson(String url, {Map<String, dynamic>? query}) async {
    final r = await dio.get(url, queryParameters: query);
    return r.data;
  }

  static Future<dynamic> postJson(String url, {Object? data}) async {
    final r = await dio.post(url, data: data);
    return r.data;
  }
}
