import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'bilan_soir.dart';
import 'objectif.dart';
import 'outils.dart';
import 'semaine.dart';

/// Onglet Bilan : le bilan de ce soir, tes objectifs (classés en les
/// glissant), et l'historique des soirs et des semaines.
class EcranBilan extends StatelessWidget {
  final Stockage stockage;

  /// Pour les tests : le jour affiché (sinon, aujourd'hui).
  final DateTime? jour;

  const EcranBilan({super.key, required this.stockage, this.jour});

  void _ouvrirBilan(BuildContext context, DateTime j, {bool resultat = false}) => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => EcranBilanSoir(stockage: stockage, jour: j, surLeResultat: resultat)));

  void _ouvrirObjectif(BuildContext context, [Objectif? o]) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => EcranObjectif(stockage: stockage, objectifId: o?.id)));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: stockage,
      builder: (context, _) {
        final d = stockage.donnees;
        final auj = jourDe(jour ?? DateTime.now());
        final b = d.bilanDu(auj);
        final echelle = d.reglages.echelle;
        final gris = TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant);
        final actifs = d.objectifsActifs;
        final arretes = [for (final o in d.objectifs) if (!o.actif) o];
        final termines = [for (final x in d.bilans.reversed) if (x.termine) x];
        final lundis = <DateTime>{for (final x in termines) lundiDe(x.jour)}.toList();

        Widget titre(String t) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
              child: Text(t, style: Theme.of(context).textTheme.titleMedium),
            );

        return Scaffold(
          appBar: AppBar(
            title: const Text('Bilan'),
            actions: [_Reglages(stockage: stockage)],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              // Ce soir.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: b != null && b.termine
                    ? Card.filled(
                        child: ListTile(
                          title: Text('Ce soir : ${texteNoteDuJour(b.note ?? 0, echelle: echelle)}',
                              style: TextStyle(color: b.note == null ? null : couleurNoteJour(b.note))),
                          subtitle: b.note == null ? const Text('Pas de note') : null,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _ouvrirBilan(context, auj, resultat: true),
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: () => _ouvrirBilan(context, auj),
                        icon: const Icon(Icons.nightlight_outlined),
                        label: Text(b != null && b.commence ? 'Reprendre mon bilan' : 'Commencer mon bilan'),
                      ),
              ),
              if (auj.weekday == DateTime.sunday && b != null && b.termine)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: OutlinedButton(
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => EcranSemaine(stockage: stockage, jour: auj))),
                    child: const Text('Voir ta semaine'),
                  ),
                ),

              // Objectifs.
              titre('Mes objectifs'),
              if (actifs.isEmpty)
                Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Aucun objectif.', style: gris)),
              ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                // Le moteur attend l'indice d'avant le retrait (comme l'ancien onReorder).
                onReorderItem: (a, n) => stockage.changer((d) => d.deplacerObjectif(a, n > a ? n + 1 : n)),
                children: [
                  for (final (i, o) in actifs.indexed)
                    ReorderableDelayedDragStartListener(
                      key: ValueKey(o.id),
                      index: i,
                      child: ListTile(
                        title: Text(o.titre),
                        subtitle: Text(_sousTitre(d, o)),
                        onTap: () => _ouvrirObjectif(context, o),
                        trailing: ReorderableDragStartListener(
                          index: i,
                          child: const Icon(Icons.drag_handle),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _ouvrirObjectif(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Objectif'),
                  ),
                ),
              ),
              if (arretes.isNotEmpty)
                ExpansionTile(
                  title: Text('Arrêtés (${arretes.length})'),
                  shape: const Border(),
                  collapsedShape: const Border(),
                  children: [
                    for (final o in arretes)
                      ListTile(
                        title: Text(o.titre),
                        subtitle: Text(_sousTitre(d, o)),
                        onTap: () => _ouvrirObjectif(context, o),
                      ),
                  ],
                ),

              // Historique.
              titre('Historique'),
              if (termines.isEmpty)
                Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Aucun bilan terminé.', style: gris)),
              for (final x in termines.take(30))
                ListTile(
                  title: Text(texteDateCourte(x.jour)),
                  subtitle: x.reponses.isEmpty ? null : Text(_reussis(x)),
                  trailing: Text(x.note == null ? '–' : texteNoteDuJour(x.note!, echelle: echelle),
                      style: TextStyle(color: couleurNoteJour(x.note))),
                  onTap: () => _ouvrirBilan(context, x.jour, resultat: true),
                ),
              if (lundis.isNotEmpty) titre('Semaines'),
              for (final l in lundis)
                Builder(builder: (context) {
                  final s = d.semaine(l);
                  return ListTile(
                    title: Text('Semaine du ${texteDateCourte(l).substring(5)}'),
                    subtitle: Text('${s.nbBilans} bilan${s.nbBilans > 1 ? 's' : ''} sur 7'),
                    trailing: Text(s.note == null ? '–' : texteNoteDuJour(s.note!, echelle: echelle),
                        style: TextStyle(color: couleurNoteJour(s.note))),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => EcranSemaine(stockage: stockage, jour: l))),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  /// « Principal · réussi 5 fois sur 7 ».
  String _sousTitre(Donnees d, Objectif o) {
    final h = historiqueObjectif(d.bilans, o.id);
    final n = h.reussi + h.partiel + h.rate;
    return [
      o.importance.libelle,
      if (n > 0) 'réussi ${h.reussi} fois sur $n',
    ].join(' · ');
  }

  /// « Objectifs : 2 réussis sur 3 ».
  String _reussis(BilanJour x) {
    final r = x.reponses.where((r) => r.reussite == Reussite.reussi).length;
    return 'Objectifs : $r réussi${r > 1 ? 's' : ''} sur ${x.reponses.length}';
  }
}

/// Menu ⋮ : note sur 20 ou sur 5, heure du rappel.
class _Reglages extends StatelessWidget {
  final Stockage stockage;
  const _Reglages({required this.stockage});

  @override
  Widget build(BuildContext context) {
    final r = stockage.donnees.reglages;
    String deux(int x) => x.toString().padLeft(2, '0');
    final heure = '${r.heureBilan ~/ 60} h ${deux(r.heureBilan % 60)}';
    return PopupMenuButton<String>(
      onSelected: (v) async {
        if (v == 'echelle') {
          await stockage.changer((d) => d.reglages.echelle = r.echelle == '20' ? '5' : '20');
        } else {
          final t = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(hour: r.heureBilan ~/ 60, minute: r.heureBilan % 60),
          );
          if (t != null) await stockage.changer((d) => d.reglages.heureBilan = t.hour * 60 + t.minute);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'echelle', child: Text(r.echelle == '20' ? 'Note sur 5' : 'Note sur 20')),
        PopupMenuItem(value: 'heure', child: Text('Rappel du bilan : $heure')),
      ],
    );
  }
}
