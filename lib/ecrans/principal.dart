import 'package:material_ui/material_ui.dart';

import '../stockage/stockage.dart';
import 'accueil.dart';
import 'aujourdhui.dart';

/// Les 3 onglets, sous le pouce : Aujourd'hui (le plus utilisé, à gauche),
/// Matières, Bilan.
class EcranPrincipal extends StatefulWidget {
  final Stockage stockage;
  const EcranPrincipal({super.key, required this.stockage});

  @override
  State<EcranPrincipal> createState() => _EcranPrincipalState();
}

class _EcranPrincipalState extends State<EcranPrincipal> {
  int _onglet = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _onglet,
        children: [
          EcranAujourdhui(stockage: widget.stockage),
          EcranAccueil(stockage: widget.stockage),
          const _BilanBientot(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _onglet,
        onDestinationSelected: (i) => setState(() => _onglet = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: "Aujourd'hui"),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Matières'),
          NavigationDestination(icon: Icon(Icons.nightlight_outlined), selectedIcon: Icon(Icons.nightlight), label: 'Bilan'),
        ],
      ),
    );
  }
}

class _BilanBientot extends StatelessWidget {
  const _BilanBientot();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Bilan')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Les objectifs et le bilan du soir arrivent dans une prochaine mise à jour, '
              'quand tu auras validé le doc (note du jour, bilan de la semaine).',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
}
