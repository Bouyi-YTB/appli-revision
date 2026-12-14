import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

/// Sept ronds L M M J V S D (demande du 14 déc.). Un appui choisit ou
/// enlève un jour ; en gardant le doigt posé et en glissant, les jours
/// survolés prennent le même état que le premier : de L à V = la semaine,
/// d'un seul geste. Aucun rond choisi = une seule fois.
class RondsJours extends StatefulWidget {
  final List<int> jours;
  final ValueChanged<List<int>> changer;

  const RondsJours({super.key, required this.jours, required this.changer});

  @override
  State<RondsJours> createState() => _RondsJoursState();
}

class _RondsJoursState extends State<RondsJours> {
  /// Pendant un glissement : true = on choisit, false = on enlève.
  bool? _mode;
  int? _dernier;

  int _index(Offset p, double largeur) => (p.dx / largeur * 7).floor().clamp(0, 6);

  void _toucher(int i) {
    if (i == _dernier) return;
    _dernier = i;
    final jour = i + 1;
    final choisi = widget.jours.contains(jour);
    _mode ??= !choisi;
    if (choisi == _mode) return;
    HapticFeedback.selectionClick();
    final nouveaux = {...widget.jours};
    _mode! ? nouveaux.add(jour) : nouveaux.remove(jour);
    widget.changer(nouveaux.toList()..sort());
  }

  void _fin() {
    _mode = null;
    _dernier = null;
  }

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: LayoutBuilder(
        builder: (context, c) => Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _toucher(_index(e.localPosition, c.maxWidth)),
          onPointerMove: (e) => _toucher(_index(e.localPosition, c.maxWidth)),
          onPointerUp: (_) => _fin(),
          onPointerCancel: (_) => _fin(),
          // Le glissement ne doit pas faire défiler la page.
          child: GestureDetector(
            onHorizontalDragStart: (_) {},
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: widget.jours.contains(i + 1),
                      label: nomsJours[i],
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.jours.contains(i + 1) ? couleurs.primary : null,
                            border: Border.all(
                                color: widget.jours.contains(i + 1) ? couleurs.primary : couleurs.outline),
                          ),
                          child: Text(
                            initialesJours[i],
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: widget.jours.contains(i + 1) ? couleurs.onPrimary : couleurs.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
