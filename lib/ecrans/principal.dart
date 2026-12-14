import 'package:material_ui/material_ui.dart';

import '../stockage/stockage.dart';
import 'accueil.dart';
import 'aujourdhui.dart';

/// Les 3 onglets, sous le pouce : Aujourd'hui (le plus utilisé, à gauche),
/// Matières, Bilan. On passe de l'un à l'autre en appuyant en bas ou en
/// glissant le doigt sur l'écran (demande du 14 déc.).
class EcranPrincipal extends StatefulWidget {
  final Stockage stockage;
  const EcranPrincipal({super.key, required this.stockage});

  @override
  State<EcranPrincipal> createState() => _EcranPrincipalState();
}

class _EcranPrincipalState extends State<EcranPrincipal> {
  int _onglet = 0;
  final _pages = PageController();

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pages,
        onPageChanged: (i) => setState(() => _onglet = i),
        children: [
          _GarderEnVie(EcranAujourdhui(stockage: widget.stockage)),
          _GarderEnVie(EcranAccueil(stockage: widget.stockage)),
          const _BilanBientot(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _onglet,
        onDestinationSelected: (i) {
          setState(() => _onglet = i);
          _pages.animateToPage(i, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        },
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
            child: Text('Le bilan arrive bientôt.', textAlign: TextAlign.center),
          ),
        ),
      );
}

/// Garde un onglet en mémoire quand on glisse vers un autre (position de
/// la liste, champs en cours).
class _GarderEnVie extends StatefulWidget {
  final Widget enfant;
  const _GarderEnVie(this.enfant);

  @override
  State<_GarderEnVie> createState() => _GarderEnVieState();
}

class _GarderEnVieState extends State<_GarderEnVie> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.enfant;
  }
}
