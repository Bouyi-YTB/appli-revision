import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'bandeaux.dart';
import 'outils.dart';
import 'tache.dart';
import 'test.dart';

/// Premier écran : quoi faire maintenant (parcours validé le 10 déc.).
///
/// De haut en bas : filtres « Où es-tu ? » et « Combien de temps ? »,
/// Minimum du jour, Si j'ai le temps (replié tant que le minimum n'est pas
/// fini), Pas faisable maintenant (replié), Fait aujourd'hui (replié).
class EcranAujourdhui extends StatelessWidget {
  final Stockage stockage;

  /// Pour les tests : le jour affiché (sinon, aujourd'hui).
  final DateTime? jour;

  const EcranAujourdhui({super.key, required this.stockage, this.jour});

  static const _temps = [15, 30, 60, dureePlus];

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
        // « Plus » = pas de limite de temps.
        final minutes = r.filtreMinutes == dureePlus ? null : r.filtreMinutes;
        final j = journee(d.taches, auj, ou: r.filtreLieu, minutes: minutes);
        final siTempsOuvert = j.minimumFini;
        return Scaffold(
          appBar: AppBar(
            title: const Text("Aujourd'hui"),
            actions: [MenuSauvegarde(stockage: stockage)],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _ouvrir(context),
            icon: const Icon(Icons.add),
            label: const Text('Tâche'),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Bandeaux(stockage: stockage),
              _titreFiltre(context, 'Où es-tu ?'),
              _chips<Lieu>(
                context,
                valeurs: Lieu.values,
                choisi: r.filtreLieu,
                libelle: (l) => l.libelle,
                choisir: (l) => stockage.changer((d) => d.reglages.filtreLieu = l),
              ),
              _titreFiltre(context, 'Combien de temps ?'),
              _chips<int>(
                context,
                valeurs: _temps,
                choisi: r.filtreMinutes,
                libelle: (m) => m == dureePlus ? 'Plus' : texteDuree(m),
                choisir: (m) => stockage.changer((d) => d.reglages.filtreMinutes = m),
              ),
              _titreBloc(context, 'Minimum du jour'),
              if (j.minimum.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    d.taches.isEmpty
                        ? 'Ajoute ta première tâche avec le bouton en bas.'
                        : j.minimumFini
                            ? 'Minimum du jour fini.'
                            : 'Rien de faisable ici pour le minimum : regarde « Pas faisable maintenant ».',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              for (final t in j.minimum) _ligne(context, d, t, auj),
              _repli(
                context,
                titre: "Si j'ai le temps (${j.siTemps.length})",
                ouvert: siTempsOuvert,
                enfants: [for (final t in j.siTemps) _ligne(context, d, t, auj)],
              ),
              _repli(
                context,
                titre: 'Pas faisable maintenant (${j.pasFaisable.length})',
                ouvert: false,
                enfants: [
                  for (final t in j.pasFaisable)
                    _ligne(context, d, t, auj,
                        raison: t.raisonPasFaisable(r.filtreLieu, minutes)),
                ],
              ),
              if (j.faites.isNotEmpty)
                _repli(
                  context,
                  titre: "Fait aujourd'hui (${j.faites.length})",
                  ouvert: false,
                  enfants: [for (final t in j.faites) _ligne(context, d, t, auj, faite: true)],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _titreFiltre(BuildContext context, String texte) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(texte,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );

  /// Rangée de boutons. Un 2e appui sur le bouton choisi enlève le filtre.
  Widget _chips<T>(
    BuildContext context, {
    required List<T> valeurs,
    required T? choisi,
    required String Function(T) libelle,
    required void Function(T?) choisir,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(
          spacing: 8,
          children: [
            for (final v in valeurs)
              ChoiceChip(
                label: Text(libelle(v)),
                selected: v == choisi,
                onSelected: (oui) => choisir(oui ? v : null),
              ),
          ],
        ),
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

  /// « 30 min · Chez moi · pour demain · il faut : cahier de maths »
  String _details(Donnees d, Tache t, DateTime auj) {
    final morceaux = <String>[texteDuree(t.dureeMin), t.lieu.libelle, _texteEcheance(t, auj)];
    if (t.ilFaut.isNotEmpty) morceaux.add('il faut : ${t.ilFaut.join(', ')}');
    return morceaux.join(' · ');
  }

  String _texteEcheance(Tache t, DateTime auj) {
    const jours = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
    switch (t.repetition) {
      case Repetition.chaqueJour:
        return 'chaque jour';
      case Repetition.chaqueSemaine:
        return 'chaque ${jours[t.echeance.weekday - 1]}';
      case Repetition.jamais:
        final n = t.echeance.difference(auj).inDays;
        if (n < -1) return 'en retard (${texteDateCourte(t.echeance)})';
        if (n == -1) return 'en retard (hier)';
        if (n == 0) return "aujourd'hui";
        if (n == 1) return 'pour demain';
        return 'pour ${texteDateCourte(t.echeance)}';
    }
  }

  Widget _ligne(BuildContext context, Donnees d, Tache t, DateTime auj,
      {String? raison, bool faite = false}) {
    final ch = t.chapitreId == null ? null : d.chapitre(t.chapitreId!);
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
                      Text('Pas faisable : $raison',
                          style: TextStyle(fontSize: 12.5, color: couleurs.error)),
                    if (ch != null && !faite)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.play_arrow, size: 18),
                          label: Text('Lancer le test : ${ch.titre}'),
                          style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              textStyle: const TextStyle(fontSize: 13)),
                          onPressed: () => _lancerTest(context, d, ch),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: faite ? 'Marquer pas faite' : 'Marquer faite',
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

  void _lancerTest(BuildContext context, Donnees d, Chapitre ch) {
    final questions = d.questionsDe(ch.id);
    if (questions.isEmpty) {
      message(context, "« ${ch.titre} » n'a pas encore de questions.");
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) =>
              EcranTest(stockage: stockage, chapitreId: ch.id, questions: questions)),
    );
  }
}
