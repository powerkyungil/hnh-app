import 'dart:async';
import 'dart:convert';
import 'package:flutter/widgets.dart' hide Page;
import 'package:http/http.dart' as http;
import 'attendance.dart';
import 'employee.dart';
import 'gender.dart';
import 'location.dart';
import 'notice.dart';
import 'page.dart';
import 'token_store.dart';
import 'work_request.dart';

/// 기본은 운영 서버다. 개발할 때는 실제 데이터를 건드리지 않도록
/// `flutter run --dart-define=API_URL=http://localhost:3000`으로 실행한다.
const _defaultUrl = String.fromEnvironment('API_URL', defaultValue: 'https://hnh-api.cloud');

/// [message]는 사용자에게 그대로 보여준다.
class ApiException implements Exception {
  final String code;
  final String message;
  const ApiException(this.code, this.message);

  static const offline = ApiException('OFFLINE', '서버에 연결할 수 없어요. 잠시 후 다시 시도해주세요.');
  static const broken = ApiException('INTERNAL', '잠시 후 다시 시도해주세요.');

  @override
  String toString() => '$code: $message';
}

class CurrentUser {
  final int id;
  final bool isCeo;
  final String name;
  final String phone;
  final String? email;
  final Gender? gender;
  final String joinedOn;
  final String company;

  /// 임시 비밀번호로 로그인해서 새 비밀번호를 정해야 하는 상태
  final bool mustChangePassword;

  CurrentUser.fromJson(Map<String, dynamic> json)
      : id = json['id'] as int,
        isCeo = json['role'] == 'ceo',
        name = json['name'] as String,
        phone = json['phone'] as String,
        email = json['email'] as String?,
        gender = Gender.parse(json['gender']),
        joinedOn = json['joinedOn'] as String,
        company = (json['company'] as Map<String, dynamic>)['name'] as String,
        mustChangePassword = json['mustChangePassword'] as bool;

  String get homeRoute => mustChangePassword ? '/password' : isCeo ? '/ceo_main' : '/employee_main';
}

/// hnh-api와 통신하고 로그인 상태를 가진다.
class Api {
  final http.Client _client;
  final TokenStore _store;
  final Uri _base;
  String? _token;

  /// 현재 위치 확인. 테스트에서만 바꾼다.
  final Future<CurrentLocation> Function() locate;

  /// 내 정보가 바뀌면 화면도 바로 바뀌도록 알린다.
  final currentUser = ValueNotifier<CurrentUser?>(null);
  CurrentUser? get user => currentUser.value;
  set user(CurrentUser? value) => currentUser.value = value;

  /// 로그인이 만료됐을 때 불린다.
  VoidCallback? onSessionExpired;

  Api({
    http.Client? client,
    TokenStore store = const SecureTokenStore(),
    String baseUrl = _defaultUrl,
    this.locate = findCurrentLocation,
  })  : _client = client ?? http.Client(),
        _store = store,
        _base = Uri.parse(baseUrl);

  /// 저장된 자동 로그인. 앱을 켤 때 한 번만 실행된다.
  late final Future<void> restored = _restore();

  Future<void> _restore() async {
    try {
      final token = await _store.read();
      if (token == null || _token != null) return;
      _token = token;
      await _loadUser();
    } catch (_) {
      // 저장소나 서버에 문제가 있으면 로그인 화면에서 시작한다.
      if (user == null) _token = null;
    }
  }

  Future<void> login(String loginId, String password, {required bool remember}) async {
    final session = await _send('POST', '/auth/login', body: {'loginId': loginId, 'password': password}, auth: false);
    await _start(session, remember: remember);
  }

  Future<void> signup(Map<String, String> fields) async {
    await _start(await _send('POST', '/auth/signup', body: fields, auth: false), remember: false);
  }

  Future<void> _start(Map<String, dynamic> session, {required bool remember}) async {
    _token = session['token'] as String;
    await _loadUser();
    try {
      remember ? await _store.write(_token!) : await _store.clear();
    } catch (error) {
      debugPrint('로그인 정보를 저장하지 못했습니다: $error');
    }
  }

  Future<void> _loadUser() async => user = CurrentUser.fromJson(await _send('GET', '/me'));

  /// 서버에 연결되지 않아도 이 기기에서는 로그아웃한다.
  Future<void> logout() async {
    final request = _send('POST', '/auth/logout').then<void>((_) {}, onError: (_) {});
    await _forget();
    await request;
  }

  Future<void> _forget() async {
    _token = null;
    user = null;
    try {
      await _store.clear();
    } catch (error) {
      debugPrint('로그인 정보를 지우지 못했습니다: $error');
    }
  }

  Future<void> updateProfile({required String phone, required String email, Gender? gender}) async {
    user = CurrentUser.fromJson(
      await _send('PATCH', '/me', body: {
        'phone': phone,
        'email': email.isEmpty ? null : email,
        'gender': ?gender?.name,
      }),
    );
  }

  Future<void> changePassword({required String current, required String next}) async {
    user = CurrentUser.fromJson(
      await _send('POST', '/me/password', body: {'currentPassword': current, 'newPassword': next}),
    );
  }

  /// workplace가 있으면 그 거리 안에서만 출근할 수 있다.
  Future<({WorkDay? day, Workplace? workplace})> today() async {
    final result = await _send('GET', '/attendance/today');
    final day = result['attendance'];
    return (
      day: day == null ? null : WorkDay.fromJson(day as Map<String, dynamic>),
      workplace: _workplace(result['workplace']),
    );
  }

  static Workplace? _workplace(Object? json) => json is Map<String, dynamic>
      ? (
          latitude: (json['latitude'] as num).toDouble(),
          longitude: (json['longitude'] as num).toDouble(),
          radius: json['radius'] as int,
        )
      : null;

  /// 거리는 서버가 확인한다.
  Future<void> checkIn([CurrentLocation? location]) => _send('POST', '/attendance/check-in', body: {
        if (location != null)
          'location': {
            'latitude': location.latitude,
            'longitude': location.longitude,
            'accuracy': location.accuracy,
          },
      });

  Future<void> checkOut() => _send('POST', '/attendance/check-out');

  Future<MonthRecord> month(DateTime date) async => MonthRecord.fromJson(
        await _send('GET', '/attendance', query: {'month': dateKey(date).substring(0, 7)}),
      );

  Future<({String code, Workplace? workplace})> company() async {
    final result = await _send('GET', '/company');
    return (code: result['code'] as String, workplace: _workplace(result['workplace']));
  }

  /// null이면 위치 제한을 끈다.
  Future<void> setWorkplace(Workplace? place) => _send('PATCH', '/company', body: {
        'workplace': place == null
            ? null
            : {'latitude': place.latitude, 'longitude': place.longitude, 'radius': place.radius},
      });

  Future<List<Employee>> employeesOn(DateTime date) async {
    final result = await _send('GET', '/company/attendance', query: {'date': dateKey(date)});
    return (result['employees'] as List).cast<Map<String, dynamic>>().map(Employee.fromJson).toList();
  }

  Future<List<EmployeeInfo>> employees() async {
    final result = await _send('GET', '/company/employees');
    return (result['employees'] as List).cast<Map<String, dynamic>>().map(EmployeeInfo.fromJson).toList();
  }

  Future<void> removeEmployee(int id) => _send('DELETE', '/company/employees/$id');

  /// 임시 비밀번호는 이때 한 번만 받을 수 있다.
  Future<({String loginId, String password})> resetEmployeePassword(int id) async {
    final result = await _send('POST', '/company/employees/$id/password-reset');
    return (loginId: result['loginId'] as String, password: result['temporaryPassword'] as String);
  }

  /// [before]보다 먼저 올라온 공지를 최신순으로 받는다.
  Future<Page<Notice>> notices({int limit = 20, int? before}) async => _page(
        await _send('GET', '/notices', query: {'limit': '$limit', 'before': ?before?.toString()}),
        'notices',
        Notice.fromJson,
      );

  Page<T> _page<T>(Map<String, dynamic> result, String key, T Function(Map<String, dynamic>) parse) => (
        items: (result[key] as List).cast<Map<String, dynamic>>().map(parse).toList(),
        hasMore: result['hasMore'] as bool,
      );

  Future<void> createNotice({required String title, required String content}) =>
      _send('POST', '/notices', body: {'title': title, 'content': content});

  Future<void> deleteNotice(int id) => _send('DELETE', '/notices/$id');

  Future<Page<WorkRequest>> requests({int? before}) async => _page(
        await _send('GET', '/requests', query: {'limit': '20', 'before': ?before?.toString()}),
        'requests',
        WorkRequest.fromJson,
      );

  Future<void> createRequest(Map<String, String> fields) => _send('POST', '/requests', body: fields);

  Future<void> cancelRequest(int id) => _send('DELETE', '/requests/$id');

  Future<Page<WorkRequest>> companyRequests({required bool pending, int? before}) async => _page(
        await _send(
          'GET',
          '/company/requests',
          query: {'pending': '$pending', 'limit': '20', 'before': ?before?.toString()},
        ),
        'requests',
        WorkRequest.fromJson,
      );

  Future<int> pendingRequestCount() async {
    final result = await _send('GET', '/company/requests', query: {'pending': 'true', 'limit': '1'});
    return result['pendingCount'] as int;
  }

  Future<void> decideRequest(int id, {required bool approve}) =>
      _send('PATCH', '/company/requests/$id', body: {'status': approve ? 'approved' : 'rejected'});

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = true,
  }) async {
    final token = _token;
    final request = http.Request(method, _base.replace(path: path, queryParameters: query));
    if (auth && token != null) request.headers['authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException.offline;
    } on http.ClientException {
      throw ApiException.offline;
    }

    Map<String, dynamic> json;
    try {
      json = response.bodyBytes.isEmpty
          ? {}
          : jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException.broken;
    }
    if (response.statusCode < 300) return json;

    // 그 사이 다시 로그인했다면 새 로그인은 건드리지 않는다.
    if (response.statusCode == 401 && auth && token != null && token == _token) {
      final wasSignedIn = user != null;
      await _forget();
      if (wasSignedIn) onSessionExpired?.call();
    }
    throw ApiException(
      json['code'] as String? ?? ApiException.broken.code,
      json['message'] as String? ?? ApiException.broken.message,
    );
  }
}

/// 화면에서 [Api]를 꺼내 쓰기 위한 위젯
class ApiScope extends InheritedWidget {
  final Api api;
  const ApiScope({super.key, required this.api, required super.child});

  static Api of(BuildContext context) => context.getInheritedWidgetOfExactType<ApiScope>()!.api;

  @override
  bool updateShouldNotify(ApiScope oldWidget) => false;
}
