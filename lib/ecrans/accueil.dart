import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'bandeaux.dart';
import 'matiere.dart';
import 'outils.dart';

class EcranAccueil extends StatelessWidget {
  final Stockage stockage;
  const EcranAccueil({super.key, required this.stockage});

  Future<void> _ajouterMatiere(BuildContext context) async {
    final r = await demanderTextes(context,
        titre: 'Nouvelle matière',
        libelles: ['Nom (ex. Histoire)', 'Ton objectif sur 20', 'Coefficient'],
        valeurs: ['', '14', '1'],
        claviers: [
          TextInputType.text,
          const TextInputType.numberWithOptions(decimal: true),
          const TextInputType.numberWithOptions(decimal: true),
        ]);
    if (r == null || r[0].isEmpty) return;
    final objectif = lireNombre(r[1]);
    final coef = lireNombre(r[2]);
    if (objectif == null || objectif < 0 || objectif > 20) {
      if (context.mounted) message(context, "L'objectif doit être entre 0 et 20.");
      return;
    }
    if (coef == null || coef <= 0) {
      if (context.mounted) message(context, 'Le coefficient doit être plus grand que 0.');
      return;
    }
    await stockage.changer((d) => d.ajouterMatiere(r[0], objectif: objectif, coefficient: coef));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: stockage,
      builder: (context, _) {
        final d = stockage.donnees;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Mes matières'),
            actions: [MenuSauvegarde(stockage: stockage)],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _ajouterMatiere(context),
            icon: const Icon(Icons.add),
            label: const Text('Matière'),
          ),
          body: Column(
            children: [
              Bandeaux(stockage: stockage),
              Expanded(
                child: d.matieres.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'Ajoute ta première matière avec le bouton en bas.\n\n'
                            'Ensuite : un chapitre, ses questions, et lance un test cours caché.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.only(bottom: 96),
                        children: [
                          for (final m in d.matieres) _ligneMatiere(context, d, m),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _ligneMatiere(BuildContext context, Donnees d, Matiere m) {
    final chapitres = d.chapitresDe(m.id).toList();
    final prochain = d.prochainControle(m.id);
    return ListTile(
      title: Text(m.nom),
      subtitle: Text('Objectif ${texteNote(m.objectif)} · coef ${texteNombre(m.coefficient)} · '
          '${chapitres.length} chapitre(s)'
          '${prochain == null ? '' : '\nContrôle ${texteDans(prochain.date)} (${texteDateCourte(prochain.date)})'}'),
      trailing: Wrap(
        spacing: 4,
        children: [for (final c in chapitres) Pastille(d.couleurChapitre(c.id))],
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => EcranMatiere(stockage: stockage, matiereId: m.id)),
      ),
    );
  }
}
