import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'outils.dart';
import 'test.dart';

const _exempleFiche = '''# Les croisades
Qui lance l'appel en 1095, et où ? | Le pape Urbain II, au concile de Clermont
# La Reconquista
Jusqu'à quand dure-t-elle ? | 1492''';

class EcranChapitre extends StatefulWidget {
  final Stockage stockage;
  final String chapitreId;
  const EcranChapitre({super.key, required this.stockage, required this.chapitreId});

  @override
  State<EcranChapitre> createState() => _EcranChapitreState();
}

class _EcranChapitreState extends State<EcranChapitre> {
  Stockage get stockage => widget.stockage;
  String get chapitreId => widget.chapitreId;

  /// Réponses cachées par défaut : les relire juste avant le test donne
  /// l'illusion de savoir (« Ne pas relire juste avant un test », 4,7/5).
  bool _reponsesVisibles = false;

  // ---------- Notions ----------

  Future<void> _notion(BuildContext context, {Notion? existante}) async {
    final r = await showDialog<(String, TypeNotion?)>(
      context: context,
      builder: (_) => _DialogueNotion(titre: existante?.titre, type: existante?.type),
    );
    if (r == null || r.$1.isEmpty) return;
    await stockage.changer((d) {
      if (existante == null) {
        d.ajouterNotion(chapitreId, r.$1, type: r.$2);
      } else {
        existante.titre = r.$1;
        existante.type = r.$2;
      }
    });
  }

  Future<void> _supprimerNotion(BuildContext context, Notion n) async {
    final ok = await confirmer(context, 'Supprimer la notion « ${n.titre} » ?',
        'Ses questions restent dans le chapitre, rangées dans « Sans notion ».');
    if (ok) await stockage.changer((d) => d.supprimerNotion(n.id));
  }

  // ---------- Questions ----------

  Future<void> _question(BuildContext context, {Question? existante, String? notionId}) async {
    final r = await showDialog<_QuestionSaisie>(
      context: context,
      builder: (_) => _DialogueQuestion(
        notions: stockage.donnees.notionsDe(chapitreId),
        enonce: existante?.enonce,
        reponse: existante?.reponse,
        notionId: existante?.notionId ?? notionId,
      ),
    );
    if (r == null || r.enonce.isEmpty || r.reponse.isEmpty) return;
    await stockage.changer((d) {
      if (existante == null) {
        d.ajouterQuestion(chapitreId, r.enonce, r.reponse, notionId: r.notionId);
      } else {
        existante
          ..enonce = r.enonce
          ..reponse = r.reponse
          ..notionId = r.notionId;
      }
    });
  }

  Future<void> _collerFiche(BuildContext context) async {
    final r = await demanderTextes(context,
        titre: 'Coller la fiche ou des questions',
        libelles: [
          'Titres en « # » = notions. Questions : question | réponse\n\nExemple :\n$_exempleFiche'
        ],
        multiligne: [true],
        bouton: 'Ajouter');
    if (r == null || r[0].isEmpty) return;
    final fiche = lireFiche(r[0]);
    late ({int notionsCreees, int questionsAjoutees, int doublons}) bilan;
    await stockage.changer((d) => bilan = d.importerFiche(chapitreId, fiche));
    if (!context.mounted) return;
    var texte = '${bilan.notionsCreees} notion(s) créée(s), ${bilan.questionsAjoutees} question(s) ajoutée(s).';
    if (bilan.doublons > 0) {
      texte += ' ${bilan.doublons} question(s) déjà présente(s), pas ajoutée(s).';
    }
    if (fiche.lignesIgnorees.isNotEmpty) {
      texte += ' ${fiche.lignesIgnorees.length} ligne(s) de texte ignorée(s) '
          '(ni titre « # », ni « question | réponse »).';
    }
    message(context, texte);
  }

  Future<void> _supprimerQuestion(BuildContext context, Question q) async {
    final ok = await confirmer(context, 'Supprimer cette question ?', q.enonce);
    if (ok) await stockage.changer((d) => d.supprimerQuestion(q.id));
  }

  // ---------- Chapitre ----------

  Future<void> _renommer(BuildContext context, Chapitre c) async {
    final r = await demanderTextes(context,
        titre: 'Renommer le chapitre', libelles: ['Titre'], valeurs: [c.titre]);
    if (r == null || r[0].isEmpty) return;
    await stockage.changer((_) => c.titre = r[0]);
  }

  Future<void> _supprimerChapitre(BuildContext context, Chapitre c) async {
    final ok = await confirmer(context, 'Supprimer « ${c.titre} » ?',
        'Ses notions, questions et tous ses résultats de tests seront effacés.');
    if (!ok) return;
    await stockage.changer((d) => d.supprimerChapitre(c.id));
    if (context.mounted) Navigator.pop(context);
  }

  void _lancerTest(BuildContext context, List<Question> questions) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EcranTest(stockage: stockage, chapitreId: chapitreId, questions: questions),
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
        final notions = d.notionsDe(c.id);
        final sansNotion = questions.where((q) => q.notionId == null).toList();
        final seances = d.seancesDe(c.id).reversed.toList();
        final controles = d.controlesDuChapitre(c.id);
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: Text(c.titre),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) => switch (v) {
                  'renommer' => _renommer(context, c),
                  'supprimer' => _supprimerChapitre(context, c),
                  _ => null,
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'renommer', child: Text('Renommer')),
                  PopupMenuItem(value: 'supprimer', child: Text('Supprimer le chapitre')),
                ],
              ),
            ],
          ),
          // Le bouton de test est en bas, sous le pouce : c'est l'action
          // principale de la page (« Se tester bat relire », preuve 5/5).
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton.icon(
                onPressed: questions.isEmpty ? null : () => _lancerTest(context, questions),
                icon: const Icon(Icons.visibility_off),
                label: Text('Test cours caché (${questions.length} questions)'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Row(children: [
                Pastille(d.couleurChapitre(c.id)),
                const SizedBox(width: 8),
                Expanded(child: Text('Dernier test : ${texteNote(d.derniereNote(c.id))}')),
              ]),
              for (final ctrl in controles)
                if (ctrl.note == null && !ctrl.date.isBefore(DateTime.now().subtract(const Duration(days: 1))))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('Contrôle ${texteDans(ctrl.date)} (${texteDateCourte(ctrl.date)})',
                        style: TextStyle(color: theme.colorScheme.primary)),
                  ),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: Text('Notions et questions', style: theme.textTheme.titleMedium)),
                IconButton(
                  tooltip: _reponsesVisibles ? 'Cacher les réponses' : 'Afficher les réponses',
                  icon: Icon(_reponsesVisibles ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _reponsesVisibles = !_reponsesVisibles),
                ),
                TextButton.icon(
                    onPressed: () => _collerFiche(context),
                    icon: const Icon(Icons.content_paste),
                    label: const Text('Coller')),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.add),
                  tooltip: 'Ajouter',
                  onSelected: (v) => v == 'notion' ? _notion(context) : _question(context),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'notion', child: Text('Ajouter une notion')),
                    PopupMenuItem(value: 'question', child: Text('Ajouter une question')),
                  ],
                ),
              ]),
              if (questions.isEmpty && notions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Le plus rapide : « Coller » ta fiche de chapitre. Chaque titre « # » '
                      'devient une notion, et chaque ligne « question | réponse » une question '
                      'rangée sous ce titre.\n\nExemple :\n$_exempleFiche'),
                ),
              for (final n in notions) _blocNotion(context, d, n),
              if (sansNotion.isNotEmpty)
                _blocQuestions(context, 'Sans notion', null, sansNotion, null),
              const SizedBox(height: 24),
              Text('Historique des tests', style: theme.textTheme.titleMedium),
              if (seances.isEmpty)
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8), child: Text('Aucun test encore.')),
              for (final s in seances)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Pastille(couleurPour(s.note, d.matiere(c.matiereId)?.objectif ?? 10,
                      limiteRouge: d.matiere(c.matiereId)?.limiteRouge ?? 10)),
                  title: Text(!s.complet
                      ? '${texteDate(s.date)} : test arrêté (ne compte pas)'
                      : switch (s.portee) {
                          Portee.chapitre => '${texteDate(s.date)} : ${texteNote(s.note)}',
                          Portee.notions =>
                            '${texteDate(s.date)} : ${texteNote(s.note)} (notions choisies, compte pour elles seulement)',
                          Portee.erreurs =>
                            '${texteDate(s.date)} : ${texteNote(s.note)} (mes erreurs, ne compte pas)',
                        }),
                  subtitle: Text('${s.nombreQuestions} questions · ${s.reprises} reprise(s)'
                      '${s.notionsRatees.isEmpty ? '' : '\nÀ revoir : ${s.notionsRatees.map((id) => d.notion(id)?.titre ?? '?').join(', ')}'}'),
                ),
              for (final f in d.feuillesDe(c.id).reversed)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.edit_note),
                  title: Text('${texteDate(f.date)} : feuille blanche, '
                      '${f.notionsEcrites.length} notion(s) sur '
                      '${f.notionsEcrites.length + f.notionsOubliees.length}'),
                  subtitle: f.notionsOubliees.isEmpty
                      ? null
                      : Text('Oubliées : ${f.notionsOubliees.map((id) => d.notion(id)?.titre ?? '?').join(', ')}'),
                ),
              if (d.causesDuChapitre(c.id).isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Tes erreurs dans ce chapitre : '
                      '${d.causesDuChapitre(c.id).entries.map((e) => '${e.key.libelle} × ${e.value}').join(' · ')}'),
                ),
              const SizedBox(height: 8),
              Text('Les dates de contrôle et tes vraies notes se mettent dans la page de la matière.',
                  style: theme.textTheme.bodySmall),
            ],
          ),
        );
      },
    );
  }

  Widget _blocNotion(BuildContext context, Donnees d, Notion n) {
    final note = d.derniereNoteNotion(n.id);
    return _blocQuestions(
      context,
      n.titre,
      texteNote(note),
      d.questionsDeNotion(n.id),
      n,
      couleur: d.couleurNotion(n.id),
    );
  }

  Widget _blocQuestions(BuildContext context, String titre, String? sousTitre,
      List<Question> questions, Notion? notion,
      {Couleur couleur = Couleur.gris}) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ExpansionTile(
        leading: notion == null ? const Icon(Icons.help_outline) : Pastille(couleur),
        title: Text(titre),
        subtitle: Text([?sousTitre, '${questions.length} question(s)'].join(' · ')),
        children: [
          for (final q in questions)
            ListTile(
              title: Text(q.enonce),
              subtitle: _reponsesVisibles
                  ? Text(q.reponse, maxLines: 2, overflow: TextOverflow.ellipsis)
                  : null,
              onTap: () => _question(context, existante: q),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _supprimerQuestion(context, q),
              ),
            ),
          OverflowBar(alignment: MainAxisAlignment.end, children: [
            if (notion != null) ...[
              TextButton(onPressed: () => _supprimerNotion(context, notion), child: const Text('Supprimer')),
              TextButton(onPressed: () => _notion(context, existante: notion), child: const Text('Modifier')),
            ],
            TextButton.icon(
              onPressed: () => _question(context, notionId: notion?.id),
              icon: const Icon(Icons.add),
              label: const Text('Question'),
            ),
          ]),
        ],
      ),
    );
  }
}

class _DialogueNotion extends StatefulWidget {
  final String? titre;
  final TypeNotion? type;
  const _DialogueNotion({this.titre, this.type});

  @override
  State<_DialogueNotion> createState() => _DialogueNotionState();
}

class _DialogueNotionState extends State<_DialogueNotion> {
  late final _titre = TextEditingController(text: widget.titre ?? '');
  late final TypeNotion? _type = widget.type;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titre == null ? 'Nouvelle notion' : 'Modifier la notion'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: _titre,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
              labelText: 'Titre (ex. Les croisades)', border: OutlineInputBorder()),
        ),
        // Le type de notion n'est pas demandé tant qu'il ne change rien
        // (il servira à choisir la méthode à l'étape 6). Il est gardé s'il existe.
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          onPressed: () => Navigator.pop(context, (_titre.text.trim(), _type)),
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}

class _QuestionSaisie {
  final String enonce;
  final String reponse;
  final String? notionId;
  const _QuestionSaisie(this.enonce, this.reponse, this.notionId);
}

class _DialogueQuestion extends StatefulWidget {
  final List<Notion> notions;
  final String? enonce;
  final String? reponse;
  final String? notionId;
  const _DialogueQuestion({required this.notions, this.enonce, this.reponse, this.notionId});

  @override
  State<_DialogueQuestion> createState() => _DialogueQuestionState();
}

class _DialogueQuestionState extends State<_DialogueQuestion> {
  late final _enonce = TextEditingController(text: widget.enonce ?? '');
  late final _reponse = TextEditingController(text: widget.reponse ?? '');
  late String? _notionId = widget.notionId;

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String l) => InputDecoration(labelText: l, border: const OutlineInputBorder());
    return AlertDialog(
      title: Text(widget.enonce == null ? 'Nouvelle question' : 'Modifier la question'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String?>(
            initialValue: _notionId,
            isExpanded: true,
            decoration: deco('Notion'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Sans notion')),
              for (final n in widget.notions)
                DropdownMenuItem(value: n.id, child: Text(n.titre, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _notionId = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _enonce,
            autofocus: true,
            minLines: 2,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: deco('Question'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reponse,
            minLines: 2,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: deco('Réponse (comme dans ton cours)'),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          onPressed: () => Navigator.pop(
              context, _QuestionSaisie(_enonce.text.trim(), _reponse.text.trim(), _notionId)),
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
