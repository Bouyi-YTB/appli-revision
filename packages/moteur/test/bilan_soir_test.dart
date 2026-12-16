import 'package:moteur/moteur.dart';
import 'package:test/test.dart';

ReponseObjectif rep(Importance i, Reussite r, {String id = 'o'}) =>
    ReponseObjectif(objectifId: id, titre: 'x', importance: i, reussite: r);

void main() {
  final lundi = DateTime(2026, 12, 14);

  group('note du jour', () {
    test('rien à noter : pas de note', () {
      expect(noteDuJour(reponses: [], minimumFait: 0, minimumTotal: 0), isNull);
    });

    test('poids 3/2/1 et « partiellement » 25/35/50 %', () {
      // Principal réussi (3), Important partiel (2 × 0,35), Secondaire raté (1).
      final n = noteDuJour(reponses: [
        rep(Importance.principal, Reussite.reussi),
        rep(Importance.important, Reussite.partiel),
        rep(Importance.secondaire, Reussite.rate),
      ], minimumFait: 0, minimumTotal: 0)!;
      expect(n, closeTo(20 * (3 + 0.7) / 6, 1e-9));
    });

    test('60 % objectifs, 40 % minimum', () {
      final n = noteDuJour(
          reponses: [rep(Importance.important, Reussite.reussi)], minimumFait: 1, minimumTotal: 2)!;
      expect(n, closeTo(0.6 * 20 + 0.4 * 10, 1e-9));
    });

    test('sans objectif : le minimum seul', () {
      expect(noteDuJour(reponses: [], minimumFait: 3, minimumTotal: 4), 15);
    });

    test('objectif Bonus : en bonus seulement', () {
      final n = noteDuJour(
          reponses: [rep(Importance.bonus, Reussite.reussi)], minimumFait: 1, minimumTotal: 2)!;
      expect(n, 10.5);
      // Que des objectifs Bonus et pas de minimum : rien à noter.
      expect(noteDuJour(reponses: [rep(Importance.bonus, Reussite.reussi)], minimumFait: 0, minimumTotal: 0),
          isNull);
    });

    test('bonus plafonné à 2 points, note jamais au-dessus de 20', () {
      expect(noteDuJour(reponses: [], minimumFait: 1, minimumTotal: 2, siTempsFait: 10), 12);
      expect(noteDuJour(reponses: [], minimumFait: 2, minimumTotal: 2, siTempsFait: 3), 20);
    });

    test('texte : sur 20 ou sur 5', () {
      expect(texteNoteDuJour(12.5), '12,5 sur 20');
      expect(texteNoteDuJour(12.5, echelle: '5'), '3,1 sur 5');
      expect(texteNoteDuJour(14), '14 sur 20');
    });
  });

  group('minimum du jour', () {
    test('tâche reportée ou supprimée sans être faite : compte comme pas faite', () {
      final d = Donnees();
      final a = nouvelleTache('A', echeance: lundi)..niveau = Niveau.minimum;
      final b = nouvelleTache('B', echeance: lundi)..niveau = Niveau.minimum;
      d.ajouterTache(a);
      d.ajouterTache(b);
      a.cocher(lundi, true);
      expect(d.compte(lundi).total, 2);
      d.noterRetrait(b, lundi);
      d.supprimerTache(b.id);
      expect(d.compte(lundi), (fait: 1, total: 2, siTempsFait: 0));
    });

    test('tâche pour plus tard : pas encore dans le minimum', () {
      final d = Donnees();
      d.ajouterTache(nouvelleTache('Plus tard', echeance: lundi.add(const Duration(days: 3)))
        ..niveau = Niveau.minimum);
      expect(d.compte(lundi).total, 0);
    });

    test('tâche déjà faite retirée : rien ne change', () {
      final d = Donnees();
      final a = nouvelleTache('A', echeance: lundi)..niveau = Niveau.minimum;
      d.ajouterTache(a);
      a.cocher(lundi, true);
      d.noterRetrait(a, lundi);
      expect(d.bilanDu(lundi), isNull);
    });
  });

  group('objectifs et bilan', () {
    test('classement : glisser un objectif', () {
      final d = Donnees();
      final a = d.ajouterObjectif('A'), b = d.ajouterObjectif('B'), c = d.ajouterObjectif('C');
      d.deplacerObjectif(2, 0);
      expect(d.objectifs, [c, a, b]);
      d.deplacerObjectif(0, 3);
      expect(d.objectifs, [a, b, c]);
    });

    test('causes : pour tous, ou pour certains objectifs', () {
      final d = Donnees();
      final a = d.ajouterObjectif('Ne pas scroller'), b = d.ajouterObjectif('Sport');
      d.ajouterCause('Téléphone aux toilettes', objectifIds: [a.id]);
      expect(d.causesPour(a.id).length, 5);
      expect(d.causesPour(b.id).length, 4);
    });

    test('Terminer : note figée, solutions créées, jugées le soir suivant', () {
      final d = Donnees();
      final o = d.ajouterObjectif('Ne pas scroller', importance: Importance.principal);
      d.bilan(lundi).reponses.add(ReponseObjectif(
          objectifId: o.id,
          titre: o.titre,
          importance: o.importance,
          reussite: Reussite.partiel,
          causeIds: ['oublie'],
          changerDemain: 'Téléphone dans le salon'));
      expect(d.noteDe(lundi), 5);
      d.terminerBilan(lundi);
      expect(d.bilanDu(lundi)!.note, 5);
      expect(d.solutions.single.texte, 'Téléphone dans le salon');
      expect(d.solutionsEnCours(lundi), isEmpty);
      expect(d.solutionsEnCours(lundi.add(const Duration(days: 1))).length, 1);
      // Le lendemain : « Non » → plus proposée ensuite.
      final mardi = lundi.add(const Duration(days: 1));
      d.bilan(mardi).verdicts[d.solutions.single.id] = Verdict.non;
      expect(d.solutionsEnCours(mardi).length, 1);
      d.terminerBilan(mardi);
      expect(d.solutionsEnCours(mardi.add(const Duration(days: 1))), isEmpty);
      // Terminer deux fois ne recrée pas la solution.
      d.terminerBilan(lundi);
      expect(d.solutions.length, 1);
      final ph = phrasesDuBilan(d.bilanDu(lundi)!, causes: d.causes, solutions: d.solutions);
      expect(ph.first, 'Objectif principal, Ne pas scroller : partiellement. Cause : oublié.');
    });

    test('semaine : moyenne des soirs avec bilan, causes fréquentes', () {
      final d = Donnees();
      final o = d.ajouterObjectif('Sport', importance: Importance.important);
      for (final (i, r) in [(0, Reussite.reussi), (2, Reussite.rate), (4, Reussite.rate)]) {
        final j = lundi.add(Duration(days: i));
        d.bilan(j).reponses.add(ReponseObjectif(
            objectifId: o.id, titre: 'Sport', importance: o.importance, reussite: r, causeIds: ['fatigue']));
        d.terminerBilan(j);
      }
      final s = d.semaine(lundi.add(const Duration(days: 6)));
      expect(s.nbBilans, 3);
      expect(s.note, closeTo(20 / 3, 1e-9));
      expect(s.parObjectif[o.id], {1: Reussite.reussi, 3: Reussite.rate, 5: Reussite.rate});
      expect(s.causesFrequentes.first, isA<MapEntry<String, int>>().having((e) => e.value, 'n', 2));
      expect(historiqueObjectif(d.bilans, o.id), (reussi: 1, partiel: 0, rate: 2));
    });

    test('sauvegarde : tout revient pareil', () {
      final d = Donnees();
      final o = d.ajouterObjectif('Sport', pourquoi: 'Être en forme', importance: Importance.bonus);
      d.ajouterCause('Pluie', objectifIds: [o.id]);
      d.casesPerso.add('Goûter');
      d.reglages
        ..echelle = '5'
        ..heureBilan = 21 * 60;
      final b = d.bilan(lundi)
        ..casesCochees.add('Goûter')
        ..pointFort = 'Levé tôt'
        ..points.add(PointAmelioration(erreur: 'Pas fait : DM', solution: 'Commencer à 17 h'));
      b.reponses.add(ReponseObjectif(objectifId: o.id, titre: 'Sport', importance: o.importance, reussite: Reussite.rate));
      d.terminerBilan(lundi);
      d.bilan(lundi).verdicts['x'] = Verdict.ajuster;
      final r = Donnees.depuisTexte(d.versTexte());
      expect(r.versJson()..remove('exporteLe'), d.versJson()..remove('exporteLe'));
      expect(r.objectifs.single.pourquoi, 'Être en forme');
      expect(r.reglages.echelle, '5');
      expect(r.reglages.heureBilan, 21 * 60);
    });

    test('ancienne sauvegarde (format 7) : 4 causes de départ, rien d\'autre', () {
      final r = Donnees.depuisJson({'format': 'appli-revision', 'version': 7});
      expect(r.causes.length, 4);
      expect(r.objectifs, isEmpty);
      expect(r.reglages.heureBilan, 20 * 60 + 30);
    });
  });

  test('classement des tâches à la main (1a)', () {
    final a = nouvelleTache('A', echeance: lundi)..niveau = Niveau.minimum;
    final b = nouvelleTache('B', echeance: lundi)..niveau = Niveau.minimum;
    final c = nouvelleTache('C', echeance: lundi)..niveau = Niveau.minimum;
    expect(journee([a, b, c], lundi).minimum, [a, b, c]);
    classerTaches([a, b, c], 2, 0);
    expect(journee([a, b, c], lundi).minimum, [c, a, b]);
    // Une nouvelle tâche, jamais classée, passe après.
    final e = nouvelleTache('E', echeance: lundi)..niveau = Niveau.minimum;
    expect(journee([e, a, b, c], lundi).minimum, [c, a, b, e]);
    final r = Tache.depuisJson(c.versJson());
    expect(r.rang, 0);
  });

  test('faits du jour : minimum pas fait et erreurs par cause', () {
    final t = nouvelleTache('DM de maths', echeance: lundi)..niveau = Niveau.minimum;
    Essai e(CauseErreur c) => Essai(
        id: nouvelId(),
        questionId: 'q',
        chapitreId: 'c',
        seanceId: 's',
        passage: 1,
        resultat: Resultat.faux,
        date: lundi.add(const Duration(hours: 18)),
        cause: c);
    final f = faitsDuJour([t], [e(CauseErreur.oubli), e(CauseErreur.oubli), e(CauseErreur.confusion)], lundi);
    expect(f, ['Pas fait : DM de maths', 'Erreurs aux tests : Oubli × 2', 'Erreurs aux tests : Confusion × 1']);
  });
}
