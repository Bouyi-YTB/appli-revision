import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'outils.dart';

/// Demande le nom d'un nouveau lieu et l'enregistre. Renvoie son id.
Future<String?> ajouterLieu(BuildContext context, Stockage stockage) async {
  final r = await demanderTextes(context, titre: 'Nouveau lieu', libelles: ['Nom (ex. CDI)'], bouton: 'Ajouter');
  final nom = r?.first.trim() ?? '';
  if (nom.isEmpty) return null;
  late Lieu l;
  await stockage.changer((d) => l = d.ajouterLieu(nom));
  return l.id;
}

/// Appui long sur un lieu : le renommer ou le supprimer.
Future<void> gererLieu(BuildContext context, Stockage stockage, Lieu l) async {
  final choix = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Renommer'),
            onTap: () => Navigator.pop(ctx, 'renommer'),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Supprimer'),
            onTap: () => Navigator.pop(ctx, 'supprimer'),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted || choix == null) return;
  if (choix == 'renommer') {
    final r = await demanderTextes(context, titre: 'Renommer', libelles: ['Nom'], valeurs: [l.nom]);
    final nom = r?.first.trim() ?? '';
    if (nom.isNotEmpty) await stockage.changer((_) => l.nom = nom);
  } else {
    final n = stockage.donnees.taches.where((t) => t.lieux.contains(l.id)).length;
    final ok = await confirmer(context, 'Supprimer « ${l.nom} » ?',
        n == 0 ? 'Aucune tâche ne l\'utilise.' : 'Il sera retiré de $n tâche${n > 1 ? 's' : ''}.');
    if (ok) await stockage.changer((d) => d.supprimerLieu(l.id));
  }
}
