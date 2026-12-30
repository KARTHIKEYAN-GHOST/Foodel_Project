import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dio/dio.dart';
import 'restaurant/restaurant_provider.dart';
import 'router/app_router.dart';
import 'package:go_router/go_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final apiClient = ApiClient();
  final isLoggedIn = await apiClient.initialize();

  runApp(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(apiClient),
      ],
      child: MyApp(
        apiClient: apiClient,
        isLoggedIn: isLoggedIn,
      ),
    ),
  );
}

class MyApp extends StatefulWidget {
  final ApiClient apiClient;
  final bool isLoggedIn;

  const MyApp({
    super.key,
    required this.apiClient,
    required this.isLoggedIn,
  });

  @override
  State<StatefulWidget> createState() {
    return MyAppState();
  }
}

class MyAppState extends State<MyApp> {
  late final GoRouter router;

  @override
  void initState() {
    super.initState();
    router = createAppRouter(
      apiClient: widget.apiClient,
      isLoggedIn: widget.isLoggedIn,
    );
  }

  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Foodel',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
        ),
        useMaterial3: true,
      ),
      routerConfig: router,
    );
  }
}
