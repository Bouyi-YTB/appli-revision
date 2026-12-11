import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'chapitre.dart';
import 'outils.dart';

class EcranMatiere extends StatelessWidget {
  final Stockage stockage;
  final String matiereId;
  const EcranMatiere({super.key, required this.stockage, required this.matiereId});

  static const _nombre = TextInputType.numberWithOptions(decimal: true);

  Future<void> _modifier(BuildContext context, Matiere m) async {
    final r = await demanderTextes(context,
        titre: 'Modifier la matière',
        libelles: ['Nom', 'Ton objectif sur 20', 'Coefficient', 'Limite du rouge sur 20'],
        valeurs: [
          m.nom,
          texteNombre(m.objectif),
          texteNombre(m.coefficient),
          texteNombre(m.limiteRouge),
        ],
        claviers: [TextInputType.text, _nombre, _nombre, _nombre]);
    if (r == null || r[0].isEmpty) return;
    final objectif = lireNombre(r[1]);
    final coef = lireNombre(r[2]);
    final limite = lireNombre(r[3]);
    String? erreur;
    if (objectif == null || objectif < 0 || objectif > 20) {
      erreur = "L'objectif doit être entre 0 et 20.";
    } else if (coef == null || coef <= 0) {
      erreur = 'Le coefficient doit être plus grand que 0.';
    } else if (limite == null || limite < 0 || limite > objectif) {
      erreur = "La limite du rouge doit être entre 0 et ton objectif.";
    }
    if (erreur != null) {
      if (context.mounted) message(context, erreur);
      return;
    }
    await stockage.changer((_) {
      m.nom = r[0];
      m.objectif = objectif!;
      m.coefficient = coef!;
      m.limiteRouge = limite!;
    });
  }

  Future<void> _supprimer(BuildContext context, Matiere m) async {
    final ok = await confirmer(context, 'Supprimer ${m.nom} ?',
        'Ses chapitres, notions, questions, contrôles et résultats de tests seront effacés.');
    if (!ok) return;
    await stockage.changer((d) => d.supprimerMatiere(m.id));
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _ajouterChapitre(BuildContext context) async {
    final r = await demanderTextes(context,
        titre: 'Nouveau chapitre', libelles: ['Titre (ex. La Méditerranée médiévale)']);
    if (r == null || r[0].isEmpty) return;
    late Chapitre c;
    await stockage.changer((d) => c = d.ajouterChapitre(matiereId, r[0]));
    // On ouvre tout de suite le chapitre, pour coller sa fiche.
    if (context.mounted) {
      await Navigator.push(context,
          MaterialPageRoute(builder: (_) => EcranChapitre(stockage: stockage, chapitreId: c.id)));
    }
  }

  Future<void> _controle(BuildContext context, {Controle? existant}) async {
    final d = stockage.donnees;
    final chapitres = d.chapitresDe(matiereId).toList();
    final r = await showDialog<(DateTime, List<String>)>(
      context: context,
      builder: (_) => _DialogueControle(
        chapitres: chapitres,
        date: existant?.date,
        coches: existant?.chapitreIds,
      ),
    );
    if (r == null) return;
    await stockage.changer((d) {
      if (existant == null) {
        d.ajouterControle(matiereId, r.$1, r.$2);
      } else {
        existant.date = r.$1;
        existant.chapitreIds = r.$2;
      }
    });
  }

  Future<void> _noter(BuildContext context, Controle c) async {
    final r = await demanderTextes(context,
        titre: 'Ta vraie note au contrôle',
        libelles: ['Note', 'Sur'],
        valeurs: [c.note == null ? '' : texteNombre(c.note!), texteNombre(c.sur)],
        claviers: [_nombre, _nombre]);
    if (r == null) return;
    final note = lireNombre(r[0]);
    final sur = lireNombre(r[1]);
    if (note == null || sur == null || sur <= 0 || note < 0 || note > sur) {
      if (context.mounted) message(context, 'Note impossible.');
      return;
    }
    await stockage.changer((d) => d.noterControle(c.id, note, sur: sur));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: stockage,
      builder: (context, _) {
        final d = stockage.donnees;
        final m = d.matiere(matiereId);
        if (m == null) return const Scaffold();
        final chapitres = d.chapitresDe(m.id).toList();
        final controles = d.controlesDe(m.id);
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: Text(m.nom),
            actions: [
              IconButton(
                  tooltip: 'Modifier',
                  icon: const Icon(Icons.edit),
                  onPressed: () => _modifier(context, m)),
              IconButton(
                  tooltip: 'Supprimer',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _supprimer(context, m)),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _ajouterChapitre(context),
            icon: const Icon(Icons.add),
            label: const Text('Chapitre'),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Objectif ${texteNote(m.objectif)} · coef ${texteNombre(m.coefficient)}. '
                  'Vert = objectif atteint au dernier test, orange = entre '
                  '${texteNombre(m.limiteRouge)} et ton objectif, rouge = sous '
                  '${texteNombre(m.limiteRouge)}, gris = jamais testé.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              _titre(context, 'Chapitres'),
              if (chapitres.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Pas encore de chapitre.'),
                ),
              for (final c in chapitres)
                ListTile(
                  leading: Pastille(d.couleurChapitre(c.id)),
                  title: Text(c.titre),
                  subtitle: Text('${d.notionsDe(c.id).length} notion(s) · '
                      '${d.questionsDe(c.id).length} question(s) · '
                      'dernier test : ${texteNote(d.derniereNote(c.id))}'),
                  trailing: Wrap(spacing: 3, children: [
                    for (final n in d.notionsDe(c.id).take(8)) Pastille(d.couleurNotion(n.id), taille: 10),
                  ]),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => EcranChapitre(stockage: stockage, chapitreId: c.id)),
                  ),
                ),
              _titre(context, 'Contrôles',
                  action: TextButton.icon(
                    onPressed: () => _controle(context),
                    icon: const Icon(Icons.event),
                    label: const Text('Prévoir'),
                  )),
              if (controles.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text('Ajoute la date de ton prochain contrôle et ses chapitres. '
                      'Après, tu y mettras ta vraie note.'),
                ),
              for (final c in controles)
                ListTile(
                  leading: Icon(c.note == null ? Icons.event : Icons.school_outlined),
                  title: Text('${texteDateCourte(c.date)} (${texteDans(c.date)})'),
                  subtitle: Text([
                    for (final id in c.chapitreIds) d.chapitre(id)?.titre ?? '?',
                  ].join(', ').ifEmpty('Aucun chapitre choisi')),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    TextButton(
                      onPressed: () => _noter(context, c),
                      child: Text(c.note == null
                          ? 'Ma note'
                          : '${texteNombre(c.note!)}/${texteNombre(c.sur)}'),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (v) async {
                        if (v == 'modifier') {
                          await _controle(context, existant: c);
                        } else if (v == 'supprimer' &&
                            await confirmer(
                                context,
                                'Supprimer ce contrôle ?',
                                '${texteDate(c.date)}${c.note == null ? '' : ' : ta note ${texteNombre(c.note!)}/${texteNombre(c.sur)} sera effacée.'}')) {
                          await stockage.changer((d) => d.supprimerControle(c.id));
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'modifier', child: Text('Modifier')),
                        PopupMenuItem(value: 'supprimer', child: Text('Supprimer')),
                      ],
                    ),
                  ]),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _titre(BuildContext context, String texte, {Widget? action}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
        child: Row(children: [
          Expanded(child: Text(texte, style: Theme.of(context).textTheme.titleMedium)),
          ?action,
        ]),
      );
}

extension on String {
  String ifEmpty(String autre) => isEmpty ? autre : this;
}

class _DialogueControle extends StatefulWidget {
  final List<Chapitre> chapitres;
  final DateTime? date;
  final List<String>? coches;
  const _DialogueControle({required this.chapitres, this.date, this.coches});

  @override
  State<_DialogueControle> createState() => _DialogueControleState();
}

class _DialogueControleState extends State<_DialogueControle> {
  DateTime? _date;
  late final Set<String> _coches;

  @override
  void initState() {
    super.initState();
    _date = widget.date;
    _coches = {...?widget.coches};
  }

  Future<void> _choisirDate() async {
    final auj = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? auj,
      firstDate: DateTime(auj.year - 1),
      lastDate: DateTime(auj.year + 2),
    );
    if (d != null) setState(() => _date = d);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Contrôle'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: _choisirDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(_date == null ? 'Choisir la date' : texteDateCourte(_date!)),
            ),
            const SizedBox(height: 12),
            const Text('Chapitres du contrôle :'),
            if (widget.chapitres.isEmpty) const Text('(crée d\'abord un chapitre)'),
            for (final c in widget.chapitres)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: _coches.contains(c.id),
                title: Text(c.titre),
                onChanged: (v) => setState(() => v! ? _coches.add(c.id) : _coches.remove(c.id)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          onPressed: _date == null
              ? null
              : () => Navigator.pop(context, (
                    _date!,
                    [for (final c in widget.chapitres) if (_coches.contains(c.id)) c.id],
                  )),
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
