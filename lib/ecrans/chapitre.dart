import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'outils.dart';
import 'test.dart';

class EcranChapitre extends StatelessWidget {
  final Stockage stockage;
  final String chapitreId;
  const EcranChapitre({super.key, required this.stockage, required this.chapitreId});

  Future<void> _ajouterQuestion(BuildContext context) async {
    final r = await demanderTextes(context,
        titre: 'Nouvelle question',
        libelles: ['Question', 'Réponse (comme dans ton cours)'],
        multiligne: [true, true]);
    if (r == null || r[0].isEmpty || r[1].isEmpty) return;
    await stockage.changer((d) => d.ajouterQuestion(chapitreId, r[0], r[1]));
  }

  Future<void> _collerQuestions(BuildContext context) async {
    final r = await demanderTextes(context,
        titre: 'Coller plusieurs questions',
        libelles: ['Une par ligne :  question | réponse'],
        multiligne: [true],
        bouton: 'Ajouter');
    if (r == null || r[0].isEmpty) return;
    final lu = lireQuestionsCollees(r[0]);
    await stockage.changer((d) {
      for (final (q, rep) in lu.questions) {
        d.ajouterQuestion(chapitreId, q, rep);
      }
    });
    if (!context.mounted) return;
    var texte = '${lu.questions.length} question(s) ajoutée(s).';
    if (lu.lignesSansReponse.isNotEmpty) {
      texte += ' Lignes ignorées (pas de « | ») : ${lu.lignesSansReponse.join(', ')}.';
    }
    message(context, texte);
  }

  Future<void> _modifierQuestion(BuildContext context, Question q) async {
    final r = await demanderTextes(context,
        titre: 'Modifier la question',
        libelles: ['Question', 'Réponse'],
        valeurs: [q.enonce, q.reponse],
        multiligne: [true, true]);
    if (r == null || r[0].isEmpty || r[1].isEmpty) return;
    await stockage.changer((_) {
      q.enonce = r[0];
      q.reponse = r[1];
    });
  }

  Future<void> _supprimerQuestion(BuildContext context, Question q) async {
    final ok = await confirmer(context, 'Supprimer cette question ?', q.enonce);
    if (ok) await stockage.changer((d) => d.supprimerQuestion(q.id));
  }

  Future<void> _modifierChapitre(BuildContext context, Chapitre c) async {
    final r = await demanderTextes(context,
        titre: 'Renommer le chapitre', libelles: ['Titre'], valeurs: [c.titre]);
    if (r == null || r[0].isEmpty) return;
    await stockage.changer((_) => c.titre = r[0]);
  }

  Future<void> _supprimerChapitre(BuildContext context, Chapitre c) async {
    final ok = await confirmer(context, 'Supprimer « ${c.titre} » ?',
        'Ses questions et tous ses résultats de tests seront effacés.');
    if (!ok) return;
    await stockage.changer((d) => d.supprimerChapitre(c.id));
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _saisirNoteReelle(BuildContext context) async {
    final r = await demanderTextes(context,
        titre: 'Ta vraie note au contrôle',
        libelles: ['Note', 'Sur'],
        valeurs: ['', '20'],
        claviers: [
          const TextInputType.numberWithOptions(decimal: true),
          const TextInputType.numberWithOptions(decimal: true),
        ]);
    if (r == null) return;
    final note = lireNombre(r[0]);
    final sur = lireNombre(r[1]);
    if (note == null || sur == null || sur <= 0 || note < 0 || note > sur) {
      if (context.mounted) message(context, 'Note impossible.');
      return;
    }
    await stockage.changer((d) => d.ajouterNoteReelle(chapitreId, note, sur: sur));
  }

  void _lancerTest(BuildContext context, List<Question> questions) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EcranTest(
          stockage: stockage,
          seance: SeanceDeTest(chapitreId: chapitreId, questions: questions),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: stockage,
      builder: (context, _) {
        final d = stockage.donnees;
        final c = d.chapitre(chapitreId);
        if (c == null) return const Scaffold();
        final questions = d.questionsDe(c.id);
        final seances = d.seancesDe(c.id).reversed.toList();
        final notes = d.notesReellesDe(c.id).reversed.toList();
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: Text(c.titre),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) => switch (v) {
                  'renommer' => _modifierChapitre(context, c),
                  'supprimer' => _supprimerChapitre(context, c),
                  'note' => _saisirNoteReelle(context),
                  _ => null,
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'note', child: Text('Saisir ma vraie note')),
                  PopupMenuItem(value: 'renommer', child: Text('Renommer')),
                  PopupMenuItem(value: 'supprimer', child: Text('Supprimer le chapitre')),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              FilledButton.icon(
                onPressed: questions.isEmpty ? null : () => _lancerTest(context, questions),
                icon: const Icon(Icons.visibility_off),
                label: Text('Test cours caché (${questions.length} questions)'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Pastille(d.couleurChapitre(c.id)),
                const SizedBox(width: 8),
                Text('Dernier test : ${texteNote(d.derniereNote(c.id))}'),
              ]),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: Text('Questions', style: theme.textTheme.titleMedium)),
                TextButton.icon(
                    onPressed: () => _collerQuestions(context),
                    icon: const Icon(Icons.content_paste),
                    label: const Text('Coller')),
                TextButton.icon(
                    onPressed: () => _ajouterQuestion(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter')),
              ]),
              if (questions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('Ajoute des questions une par une, ou colle-les toutes '
                      'd\'un coup (une par ligne : question | réponse).'),
                ),
              for (final q in questions)
                Card(
                  child: ListTile(
                    title: Text(q.enonce),
                    subtitle: Text(q.reponse, maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => _modifierQuestion(context, q),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _supprimerQuestion(context, q),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              Text('Historique des tests', style: theme.textTheme.titleMedium),
              if (seances.isEmpty)
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8), child: Text('Aucun test encore.')),
              for (final s in seances)
                ListTile(
                  dense: true,
                  leading: Pastille(couleurPour(s.note, d.matiere(c.matiereId)?.objectif ?? 10)),
                  title: Text('${texteDate(s.date)} : ${texteNote(s.note)}'),
                  subtitle: Text('${s.nombreQuestions} questions · '
                      '${s.reprises} reprise(s) après le premier passage'),
                ),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Vraies notes', style: theme.textTheme.titleMedium),
                for (final n in notes)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.school_outlined),
                    title: Text('${texteDate(n.date)} : ${_nombre(n.note)}/${_nombre(n.sur)}'),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _nombre(double x) =>
      x == x.roundToDouble() ? x.toStringAsFixed(0) : x.toString().replaceAll('.', ',');
}
