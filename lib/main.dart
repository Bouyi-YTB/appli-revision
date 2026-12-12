import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'ecrans/principal.dart';
import 'stockage/stockage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final stockage = Stockage();
  await stockage.charger();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    stockage.verifierMiseAJour();
  }
  runApp(AppliRevision(stockage: stockage));
}

class AppliRevision extends StatelessWidget {
  final Stockage stockage;
  const AppliRevision({super.key, required this.stockage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Révision',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      darkTheme: ThemeData(
          colorSchemeSeed: Colors.indigo, brightness: Brightness.dark, useMaterial3: true),
      home: EcranPrincipal(stockage: stockage),
    );
  }
}
