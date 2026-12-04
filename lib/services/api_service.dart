import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../config/app_config.dart';
import '../models/cafe_profile.dart';
import '../models/cafe_settings.dart';
import '../models/dashboard_stats.dart';
import '../models/owner_notification.dart';
import '../models/queue_action_result.dart';
import '../models/queue_entry.dart';
import 'storage_service.dart';

class ApiService {
  late final Dio _dio;
  final StorageService _storage;
  final void Function()? _onUnauthorized;
  /// Called with the suspension state, its reason and the support contacts the server sends with it.
  final void Function(bool suspended, String? reason, Map<String, dynamic> support)? _onSuspensionChanged;

  ApiService(
    this._storage, {
    void Function()? onUnauthorized,
    void Function(bool suspended, String? reason, Map<String, dynamic> support)? onSuspensionChanged,
  })  : _onUnauthorized = onUnauthorized,
        _onSuspensionChanged = onSuspensionChanged {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.getToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onResponse: (response, handler) {
        // A successful protected call proves the account is active again.
        if (!_isPublicPath(response.requestOptions.path) &&
            response.requestOptions.path != '/cafe-push-device' &&
            !response.requestOptions.path.startsWith('/owner-notifications')) {
          _onSuspensionChanged?.call(false, null, const {});
        }
        return handler.next(response);
      },
      onError: (error, handler) {
        if (isSuspendedResponse(error.response?.statusCode, error.response?.data)) {
          _onSuspensionChanged?.call(true, suspensionReason(error.response?.data), suspensionSupport(error.response?.data));
        }
        if (error.response?.statusCode == 401) {
          // Only treat 401 as "session expired" for protected API calls.
          // A 401 on /auth/* means a wrong code — do NOT
          // trigger logout, which would rebuild the screen and swallow the error toast.
          final path = error.requestOptions.path;
          if (!_isPublicPath(path) && path != '/cafe-push-device') {
            _onUnauthorized?.call();
          }
        }
        return handler.next(error);
      },
    ));
  }

  static bool _isPublicPath(String path) =>
      path == '/register' || path.startsWith('/auth/');

  Future<void> updateCafePushDevice(String token, {bool revoke = false}) async {
    await _dio.request<void>(
      '/cafe-push-device',
      data: {'token': token},
      options: Options(
        method: revoke ? 'DELETE' : 'POST',
        sendTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
      ),
    );
  }

  /// True when the server blocked the call because the account is suspended.
  static bool isSuspendedResponse(int? statusCode, Object? data) =>
      statusCode == 403 && data is Map && data['code'] == 'account_suspended';

  static String? suspensionReason(Object? data) {
    final reason = data is Map ? data['suspension_reason'] : null;
    return reason is String && reason.trim().isNotEmpty ? reason.trim() : null;
  }

  /// Support contacts sent with a suspension, so an owner already signed in can reach support.
  static Map<String, dynamic> suspensionSupport(Object? data) {
    final support = data is Map ? data['support'] : null;
    return support is Map ? support.cast<String, dynamic>() : const {};
  }

  // ── Auth ────────────────────────────────────────────────────────────────────
  // Owners have no email or password: sign-in, registration and account deletion
  // all use a 6-digit code sent to the owner's mobile number.

  /// Sends a code to sign in ([purpose] "login") or to register ("register").
  /// Returns the seconds before another code can be asked for.
  Future<int> sendOwnerOtp({required String phone, required String purpose}) async {
    final res = await _dio.post('/auth/otp/send', data: {'phone': phone, 'purpose': purpose});
    final seconds = (res.data as Map)['resend_after_seconds'];
    return seconds is int ? seconds : 60;
  }

  Future<Map<String, dynamic>> loginWithOtp({required String phone, required String otp}) async {
    final res = await _dio.post('/auth/otp/login', data: {'phone': phone, 'otp': otp});
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> register({
    required String cafeName,
    required String managerName,
    required String phone,
    required String otp,
  }) async {
    final res = await _dio.post('/register', data: {
      'cafe_name':    cafeName,
      'manager_name': managerName,
      'phone':        phone,
      'otp':          otp,
    });
    return res.data as Map<String, dynamic>;
  }

  /// Ends the owner's session on every phone. [token] is sent as given, because
  /// sign-out clears the saved token at the same time.
  Future<void> logoutOwner(String token) async {
    await _dio.post<void>(
      '/auth/logout',
      options: Options(
        headers: {'Authorization': 'Bearer $token'},
        sendTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
      ),
    );
  }

  /// Sends the code that confirms deleting the account. Returns the seconds before another.
  Future<int> sendAccountDeletionCode() async {
    final res = await _dio.post('/account/delete-code');
    final seconds = (res.data as Map)['resend_after_seconds'];
    return seconds is int ? seconds : 60;
  }

  Future<void> deleteAccount({required String otp}) async {
    await _dio.delete('/account', data: {'otp': otp, 'confirmation': 'DELETE'});
  }

  // ── Profile & Logo ──────────────────────────────────────────────────────────

  Future<CafeProfile> getProfile() async {
    final res = await _dio.get('/profile');
    return CafeProfile.fromJson(res.data as Map<String, dynamic>);
  }

  Future<CafeProfile> updateProfile({
    String? name,
    String? phone,
    String? address,
  }) async {
    final res = await _dio.patch('/profile', data: {
      if (name    != null) 'name':    name,
      if (phone   != null) 'phone':   phone,
      if (address != null) 'address': address,
    });
    return CafeProfile.fromJson(res.data as Map<String, dynamic>);
  }

  Future<String> uploadLogo(XFile image) async {
    final form = FormData.fromMap({
      'logo': await MultipartFile.fromFile(image.path, filename: image.name),
    });
    final res = await _dio.post(
      '/profile/logo',
      data: form,
      options: Options(headers: {'Content-Type': 'multipart/form-data'}),
    );
    return (res.data as Map<String, dynamic>)['logo_url'] as String;
  }

  Future<void> deleteLogo() async {
    await _dio.delete('/profile/logo');
  }

  // ── Dashboard ───────────────────────────────────────────────────────────────

  // ── Polled screens ─────────────────────────────────────────────────────────

  /// Last answer of each polled GET with its ETag, kept per login so another cafe never sees it.
  final Map<String, ({String? token, String etag, Object value})> _pollCache = {};

  /// GET for screens re-checked every few seconds. Sends back the last ETag; when nothing changed
  /// the server answers "304 Not Modified" with no body and the same parsed object is returned,
  /// so there is nothing to download, parse or redraw.
  Future<T> _getPolled<T extends Object>(String path, T Function(dynamic data) parse) async {
    final token = await _storage.getToken();
    final cached = _pollCache[path];
    final usable = cached != null && cached.token == token ? cached : null;
    final res = await _dio.get(
      path,
      options: Options(
        headers: {if (usable != null) 'If-None-Match': usable.etag},
        validateStatus: (status) => status != null && ((status >= 200 && status < 300) || status == 304),
      ),
    );
    if (res.statusCode == 304) {
      if (usable != null) return usable.value as T;
      throw DioException(requestOptions: res.requestOptions, response: res, message: 'Unexpected 304 for $path');
    }
    final value = parse(res.data);
    final etag = res.headers.value('etag');
    if (etag != null) {
      _pollCache[path] = (token: token, etag: etag, value: value);
    } else {
      _pollCache.remove(path);
    }
    return value;
  }

  Future<DashboardStats> getDashboard() => _getPolled('/dashboard', (data) {
        final json = data as Map<String, dynamic>;
        final payload = json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;
        return DashboardStats.fromJson(payload);
      });

  // ── Owner notifications ─────────────────────────────────────────────────────

  Future<OwnerNotificationPage> listOwnerNotifications({int? before}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/owner-notifications',
      queryParameters: {'before': ?before},
    );
    final data = response.data!;
    return (
      items: (data['items'] as List<dynamic>)
          .map((item) => OwnerNotification.fromJson(item as Map<String, dynamic>))
          .toList(),
      nextCursor: data['next_cursor'] as int?,
    );
  }

  Future<int> countUnreadOwnerNotifications() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/owner-notifications/unread-count',
    );
    return response.data!['count'] as int;
  }

  Future<void> markOwnerNotificationRead(int id) async {
    await _dio.post<void>('/owner-notifications/$id/read');
  }

  /// Marks every unread notification of the signed-in owner as read.
  Future<void> markAllOwnerNotificationsRead() async {
    await _dio.post<void>('/owner-notifications/read-all');
  }

  // ── Queue ───────────────────────────────────────────────────────────────────

  Future<List<QueueEntry>> getQueueHistory({required String date}) async {
    final res = await _dio.get('/queue/history', queryParameters: {'date': date});
    final data = (res.data as Map<String, dynamic>)['data'] as List<dynamic>;
    return data.map((e) => QueueEntry.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<QueueEntry>> getTodayQueue() => _getPolled('/queue/today', (data) {
        final list = (data as Map<String, dynamic>)['data'] as List<dynamic>;
        return list.map((e) => QueueEntry.fromJson(e as Map<String, dynamic>)).toList();
      });

  Future<Map<String, dynamic>> addCustomer({
    required String phone,
    required int partySize,
    String? customerName,
    bool forceDuplicate = false,
  }) async {
    final res = await _dio.post('/queue', data: {
      'phone':           phone,
      'party_size':      partySize,
      if (customerName != null) 'customer_name': customerName,
      if (forceDuplicate) 'force_duplicate': true,
    });
    return res.data as Map<String, dynamic>;
  }

  /// Corrects a guest's phone, party size and name; throws a DioException with 409 for a phone already in the queue.
  Future<QueueEntry> updateCustomer(int id, {
    required String phone,
    required int partySize,
    String? customerName,
  }) async {
    final res = await _dio.patch('/queue/$id', data: {
      'phone':         phone,
      'party_size':    partySize,
      'customer_name': customerName ?? '',
    });
    return QueueEntry.fromJson((res.data as Map<String, dynamic>)['entry'] as Map<String, dynamic>);
  }

  Future<QueueEntry> getEntry(int id) async {
    final res = await _dio.get('/queue/$id');
    return QueueEntry.fromJson(res.data as Map<String, dynamic>);
  }

  /// Call, Cancel and No-show can be undone: the answer says how long, and the guest's message waits that long.
  Future<QueueActionResult> callCustomer(int id)   => _patchUndoableAction(id, 'call');
  Future<QueueEntry> seatCustomer(int id)          => _patchAction(id, 'seat');
  Future<QueueEntry> skipCustomer(int id)          => _patchAction(id, 'skip');
  Future<QueueActionResult> cancelCustomer(int id) => _patchUndoableAction(id, 'cancel');
  Future<QueueActionResult> noShowCustomer(int id) => _patchUndoableAction(id, 'no-show');
  /// Undoes a call made by mistake (guest keeps token and place).
  Future<QueueEntry> undoCall(int id)       => _patchAction(id, 'undo-call');
  /// Brings a guest cancelled, skipped or marked no-show by mistake back to the queue.
  Future<QueueEntry> restoreCustomer(int id) => _patchAction(id, 'restore');

  Future<QueueEntry> _patchAction(int id, String action) async {
    final res = await _dio.patch('/queue/$id/$action');
    return QueueEntry.fromJson((res.data as Map<String, dynamic>)['entry'] as Map<String, dynamic>);
  }

  Future<QueueActionResult> _patchUndoableAction(int id, String action) async {
    final res = await _dio.patch('/queue/$id/$action');
    return QueueActionResult.fromJson(res.data as Map<String, dynamic>);
  }

  // ── QR Code ─────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getQrCode() async {
    final res = await _dio.get('/qr-code');
    return res.data as Map<String, dynamic>;
  }

  // ── Settings ─────────────────────────────────────────────────────────────────

  Future<CafeSettings> getSettings() async {
    final res = await _dio.get('/settings');
    return CafeSettings.fromJson(res.data as Map<String, dynamic>);
  }

  Future<CafeSettings> updateSettings(Map<String, dynamic> data) async {
    final res = await _dio.patch('/settings', data: data);
    return CafeSettings.fromJson(res.data as Map<String, dynamic>);
  }
}
