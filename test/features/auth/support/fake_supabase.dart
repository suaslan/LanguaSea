import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeSupabaseAuth {
  static final requests = <http.Request>[];
  static int signInStatus = 400;
  static int signUpStatus = 200;
  static int recoveryStatus = 200;
  static String errorMessage = 'Invalid login credentials';

  static Future<void> initialize() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Supabase.initialize(
      url: 'https://langusea.test',
      publishableKey: 'test-publishable-key',
      debug: false,
      authOptions: FlutterAuthClientOptions(
        persistSession: false,
        pkceAsyncStorage: _MemoryAuthStorage(),
      ),
      httpClient: MockClient(_handleRequest),
    );
  }

  static Future<void> pumpWidget(WidgetTester tester, Widget widget) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(widget);
  }

  static void reset() {
    requests.clear();
    signInStatus = 400;
    signUpStatus = 200;
    recoveryStatus = 200;
    errorMessage = 'Invalid login credentials';
  }

  static Future<http.Response> _handleRequest(http.Request request) async {
    requests.add(request);
    final path = request.url.path;

    if (path.endsWith('/token')) {
      return _response(
        signInStatus,
        signInStatus < 400 ? _sessionResponse : _errorResponse,
      );
    }
    if (path.endsWith('/signup')) {
      return _response(
        signUpStatus,
        signUpStatus < 400 ? _userResponse : _errorResponse,
      );
    }
    if (path.endsWith('/recover')) {
      return _response(
        recoveryStatus,
        recoveryStatus < 400 ? {} : _errorResponse,
      );
    }

    return _response(404, {'msg': 'Unexpected fake Supabase request: $path'});
  }

  static Map<String, dynamic> get _errorResponse => {
    'code': 'invalid_credentials',
    'msg': errorMessage,
  };

  static const _user = <String, dynamic>{
    'id': 'test-user-id',
    'aud': 'authenticated',
    'role': 'authenticated',
    'email': 'learner@example.com',
    'created_at': '2026-01-01T00:00:00Z',
    'app_metadata': <String, dynamic>{
      'provider': 'email',
      'providers': ['email'],
    },
    'user_metadata': <String, dynamic>{},
  };

  static Map<String, dynamic> get _userResponse => _user;

  static Map<String, dynamic> get _sessionResponse => {
    'access_token': 'fake-access-token',
    'refresh_token': 'fake-refresh-token',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': _user,
  };

  static http.Response _response(int statusCode, Map<String, dynamic> body) =>
      http.Response(
        jsonEncode(body),
        statusCode,
        headers: const {'content-type': 'application/json'},
      );
}

class AuthTestApp extends StatefulWidget {
  const AuthTestApp({
    super.key,
    required this.initialLocation,
    required this.screens,
  });

  final String initialLocation;
  final Map<String, Widget> screens;

  @override
  State<AuthTestApp> createState() => _AuthTestAppState();
}

class _AuthTestAppState extends State<AuthTestApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: widget.initialLocation,
    routes: [
      for (final path in const [
        '/login',
        '/register',
        '/forgot-password',
        '/splash',
      ])
        GoRoute(
          path: path,
          builder: (context, state) =>
              widget.screens[path] ??
              Scaffold(body: Center(child: Text('route:$path'))),
        ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(routerConfig: _router);
}

class _MemoryAuthStorage extends GotrueAsyncStorage {
  final _values = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    _values.remove(key);
  }
}
