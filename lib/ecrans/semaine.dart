import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'bilan_soir.dart';
import 'outils.dart';

/// Bilan de la semaine (le dimanche soir, juste après le bilan du jour) :
/// note de la semaine, objectifs jour par jour, causes qui reviennent,
/// solutions qui ont marché. Sans IA pour l'instant.
class EcranSemaine extends StatelessWidget {
  final Stockage stockage;

  /// Un jour de la semaine à montrer.
  final DateTime jour;

  const EcranSemaine({super.key, required this.stockage, required this.jour});

  @override
  Widget build(BuildContext context) {
    final d = stockage.donnees;
    final s = d.semaine(jour);
    final note = s.note;
    final gris = TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final titres = <String, String>{
      for (final b in s.bilans)
        for (final r in b.reponses) r.objectifId: r.titre
    };
    final texteCause = {for (final c in d.causes) c.id: c.texte};
    final marchent = [for (final x in d.solutions) if (s.solutionsQuiMarchent.contains(x.id)) x.texte];
    final causes = s.causesFrequentes.take(3).toList();
    Widget titre(String t) => Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 8),
          child: Text(t, style: Theme.of(context).textTheme.titleMedium),
        );
    return Scaffold(
      appBar: AppBar(title: Text('Semaine du ${texteDateCourte(s.lundi).substring(5)}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            note == null ? 'Pas de note' : texteNoteDuJour(note, echelle: d.reglages.echelle),
            style: Theme.of(context)
                .textTheme
                .displaySmall
                ?.copyWith(color: note == null ? null : couleurNoteJour(note), fontWeight: FontWeight.w600),
          ),
          Text('${s.nbBilans} bilan${s.nbBilans > 1 ? 's' : ''} sur 7', style: gris),
          if (titres.isNotEmpty) titre('Objectifs'),
          for (final MapEntry(key: id, value: parJour) in s.parObjectif.entries) ...[
            Text(titres[id]!),
            const SizedBox(height: 6),
            Row(children: [
              for (var j = 1; j <= 7; j++)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _Rond(initialesJours[j - 1], parJour[j]),
                ),
            ]),
            const SizedBox(height: 12),
          ],
          if (causes.isNotEmpty) ...[
            titre('Causes qui reviennent'),
            for (final c in causes) Text('${texteCause[c.key] ?? '?'} × ${c.value}'),
          ],
          if (marchent.isNotEmpty) ...[
            titre('Solutions qui ont marché'),
            for (final m in marchent) Text('« $m »'),
          ],
        ],
      ),
    );
  }
}

/// Un jour de la semaine : vert réussi, orange partiellement, rouge non
/// réussi, vide sans bilan.
class _Rond extends StatelessWidget {
  final String lettre;
  final Reussite? reussite;
  const _Rond(this.lettre, this.reussite);

  @override
  Widget build(BuildContext context) {
    final c = switch (reussite) {
      Reussite.reussi => Colors.green,
      Reussite.partiel => Colors.orange,
      Reussite.rate => Colors.red,
      null => null,
    };
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c,
        border: c == null ? Border.all(color: Theme.of(context).colorScheme.outlineVariant) : null,
      ),
      child: Text(lettre, style: TextStyle(color: c == null ? null : Colors.white, fontWeight: FontWeight.w600)),
    );
  }
}
