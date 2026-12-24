import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
import 'functionality/theme/theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:kenoverse/functionality/auth_check.dart';
import 'package:provider/provider.dart';
import 'package:kenoverse/functionality/theme/theme_notifier.dart';
import 'package:kenoverse/functionality/sync_service.dart';
import 'package:kenoverse/functionality/local_storage_service.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_win_floating/webview.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter/foundation.dart';
import 'package:window_manager/window_manager.dart';
import 'package:kenoverse/widgets/custom_title_bar.dart';

InAppLocalhostServer? localhostServer;

bool get _isDesktopPlatform =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (_isDesktopPlatform) {
    if (defaultTargetPlatform == TargetPlatform.windows) {
      WindowsWebViewPlatform.registerWith();
    }
    await windowManager.ensureInitialized();

    // Start localhost server asynchronously in the background so it never blocks UI launch
    if (defaultTargetPlatform == TargetPlatform.windows) {
      localhostServer = InAppLocalhostServer(port: 8080);
      localhostServer!.start().then((_) {
        debugPrint("InAppLocalhostServer started on port 8080");
      }).catchError((e) {
        debugPrint("Error starting InAppLocalhostServer: $e");
      });
    }

    WindowOptions windowOptions = const WindowOptions(
      size: Size(1280, 720),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
      title: "kenoverse",
    );

    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final syncService = SyncService();
  await syncService.init();

  final localStorage = LocalStorageService();
  await localStorage.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeNotifier()),
        Provider.value(value: syncService),
        Provider.value(value: localStorage),
      ],
      child: const Kenoverse(),
    ),
  );
}

class Kenoverse extends StatelessWidget {
  const Kenoverse({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: CustomTheme.lightTheme(),
      darkTheme: CustomTheme.darkTheme(),
      themeMode: Provider.of<ThemeNotifier>(context).themeMode,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          body: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => Column(
                  children: [
                    if (_isDesktopPlatform) const CustomTitleBar(),
                    Expanded(child: child ?? const SizedBox()),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      home: const AuthCheck(),
    );
  }
}
