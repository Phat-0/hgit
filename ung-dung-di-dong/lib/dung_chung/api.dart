import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

typedef Json = Map<String, dynamic>;
List<Json> rows(dynamic value) =>
    value is List ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
String label(Json item, String key, [String fallback = '']) => '${item[key] ?? fallback}';

class Api extends ChangeNotifier {
  Api({http.Client? client, String? base})
    : client = client ?? http.Client(),
      base =
          base ?? const String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3000/api');
  final http.Client client;
  final String base;
  static const _storage = FlutterSecureStorage();
  static const _sessionKey = 'homestay_refresh_token';
  static const _accessKey = 'homestay_access_token';
  String? _token, _refreshToken;
  Future<bool>? _refreshing;
  bool _remember = false;
  Future<void> _storageQueue = Future.value();

  Future<void> _persist(String? refresh, [String? access]) {
    return _storageQueue = _storageQueue.catchError((Object _) {}).then((_) async {
      if (refresh == null) {
        await _storage.delete(key: _accessKey);
        await _storage.delete(key: _sessionKey);
      } else {
        await _storage.write(key: _sessionKey, value: refresh);
        if (access != null) await _storage.write(key: _accessKey, value: access);
      }
    });
  }

  Future<void> signIn(Json session, {required bool remember}) async {
    final access = session['access_token'];
    if (access is! String || access.isEmpty)
      throw const FormatException('Phiên đăng nhập không hợp lệ');
    final refresh = session['refresh_token'];
    _remember = remember;
    _refreshToken = refresh is String ? refresh : null;
    try {
      await _persist(remember ? _refreshToken : null, access);
    } catch (_) {
      _remember = false;
    }
    if (access.isNotEmpty && refresh is String && _refreshToken != refresh) return;
    guest = null;
    token = access;
  }

  Future<void> restoreSession() async {
    try {
      _refreshToken = await _storage.read(key: _sessionKey);
      if (_refreshToken != null) {
        _remember = true;
        final cached = await _storage.read(key: _accessKey);
        if (cached != null && cached.isNotEmpty) {
          token = cached;
        } else {
          await _renew();
        }
      }
    } catch (_) {
      // Leave the saved session available after temporary network errors.
    }
  }

  Future<bool> _renew() => _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<bool> _refresh() async {
    final refresh = _refreshToken;
    if (refresh == null) return false;
    try {
      final session = await request('/lam-moi', auth: true, body: {'refresh_token': refresh});
      if (_refreshToken != refresh) return false;
      await signIn(Map<String, dynamic>.from(session as Map), remember: _remember);
      return token != null;
    } on ApiError catch (error) {
      if (_refreshToken == refresh && (error.status == 400 || error.status == 401)) token = null;
      rethrow;
    }
  }

  String? get token => _token;
  set token(String? value) {
    if (value == null) {
      _refreshToken = null;
      guest = null;
      unawaited(_persist(null).catchError((Object _) {}));
    }
    if (_token == value) return;
    _token = value;
    notifyListeners();
  }

  String? guest;
  Future<dynamic> request(
    String path, {
    Json? body,
    bool auth = false,
    bool admin = false,
    String? method,
    bool retryAuth = true,
  }) async {
    final sentToken = token;
    final uri = Uri.parse(
      '$base/${auth
          ? 'xac-thuc'
          : admin
          ? 'quan-tri'
          : 'khach'}$path',
    );
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
      if (guest != null) 'X-Guest-Chat': guest!,
    };
    try {
      final outgoing = http.Request(method ?? (body == null ? 'GET' : 'POST'), uri)
        ..headers.addAll(headers);
      if (body != null) outgoing.body = jsonEncode(body);
      final response = await client
          .send(outgoing)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 25));
      final responseBody = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
      dynamic data;
      if (responseBody.isNotEmpty) {
        try {
          data = jsonDecode(responseBody);
        } on FormatException {
          if (response.statusCode < 400) {
            throw const ApiError(502, 'Máy chủ trả về dữ liệu không hợp lệ');
          }
        }
      }
      if (response.statusCode == 401 && (!auth || path == '/ho-so') && sentToken != null) {
        if (retryAuth && token != null && (token != sentToken || await _renew())) {
          return request(
            path,
            body: body,
            auth: auth,
            admin: admin,
            method: method,
            retryAuth: false,
          );
        }
        if (token == sentToken && _refreshToken == null) token = null;
      }
      if (response.statusCode >= 400) {
        final message = data is Map ? data['message'] : null;
        final code = data is Map ? data['code'] : null;
        throw ApiError(
          response.statusCode,
          message is List
              ? message.whereType<String>().firstOrNull ?? ''
              : message is String ? message : '',
          code: code is String ? code : null,
        );
      }
      return data;
    } on TimeoutException {
      throw const ApiError(408, 'Kết nối quá lâu. Vui lòng thử lại.');
    } on http.ClientException {
      throw const ApiError(0, 'Không kết nối được máy chủ. Vui lòng kiểm tra mạng.');
    }
  }

  Future<void> saveCombo(String? id, Json data, List<(String, String, List<int>)> images) async {
    final original = token;
    Future<http.Response> send() async {
      final request = http.MultipartRequest(
        id == null ? 'POST' : 'PUT',
        Uri.parse('$base/quan-tri/combo${id == null ? '' : '/${Uri.encodeComponent(id)}'}'),
      );
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.fields['du_lieu'] = jsonEncode(data);
      for (final (name, mime, bytes) in images) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'files',
            bytes,
            filename: name,
            contentType: MediaType.parse(mime),
          ),
        );
      }
      return client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 90));
    }

    var response = await send();
    if (response.statusCode == 401 &&
        original != null &&
        token != null &&
        (token != original || await _renew()))
      response = await send();
    if (response.statusCode >= 400) {
      final value = jsonDecode(utf8.decode(response.bodyBytes));
      throw ApiError(
        response.statusCode,
        value is Map ? '${value['message'] ?? 'Không lưu được combo'}' : 'Không lưu được combo',
      );
    }
  }

  Future<dynamic> uploadFile(
    String path,
    List<int> bytes,
    String filename,
    String mime, {
    bool auth = false,
    bool admin = false,
    Map<String, String> fields = const {},
  }) async {
    final sentToken = token;
    Future<http.Response> send() async {
      final req = http.MultipartRequest(
        'POST',
        Uri.parse(
          '$base/${admin
              ? 'quan-tri'
              : auth
              ? 'xac-thuc'
              : 'khach'}$path',
        ),
      );
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      if (!auth && !admin && guest != null) req.headers['X-Guest-Chat'] = guest!;
      req.fields.addAll(fields);
      req.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: filename,
          contentType: MediaType.parse(mime),
        ),
      );
      return client.send(req).then(http.Response.fromStream).timeout(const Duration(seconds: 60));
    }

    var response = await send();
    if (response.statusCode == 401 &&
        sentToken != null &&
        token != null &&
        (token != sentToken || await _renew()))
      response = await send();
    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 400) {
      throw ApiError(
        response.statusCode,
        payload is Map ? '${payload['message'] ?? 'Không gửi được tệp'}' : 'Không gửi được tệp',
      );
    }
    return payload;
  }

  Future<void> uploadChat(
    String id,
    List<int> bytes,
    String filename,
    String mime,
    String key,
    String caption,
  ) async {
    await uploadFile(
      '/chat/$id/tep',
      bytes,
      filename,
      mime,
      fields: {'ma_phia_khach': key, 'noi_dung': caption},
    );
  }

  void close() => client.close();
}

class ApiError implements Exception {
  const ApiError(this.status, this.message, {this.code});
  final int status;
  final String message;
  final String? code;

  bool get phongKhongKhaDung =>
      status == 409 &&
      (code == 'PHONG_KHONG_KHA_DUNG' ||
          (code == null && message.startsWith('Phòng vừa được đặt')));
  @override
  String toString() => thongBaoLoi(this);
}

String thongBaoLoi(
  Object? error, {
  String fallback = 'Không thực hiện được yêu cầu. Vui lòng thử lại.',
}) {
  if (error is! ApiError || error.status >= 500) return fallback;
  final message = error.message.split(RegExp(r'[\r\n]+')).first.trim();
  if (message.isEmpty || message.length > 145 ||
      RegExp(r'Unhandled|stack trace|HttpException|ClientException|<[^>]+>|https?://',
        caseSensitive: false).hasMatch(message)) {
    return fallback;
  }
  return message;
}
