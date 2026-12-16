import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'package:url_launcher/url_launcher.dart';

import 'bandeaux.dart';
import 'bilan_soir.dart';
import 'curseur_temps.dart';
import 'lieux.dart';
import 'minuteur.dart';
import 'outils.dart';
import 'tache.dart';
import 'test.dart';

/// Premier écran : quoi faire maintenant (parcours validé le 10 déc.).
///
/// De haut en bas : filtres « Où es-tu ? » et « Combien de temps ? »,
/// Minimum du jour, Si j'ai le temps (replié tant que le minimum n'est pas
/// fini), Pas faisable maintenant (replié), Fait aujourd'hui (replié).
class EcranAujourdhui extends StatelessWidget {
  final Stockage stockage;

  /// Pour les tests : le jour affiché (sinon, aujourd'hui).
  final DateTime? jour;

  /// Pour les tests : l'heure, en minutes après minuit.
  final int? heureTest;

  const EcranAujourdhui({super.key, required this.stockage, this.jour, this.heureTest});

  Future<void> _ouvrir(BuildContext context, {Tache? tache}) => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => EcranTache(stockage: stockage, tacheId: tache?.id, jour: jour)),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: stockage,
      builder: (context, _) {
        final d = stockage.donnees;
        final r = d.reglages;
        final auj = jourDe(jour ?? DateTime.now());
        final minutes = r.filtreMinutes;
        // Le lieu choisi ne vaut que pour aujourd'hui (s'efface la nuit).
        final ou = r.lieuDuJour(auj);
        final j = journee(d.taches, auj, ou: ou, minutes: minutes);
        final siTempsOuvert = j.minimumFini;
        return Scaffold(
          appBar: AppBar(
            title: const Text("Aujourd'hui"),
            actions: [MenuSauvegarde(stockage: stockage)],
          ),
          floatingActionButton: FloatingActionButton(
            tooltip: 'Ajouter une tâche',
            onPressed: () => _ouvrir(context),
            child: const Icon(Icons.add),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Bandeaux(stockage: stockage),
              ?_bandeauBilan(context, d, auj),
              if (d.objectifsActifs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    'Objectifs : ${d.objectifsActifs.map((o) => o.titre).join(' · ')}',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              if (d.lieux.isNotEmpty) ...[
                _titreFiltre(context, 'Où es-tu ?'),
                // Un 2e appui enlève le choix ; appui long : renommer, supprimer.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final l in d.lieux)
                        GestureDetector(
                          onLongPress: () => gererLieu(context, stockage, l),
                          child: ChoiceChip(
                            label: Text(l.nom),
                            selected: l.id == ou,
                            onSelected: (oui) =>
                                stockage.changer((d) => d.reglages.choisirLieu(oui ? l.id : null, auj)),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              // Enregistré quand le doigt se lève : un seul enregistrement par geste.
              CurseurTemps(
                titre: 'Combien de temps as-tu ?',
                minutes: r.filtreMinutes,
                sansLimite: true,
                aLaFin: (m) => stockage.changer((d) => d.reglages.filtreMinutes = m),
              ),
              _titreBloc(context, 'Minimum du jour'),
              if (j.minimum.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    _texteRienAFaire(d, j, auj),
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              _classable(context, d, j.minimum, auj),
              // Un bloc vide ne s'affiche pas : rien à dérouler pour rien.
              if (j.siTemps.isNotEmpty)
                _repli(
                  context,
                  titre: "Si j'ai le temps (${j.siTemps.length})",
                  ouvert: siTempsOuvert,
                  enfants: [_classable(context, d, j.siTemps, auj)],
                ),
              if (j.pasFaisable.isNotEmpty)
                _repli(
                context,
                titre: 'Pas possible maintenant (${j.pasFaisable.length})',
                ouvert: false,
                enfants: [
                  for (final t in j.pasFaisable)
                    _ligne(context, d, t, auj,
                        raison: t.raisonPasFaisable(ou, minutes, noms: d.nomsLieux)),
                ],
              ),
              if (j.faites.isNotEmpty)
                _repli(
                  context,
                  titre: 'Fait (${j.faites.length})',
                  ouvert: false,
                  enfants: [for (final t in j.faites) _ligne(context, d, t, auj, faite: true)],
                ),
            ],
          ),
        );
      },
    );
  }

  /// Après l'heure du rappel (20 h 30 par défaut), tant que le bilan
  /// de ce soir n'est pas terminé.
  Widget? _bandeauBilan(BuildContext context, Donnees d, DateTime auj) {
    final b = d.bilanDu(auj);
    if (b != null && b.termine) return null;
    final now = DateTime.now();
    // En test (jour imposé), pas de bandeau sans heure imposée.
    final minutes = heureTest ?? (jour == null ? now.hour * 60 + now.minute : null);
    if (minutes == null || minutes < d.reglages.heureBilan) return null;
    final reprendre = b != null && b.commence;
    return MaterialBanner(
      content: Text(reprendre ? 'Ton bilan est commencé.' : "C'est l'heure de ton bilan."),
      actions: [
        TextButton(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => EcranBilanSoir(stockage: stockage, jour: auj))),
          child: Text(reprendre ? 'Reprendre' : 'Commencer'),
        ),
      ],
    );
  }

  /// Le minimum du jour est vide : toujours « Rien à faire », puis pourquoi.
  String _texteRienAFaire(Donnees d, Journee j, DateTime auj) {
    if (!j.minimumFini) return 'Rien à faire ici.';
    final faitAujourdhui = j.faites.any((t) => t.niveau == Niveau.minimum);
    return faitAujourdhui ? 'Rien à faire : minimum fini.' : 'Rien à faire.';
  }

  Widget _titreFiltre(BuildContext context, String texte) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(texte,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );

  Widget _titreBloc(BuildContext context, String texte) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(texte, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _repli(BuildContext context,
          {required String titre, required bool ouvert, required List<Widget> enfants}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Card.filled(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            // La clé change quand le minimum est fini : le bloc s'ouvre tout seul.
            key: ValueKey('$titre-$ouvert'),
            title: Text(titre),
            initiallyExpanded: ouvert,
            shape: const Border(),
            collapsedShape: const Border(),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            children: enfants,
          ),
        ),
      );

  /// « 30 min · chez toi · pour demain · il te faut : cahier de maths »
  /// (« n'importe où » n'est pas écrit : ça n'apprend rien).
  String _details(Donnees d, Tache t, DateTime auj) {
    final morceaux = <String>[
      texteDuree(t.dureeMin),
      if (t.lieux.isNotEmpty) [for (final id in t.lieux) d.lieu(id)?.nom ?? '?'].join(' ou '),
      _texteEcheance(t, auj),
    ];
    if (t.ilFaut.isNotEmpty) morceaux.add('il te faut : ${t.ilFaut.join(', ')}');
    return morceaux.join(' · ');
  }

  String _texteEcheance(Tache t, DateTime auj) {
    if (t.texteRepetition case final r?) return r;
    final n = t.echeance.difference(auj).inDays;
    // Tâche liée à un contrôle, prévue la veille (choix 2a, 16 déc.).
    final ctrl = t.controleId == null ? null : stockage.donnees.controle(t.controleId!);
    if (ctrl != null && n <= 0 && jourDe(ctrl.date).difference(auj).inDays == 1) {
      return 'pour ce soir · contrôle demain';
    }
    if (n < -1) return 'en retard (${texteDateCourte(t.echeance)})';
    if (n == -1) return 'en retard (hier)';
    if (n == 0) return "pour aujourd'hui";
    if (n == 1) return 'pour demain';
    return 'pour ${texteDateCourte(t.echeance)}';
  }

  /// Un bloc qu'on classe en gardant le doigt appuyé sur une tâche puis
  /// en la glissant (choix 1a, 16 déc.).
  Widget _classable(BuildContext context, Donnees d, List<Tache> bloc, DateTime auj) =>
      ReorderableListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        onReorderItem: (a, n) => stockage.changer((_) => classerTaches(bloc, a, n)),
        children: [
          for (final (i, t) in bloc.indexed)
            ReorderableDelayedDragStartListener(
              key: ValueKey(t.id),
              index: i,
              child: _ligne(context, d, t, auj),
            ),
        ],
      );

  Widget _ligne(BuildContext context, Donnees d, Tache t, DateTime auj,
      {String? raison, bool faite = false}) {
    final couleurs = Theme.of(context).colorScheme;
    return Card.outlined(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _ouvrir(context, tache: t),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.titre,
                        style: TextStyle(
                          fontSize: 16,
                          decoration: faite ? TextDecoration.lineThrough : null,
                          color: faite ? couleurs.onSurfaceVariant : null,
                        )),
                    const SizedBox(height: 2),
                    Text(_details(d, t, auj),
                        style: TextStyle(fontSize: 12.5, color: couleurs.onSurfaceVariant)),
                    if (raison != null)
                      Text(raison,
                          style: TextStyle(fontSize: 12.5, color: couleurs.error)),
                    if (!faite) ..._boutons(context, d, t, auj),
                  ],
                ),
              ),
              if (!faite)
                IconButton(
                  tooltip: 'Lancer un minuteur',
                  icon: Icon(Icons.timer_outlined, color: couleurs.onSurfaceVariant),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => EcranMinuteur(stockage: stockage, tacheId: t.id, jour: auj)),
                  ),
                ),
              IconButton(
                tooltip: faite ? 'Décocher : pas encore faite' : "Cocher : c'est fait",
                iconSize: 30,
                icon: Icon(faite ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: faite ? couleurs.primary : couleurs.outline),
                onPressed: () => stockage.changer((_) => t.cocher(auj, !faite)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Boutons « en un appui » d'une tâche : test (chapitre, notions ou
  /// erreurs), contrôle, lien. Choix de l'élève du 12 déc. : 1, 2, 3, 6, 7, 8.
  List<Widget> _boutons(BuildContext context, Donnees d, Tache t, DateTime auj) {
    final boutons = <Widget>[];
    Widget bouton(IconData icone, String texte, VoidCallback action) => OutlinedButton.icon(
          icon: Icon(icone, size: 18),
          label: Text(texte, softWrap: true), // le texte passe à la ligne : rien de coupé
          style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact, textStyle: const TextStyle(fontSize: 13)),
          onPressed: action,
        );
    final ch = t.chapitreId == null ? null : d.chapitre(t.chapitreId!);
    if (ch != null) {
      final notions = [for (final id in t.notionIds) d.notion(id)?.titre].whereType<String>().toList();
      final quoi = notions.isEmpty
          ? ch.titre
          : notions.length <= 2
              ? notions.join(', ')
              : '${notions.length} notions';
      boutons.add(bouton(t.seulementErreurs ? Icons.replay : Icons.play_arrow,
          t.seulementErreurs ? 'Mes erreurs : $quoi' : 'Test : $quoi',
          () => _lancerTest(context, d, t, ch, auj)));
    }
    final ctrl = t.controleId == null ? null : d.controle(t.controleId!);
    if (ctrl != null) {
      final n = ctrl.chapitreIds.length;
      boutons.add(bouton(Icons.school_outlined,
          n == 1 ? 'Contrôle : 1 chapitre' : 'Contrôle : $n chapitres',
          () => _ouvrirControle(context, t, ctrl, auj)));
    }
    if (t.lien != null && t.lien!.isNotEmpty) {
      boutons.add(bouton(Icons.open_in_new, 'Ouvrir le lien', () => _ouvrirLien(context, t.lien!)));
    }
    if (boutons.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Wrap(spacing: 8, runSpacing: 4, children: boutons),
      ),
    ];
  }

  Future<void> _lancerTest(BuildContext context, Donnees d, Tache t, Chapitre ch, DateTime auj) async {
    var questions = t.seulementErreurs ? d.questionsRatees(ch.id) : d.questionsDe(ch.id);
    if (t.notionIds.isNotEmpty) {
      questions = [for (final q in questions) if (t.notionIds.contains(q.notionId)) q];
    }
    if (questions.isEmpty) {
      message(
          context,
          t.seulementErreurs
              ? 'Aucune erreur au dernier test${t.notionIds.isEmpty ? '' : ' sur ces notions'}.'
              : "Pas encore de questions${t.notionIds.isEmpty ? " dans « ${ch.titre} »" : ' dans ces notions'}.");
      return;
    }
    final portee = t.seulementErreurs
        ? Portee.erreurs
        : (t.notionIds.isEmpty ? Portee.chapitre : Portee.notions);
    final depart = DateTime.now();
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) =>
              EcranTest(stockage: stockage, chapitreId: ch.id, questions: questions, portee: portee)),
    );
    // Idée 7 : le test est fini, la tâche se coche toute seule.
    if (stockage.donnees.testFiniDepuis(ch.id, depart) && !t.faiteLe(auj)) {
      await stockage.changer((_) => t.cocher(auj, true));
      if (context.mounted) message(context, '« ${t.titre} » cochée.');
    }
  }

  /// Idée 3 : les chapitres du contrôle, chacun avec son test. La tâche se
  /// coche quand chaque chapitre a eu un test fini aujourd'hui.
  Future<void> _ouvrirControle(BuildContext context, Tache t, Controle ctrl, DateTime auj) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListenableBuilder(
        listenable: stockage,
        builder: (ctx, _) {
          final d = stockage.donnees;
          final m = d.matiere(ctrl.matiereId);
          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  title: Text('Contrôle de ${m?.nom ?? '?'}'),
                  subtitle: Text('${texteDateCourte(ctrl.date)} (${texteDans(ctrl.date)})'),
                ),
                for (final id in ctrl.chapitreIds)
                  if (d.chapitre(id) case final c?)
                    ListTile(
                      leading: Pastille(d.couleurChapitre(c.id)),
                      title: Text(c.titre),
                      subtitle: Text(d.testFiniDepuis(c.id, auj)
                          ? "Testé aujourd'hui : ${texteNote(d.derniereNote(c.id))}"
                          : 'Dernier test : ${texteNote(d.derniereNote(c.id))}'),
                      trailing: FilledButton.tonal(
                        onPressed: d.questionsDe(c.id).isEmpty
                            ? null
                            : () async {
                                await Navigator.push(
                                  ctx,
                                  MaterialPageRoute(
                                      builder: (_) => EcranTest(
                                          stockage: stockage,
                                          chapitreId: c.id,
                                          questions: stockage.donnees.questionsDe(c.id))),
                                );
                                final dd = stockage.donnees;
                                final tous = ctrl.chapitreIds
                                    .where((id) => dd.chapitre(id) != null)
                                    .every((id) => dd.testFiniDepuis(id, auj));
                                if (tous && !t.faiteLe(auj)) {
                                  await stockage.changer((_) => t.cocher(auj, true));
                                  if (ctx.mounted) {
                                    Navigator.pop(ctx);
                                    if (context.mounted) {
                                      message(context, '« ${t.titre} » cochée.');
                                    }
                                  }
                                }
                              },
                        child: const Text('Tester'),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _ouvrirLien(BuildContext context, String lien) async {
    var texte = lien.trim();
    if (!texte.contains('://')) texte = 'https://$texte';
    final uri = Uri.tryParse(texte);
    var ok = false;
    try {
      ok = uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && context.mounted) message(context, "Impossible d'ouvrir ce lien : $lien");
  }
}
