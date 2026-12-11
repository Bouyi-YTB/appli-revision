import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'outils.dart';

/// Le test cours caché : une question à la fois, réponse sur la feuille,
/// puis on montre la correction et l'élève dit juste / à moitié / faux.
class EcranTest extends StatefulWidget {
  final Stockage stockage;
  final SeanceDeTest seance;
  const EcranTest({super.key, required this.stockage, required this.seance});

  @override
  State<EcranTest> createState() => _EcranTestState();
}

class _EcranTestState extends State<EcranTest> {
  bool _reponseVisible = false;

  /// Chronomètre du temps de réflexion sur la question affichée.
  final Stopwatch _chrono = Stopwatch()..start();
  Duration? _duree;

  /// Nombre de réponses déjà écrites dans le journal.
  int _dejaEnregistres = 0;

  SeanceDeTest get s => widget.seance;

  /// Écrit dans le journal les réponses pas encore enregistrées.
  Future<void> _enregistrer() async {
    final nouveaux = s.essais.skip(_dejaEnregistres).toList();
    if (nouveaux.isEmpty) return;
    _dejaEnregistres = s.essais.length;
    await widget.stockage.changer((d) => d.ajouterEssais(nouveaux));
  }

  void _repondre(Resultat r) {
    setState(() {
      s.repondre(r, duree: _duree);
      _reponseVisible = false;
      _duree = null;
      _chrono
        ..reset()
        ..start();
    });
    // Chaque passage fini est enregistré tout de suite, pour ne rien perdre.
    if (s.passageFini) _enregistrer();
  }

  Future<void> _quitter() async {
    final premierPassageEnCours = !s.enReprise && !s.passageFini;
    if (premierPassageEnCours && s.essais.isNotEmpty) {
      final garder = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Arrêter le test ?'),
          content: const Text('Tu n\'as pas fini le premier passage. '
              'Garder ces réponses dans ton historique ? La note ne portera que sur ce que tu as fait.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Continuer')),
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ne pas garder')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Garder')),
          ],
        ),
      );
      if (garder == null) return;
      if (garder) await _enregistrer();
    } else if (!premierPassageEnCours) {
      await _enregistrer();
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _quitter();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.enReprise ? 'Reprise ${s.passage - 1}' : 'Test cours caché'),
          leading: IconButton(icon: const Icon(Icons.close), onPressed: _quitter),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: s.passageFini ? _fin(context) : _question(context),
          ),
        ),
      ),
    );
  }

  Widget _question(BuildContext context) {
    final q = s.questionActuelle;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(value: (s.rang - 1) / s.nombreDansCePassage),
        const SizedBox(height: 8),
        Text('Question ${s.rang} sur ${s.nombreDansCePassage}', style: theme.textTheme.bodySmall),
        const SizedBox(height: 24),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(q.enonce, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 32),
                if (!_reponseVisible)
                  Text('Écris ta réponse sur ta feuille, puis regarde la correction.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor))
                else
                  Card(
                    color: theme.colorScheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SelectableText(q.reponse, style: theme.textTheme.titleMedium),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (!_reponseVisible)
          FilledButton(
            onPressed: () => setState(() {
              _duree = _chrono.elapsed;
              _reponseVisible = true;
            }),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            child: const Text('Voir la correction'),
          )
        else ...[
          Text('Compare avec ta feuille. Tu avais :', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Row(children: [
            _bouton('Faux', Colors.red, Resultat.faux),
            const SizedBox(width: 8),
            _bouton('À moitié', Colors.orange, Resultat.moitie),
            const SizedBox(width: 8),
            _bouton('Juste', Colors.green, Resultat.juste),
          ]),
        ],
      ],
    );
  }

  Widget _bouton(String texte, Color couleur, Resultat r) => Expanded(
        child: FilledButton(
          onPressed: () => _repondre(r),
          style: FilledButton.styleFrom(
              backgroundColor: couleur,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56)),
          child: Text(texte),
        ),
      );

  Widget _fin(BuildContext context) {
    final theme = Theme.of(context);
    final note = s.notePremierPassage!;
    final chapitre = widget.stockage.donnees.chapitre(s.chapitreId);
    final objectif = widget.stockage.donnees.matiere(chapitre?.matiereId ?? '')?.objectif ?? 10;

    final aReprendre = s.aReprendre.length;
    final matiere = widget.stockage.donnees.matiere(chapitre?.matiereId ?? '');
    final limite = matiere?.limiteRouge ?? 10;
    final notionsFaibles = [
      for (final e in s.notesDesNotions.entries)
        if (e.key != null && e.value < objectif)
          (widget.stockage.donnees.notion(e.key!)?.titre ?? '?', e.value),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return ListView(
      children: [
        const SizedBox(height: 16),
        Text('Premier passage', textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Pastille(couleurPour(note, objectif, limiteRouge: limite)),
          const SizedBox(width: 12),
          Text(texteNote(note), style: theme.textTheme.displayMedium),
        ]),
        const SizedBox(height: 8),
        Text('C\'est cette note qui compte : elle mesure ce que tu sais vraiment, '
            'avant d\'avoir vu les corrections.',
            textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        if (notionsFaibles.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Notions sous ton objectif :', style: theme.textTheme.titleSmall),
          for (final (titre, n) in notionsFaibles)
            Row(children: [
              Pastille(couleurPour(n, objectif, limiteRouge: limite), taille: 12),
              const SizedBox(width: 8),
              Expanded(child: Text(titre)),
              Text(texteNote(n)),
            ]),
        ],
        const SizedBox(height: 24),
        if (aReprendre > 0)
          Text(
            s.enReprise
                ? 'Encore $aReprendre question(s) pas juste(s) dans cette reprise.'
                : '$aReprendre question(s) à reprendre.',
            textAlign: TextAlign.center,
          )
        else
          Text(s.enReprise ? 'Tout est juste maintenant. Bravo.' : 'Tout juste du premier coup !',
              textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 24),
        if (aReprendre > 0)
          FilledButton(
            onPressed: () => setState(() {
              s.lancerReprise();
              _chrono
                ..reset()
                ..start();
            }),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            child: Text('Reprendre les $aReprendre erreur(s)'),
          ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _quitter,
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          child: const Text('Terminer'),
        ),
      ],
    );
  }
}
