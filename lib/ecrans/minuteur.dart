import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';

/// Minuteur de la durée prévue d'une tâche (idée 8, choisie le 12 déc.).
/// But : tenir la durée que tu t'étais donnée.
///
/// Le temps restant est calculé depuis l'heure de départ : il reste juste
/// même si l'appli passe en arrière-plan. En revanche, rien ne sonne si
/// l'appli est fermée (les notifications viendront à l'étape 3).
class EcranMinuteur extends StatefulWidget {
  final Stockage stockage;
  final String tacheId;
  final DateTime jour;

  const EcranMinuteur({super.key, required this.stockage, required this.tacheId, required this.jour});

  @override
  State<EcranMinuteur> createState() => _EcranMinuteurState();
}

class _EcranMinuteurState extends State<EcranMinuteur> {
  late Duration _total;
  DateTime? _depart; // null = en pause
  Duration _ecouleAvantPause = Duration.zero;
  Timer? _tic;
  bool _fini = false;

  Tache? get _tache => widget.stockage.donnees.tache(widget.tacheId);

  @override
  void initState() {
    super.initState();
    final t = _tache;
    // « Plus » (plus d'1 h) : on part sur 1 h 30, à ajuster.
    final minutes = t == null ? 15 : (t.dureeMin >= dureePlus ? 90 : t.dureeMin);
    _total = Duration(minutes: minutes);
    _lancer();
  }

  @override
  void dispose() {
    _tic?.cancel();
    super.dispose();
  }

  Duration get _ecoule =>
      _ecouleAvantPause + (_depart == null ? Duration.zero : DateTime.now().difference(_depart!));

  Duration get _reste {
    final r = _total - _ecoule;
    return r.isNegative ? Duration.zero : r;
  }

  void _lancer() {
    _depart = DateTime.now();
    _tic?.cancel();
    _tic = Timer.periodic(const Duration(milliseconds: 500), (_) => _verifier());
    setState(() {});
  }

  void _pause() {
    _ecouleAvantPause = _ecoule;
    _depart = null;
    _tic?.cancel();
    setState(() {});
  }

  void _verifier() {
    if (!_fini && _reste == Duration.zero) {
      _fini = true;
      _tic?.cancel();
      HapticFeedback.heavyImpact();
    }
    if (mounted) setState(() {});
  }

  void _ajouter(int minutes) {
    setState(() {
      _total += Duration(minutes: minutes);
      if (_total < const Duration(minutes: 1)) _total = const Duration(minutes: 1);
      if (_fini && _reste > Duration.zero) {
        _fini = false;
        _lancer();
      }
    });
  }

  String _texte(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    String deux(int x) => x.toString().padLeft(2, '0');
    return h > 0 ? '$h:${deux(m)}:${deux(s)}' : '${deux(m)}:${deux(s)}';
  }

  Future<void> _marquerFaite() async {
    final t = _tache;
    if (t != null) await widget.stockage.changer((_) => t.cocher(widget.jour, true));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = _tache;
    final theme = Theme.of(context);
    final enPause = _depart == null && !_fini;
    return Scaffold(
      appBar: AppBar(title: Text(t?.titre ?? 'Minuteur')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text(_fini ? 'Temps écoulé !' : (enPause ? 'En pause' : 'Temps restant'),
                  style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(_texte(_reste),
                  style: theme.textTheme.displayLarge?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()])),
              const SizedBox(height: 8),
              Text('Prévu : ${_texte(_total)}', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 24),
              LinearProgressIndicator(
                value: _total.inMilliseconds == 0
                    ? 1
                    : (_ecoule.inMilliseconds / _total.inMilliseconds).clamp(0, 1).toDouble(),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton(onPressed: () => _ajouter(-5), child: const Text('− 5 min')),
                  OutlinedButton(onPressed: () => _ajouter(5), child: const Text('+ 5 min')),
                ],
              ),
              const Spacer(),
              if (!_fini)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    onPressed: enPause ? _lancer : _pause,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(enPause ? 'Reprendre' : 'Pause'),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _marquerFaite,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("C'est fait : cocher la tâche"),
                  ),
                ),
              ),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
            ],
          ),
        ),
      ),
    );
  }
}
