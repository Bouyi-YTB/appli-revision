import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:ota_update/ota_update.dart';

import '../maj/mise_a_jour.dart';
import 'maj_muscu.dart';

/// Écran « Mettre à jour l'appli » : vérifie s'il y a une version plus
/// récente et l'installe en un bouton. Les données restent.
class EcranMiseAJour extends StatefulWidget {
  const EcranMiseAJour({super.key});

  @override
  State<EcranMiseAJour> createState() => _EcranMiseAJourState();
}

class _EcranMiseAJourState extends State<EcranMiseAJour> {
  String _etat = 'Recherche d\'une nouvelle version…';
  int? _installee;
  VersionDispo? _dispo;
  double? _progres;
  bool _enCours = true;
  StreamSubscription<OtaEvent>? _abonnement;

  @override
  void initState() {
    super.initState();
    _chercher();
  }

  @override
  void dispose() {
    _abonnement?.cancel();
    super.dispose();
  }

  Future<void> _chercher() async {
    setState(() {
      _enCours = true;
      _etat = 'Recherche d\'une nouvelle version…';
    });
    try {
      _installee = await versionInstallee();
      final v = await chercherMiseAJour();
      setState(() {
        _dispo = v;
        _etat = v == null ? 'Ton appli est à jour.' : 'Nouvelle version disponible : ${v.nom}.';
      });
    } catch (e) {
      setState(() => _etat = 'Vérification impossible. $e');
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  void _installer() {
    final v = _dispo;
    if (v == null) return;
    setState(() {
      _enCours = true;
      _progres = 0;
      _etat = 'Téléchargement…';
    });
    _abonnement = installer(v).listen(
      (e) => setState(() {
        switch (e.status) {
          case OtaStatus.DOWNLOADING:
            _progres = (double.tryParse(e.value ?? '') ?? 0) / 100;
            _etat = 'Téléchargement… ${e.value ?? ''} %';
          case OtaStatus.INSTALLING:
          case OtaStatus.INSTALLATION_DONE:
            _progres = null;
            _enCours = false;
            _etat = 'Android va te demander de confirmer l\'installation.';
          default:
            _progres = null;
            _enCours = false;
            _etat = 'Échec : ${e.status.name} ${e.value ?? ''}';
        }
      }),
      onError: (Object e) => setState(() {
        _progres = null;
        _enCours = false;
        _etat = 'Échec : $e';
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mettre à jour l\'appli')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_installee != null)
            Text('Version installée : 0.1.$_installee', style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          Text(_etat, style: theme.textTheme.titleMedium),
          if (_enCours) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _progres),
          ],
          if (_dispo != null && _dispo!.notes.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Ce qui change :', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(_dispo!.notes),
          ],
          const SizedBox(height: 24),
          if (_dispo != null)
            FilledButton.icon(
              onPressed: _enCours ? null : _installer,
              icon: const Icon(Icons.system_update),
              label: const Text('Installer la mise à jour'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            )
          else
            OutlinedButton(
              onPressed: _enCours ? null : _chercher,
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              child: const Text('Vérifier à nouveau'),
            ),
          const SizedBox(height: 16),
          Text('Tes données restent sur le téléphone pendant la mise à jour. '
              'La première fois, Android peut demander d\'autoriser l\'installation depuis cette appli.',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 32),
          const CarteMuscu(),
        ],
      ),
    );
  }
}
