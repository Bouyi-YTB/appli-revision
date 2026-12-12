import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

/// Curseur de temps qui accroche sur les crans de [paliersMinutes] : de 5 en
/// 5 jusqu'à 30 min, puis plus espacé (demande du 12 déc.). Une petite
/// vibration à chaque cran. La valeur choisie s'écrit en gros à droite du
/// titre, pour la lire sans lever le doigt.
///
/// Avec [sansLimite], un dernier cran « Pas de limite » vaut null : c'est
/// le filtre enlevé.
class CurseurTemps extends StatefulWidget {
  final String titre;
  final int? minutes;
  final bool sansLimite;

  /// Appelé à chaque cran (pour un formulaire).
  final ValueChanged<int?>? enBougeant;

  /// Appelé quand le doigt se lève (pour enregistrer une seule fois).
  final ValueChanged<int?>? aLaFin;

  const CurseurTemps({
    super.key,
    required this.titre,
    required this.minutes,
    this.sansLimite = false,
    this.enBougeant,
    this.aLaFin,
  });

  @override
  State<CurseurTemps> createState() => _CurseurTempsState();
}

class _CurseurTempsState extends State<CurseurTemps> {
  late int _index;

  int get _dernier => paliersMinutes.length - (widget.sansLimite ? 0 : 1);

  @override
  void initState() {
    super.initState();
    _index = _indexDe(widget.minutes);
  }

  @override
  void didUpdateWidget(CurseurTemps ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.minutes != widget.minutes) _index = _indexDe(widget.minutes);
  }

  int _indexDe(int? m) => m == null && widget.sansLimite ? paliersMinutes.length : indexPalier(m ?? 15);

  int? _minutes(int i) => i >= paliersMinutes.length ? null : paliersMinutes[i];

  String _texte(int i) => _minutes(i) == null ? 'Pas de limite' : texteDuree(_minutes(i)!);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gris = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(widget.titre, style: theme.textTheme.labelLarge?.copyWith(color: gris))),
              Text(_texte(_index),
                  style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
            ],
          ),
          Slider(
            value: _index.toDouble(),
            min: 0,
            max: _dernier.toDouble(),
            divisions: _dernier,
            semanticFormatterCallback: (v) => _texte(v.round()),
            onChanged: (v) {
              final i = v.round();
              if (i == _index) return;
              HapticFeedback.selectionClick();
              setState(() => _index = i);
              widget.enBougeant?.call(_minutes(i));
            },
            onChangeEnd: (v) => widget.aLaFin?.call(_minutes(v.round())),
          ),
          // Les deux bouts, pour savoir jusqu'où va le curseur sans le bouger.
          Row(
            children: [
              Text(texteDuree(paliersMinutes.first), style: TextStyle(fontSize: 12, color: gris)),
              const Spacer(),
              Text(_texte(_dernier), style: TextStyle(fontSize: 12, color: gris)),
            ],
          ),
        ],
      ),
    );
  }
}
