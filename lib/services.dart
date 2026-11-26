import 'package:flutter/foundation.dart';

import 'api/api_client.dart';
import 'auth/auth_controller.dart';
import 'auth/auth_service.dart';
import 'config.dart';
import 'data/api_backend.dart';
import 'data/backend.dart';
import 'data/mock_backend.dart';
import 'push/push_service.dart';

/// App-wide singletons. Small app, so plain globals instead of a DI framework.
final authController = AuthController();
final api = ApiClient(authController);

/// Real API or demo data, chosen at build time (see [AppConfig.useMock]).
final Backend backend = AppConfig.useMock ? MockBackend(authController) : ApiBackend(api);

/// The demo backend, for the "Simulate alert" controls. Null when running against the real API.
MockBackend? get mockBackend => backend is MockBackend ? backend as MockBackend : null;

final pushService = PushService();
final authService = AuthService(authController, backend, pushService);

/// The home picked on the Homes tab (null = all homes); the Notifications tab follows it.
final selectedHome = ValueNotifier<String?>(null);
