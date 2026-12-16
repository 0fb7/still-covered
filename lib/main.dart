import 'package:flutter/material.dart';

import 'providers/app_scope.dart';
import 'providers/app_settings.dart';
import 'providers/warranty_store.dart';
import 'repositories/api_address.dart';
import 'repositories/warranty_repository.dart';
import 'screens/warranty_list_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Loaded before the first frame, so the saved theme never flashes.
  final appSettings = AppSettings();
  await appSettings.load();

  runApp(
    StillCoveredApp(
      warrantyRepository: WarrantyRepository(baseUrl: apiBaseUrl),
      appSettings: appSettings,
    ),
  );
}

/// App root. It owns the shared store and disposes it with the settings.
class StillCoveredApp extends StatefulWidget {
  const StillCoveredApp({
    super.key,
    required this.warrantyRepository,
    required this.appSettings,
  });

  final WarrantyRepository warrantyRepository;
  final AppSettings appSettings;

  @override
  State<StillCoveredApp> createState() => _StillCoveredAppState();
}

class _StillCoveredAppState extends State<StillCoveredApp> {
  late final WarrantyStore _warrantyStore = WarrantyStore(
    widget.warrantyRepository,
  );

  @override
  void dispose() {
    _warrantyStore.dispose();
    widget.appSettings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      warrantyStore: _warrantyStore,
      appSettings: widget.appSettings,
      child: ListenableBuilder(
        listenable: widget.appSettings,
        builder: (context, _) => MaterialApp(
          title: 'Still Covered',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: widget.appSettings.themeMode,
          home: const WarrantyListScreen(),
        ),
      ),
    );
  }
}
