import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:ota_update/ota_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../maj/mise_a_jour.dart';
import '../maj/mise_a_jour_muscu.dart';

const _cleVersionMuscu = 'muscu_version_installee';

/// Carte « 🐒 » de l'écran de mise à jour : installe la dernière
/// version de l'appli de musculation en un bouton.
class CarteMuscu extends StatefulWidget {
  const CarteMuscu({super.key});

  @override
  State<CarteMuscu> createState() => _CarteMuscuState();
}

class _CarteMuscuState extends State<CarteMuscu> {
  String _etat = 'Recherche de la dernière version…';
  VersionDispo? _dispo;
  int? _dejaInstallee;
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
      _etat = 'Recherche de la dernière version…';
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = await chercherMuscu();
      if (!mounted) return;
      setState(() {
        _dejaInstallee = prefs.getInt(_cleVersionMuscu);
        _dispo = v;
        if (v == null) {
          _etat = 'Aucune version de 🐒 trouvée.';
        } else if (_dejaInstallee == v.numero) {
          _etat = 'Version ${v.numero} : déjà installée depuis cette appli.';
        } else {
          _etat = 'Dernière version : ${v.numero}.';
        }
      });
    } catch (e) {
      if (mounted) setState(() => _etat = 'Vérification impossible. $e');
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  Future<void> _retenir(int numero) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_cleVersionMuscu, numero);
  }

  void _installer() {
    final v = _dispo;
    if (v == null) return;
    setState(() {
      _enCours = true;
      _progres = 0;
      _etat = 'Téléchargement…';
    });
    _abonnement = installerMuscu(v).listen(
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
            _retenir(v.numero);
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
    final v = _dispo;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('🐒 Appli de musculation', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(_etat),
            if (_enCours) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(value: _progres),
            ],
            const SizedBox(height: 16),
            if (v != null)
              FilledButton.icon(
                onPressed: _enCours ? null : _installer,
                icon: const Icon(Icons.system_update),
                label: Text(_dejaInstallee == v.numero
                    ? 'Réinstaller 🐒'
                    : 'Installer 🐒 (version ${v.numero})'),
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56)),
              )
            else
              OutlinedButton(
                onPressed: _enCours ? null : _chercher,
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56)),
                child: const Text('Vérifier à nouveau'),
              ),
          ],
        ),
      ),
    );
  }
}
