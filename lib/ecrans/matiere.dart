import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'chapitre.dart';
import 'outils.dart';

class EcranMatiere extends StatelessWidget {
  final Stockage stockage;
  final String matiereId;
  const EcranMatiere({super.key, required this.stockage, required this.matiereId});

  Future<void> _modifier(BuildContext context, Matiere m) async {
    final r = await demanderTextes(context,
        titre: 'Modifier la matière',
        libelles: ['Nom', 'Ton objectif sur 20'],
        valeurs: [m.nom, texteNote(m.objectif).replaceAll('/20', '')],
        claviers: [TextInputType.text, const TextInputType.numberWithOptions(decimal: true)]);
    if (r == null || r[0].isEmpty) return;
    final objectif = lireNombre(r[1]);
    if (objectif == null || objectif < 0 || objectif > 20) {
      if (context.mounted) message(context, "L'objectif doit être entre 0 et 20.");
      return;
    }
    await stockage.changer((_) {
      m.nom = r[0];
      m.objectif = objectif;
    });
  }

  Future<void> _supprimer(BuildContext context, Matiere m) async {
    final ok = await confirmer(context, 'Supprimer ${m.nom} ?',
        'Ses chapitres, questions et résultats de tests seront effacés.');
    if (!ok) return;
    await stockage.changer((d) => d.supprimerMatiere(m.id));
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _ajouterChapitre(BuildContext context) async {
    final r = await demanderTextes(context,
        titre: 'Nouveau chapitre', libelles: ['Titre (ex. La Méditerranée médiévale)']);
    if (r == null || r[0].isEmpty) return;
    await stockage.changer((d) => d.ajouterChapitre(matiereId, r[0]));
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
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Objectif : ${texteNote(m.objectif)}. Vert = objectif atteint au dernier test, '
                  'orange = entre 10 et ton objectif, rouge = sous 10, gris = jamais testé.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (chapitres.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Pas encore de chapitre.', textAlign: TextAlign.center),
                ),
              for (final c in chapitres)
                ListTile(
                  leading: Pastille(d.couleurChapitre(c.id)),
                  title: Text(c.titre),
                  subtitle: Text('${d.questionsDe(c.id).length} question(s) · '
                      'dernier test : ${texteNote(d.derniereNote(c.id))}'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => EcranChapitre(stockage: stockage, chapitreId: c.id)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
