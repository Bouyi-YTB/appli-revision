import 'dart:math';

import 'package:moteur/moteur.dart';
import 'package:test/test.dart';

void main() {
  late Donnees d;
  late Chapitre chap;

  setUp(() {
    d = Donnees();
    final m = d.ajouterMatiere('Histoire', objectif: 15);
    chap = d.ajouterChapitre(m.id, 'La Méditerranée médiévale');
    d.ajouterQuestion(chap.id, 'Date du schisme ?', '1054');
    d.ajouterQuestion(chap.id, 'Tolède reprise en ?', '1085');
    d.ajouterQuestion(chap.id, 'Appel d\'Urbain II ?', '1095, concile de Clermont');
    d.ajouterQuestion(chap.id, 'Fin de la Reconquista ?', '1492');
  });

  SeanceDeTest seance() =>
      SeanceDeTest(chapitreId: chap.id, questions: d.questionsDe(chap.id), alea: Random(1));

  group('Séance de test', () {
    test('premier passage puis reprises jusqu\'à tout juste', () {
      final s = seance();
      expect(s.nombreDansCePassage, 4);
      expect(s.notePremierPassage, isNull);
      s.repondre(Resultat.juste);
      s.repondre(Resultat.faux);
      s.repondre(Resultat.moitie);
      s.repondre(Resultat.juste);
      expect(s.passageFini, isTrue);
      expect(s.notePremierPassage, closeTo(11.75, 1e-9)); // 2,35 / 4 × 20
      expect(s.aReprendre.length, 2);

      s.lancerReprise();
      expect(s.passage, 2);
      expect(s.nombreDansCePassage, 2);
      s.repondre(Resultat.juste);
      s.repondre(Resultat.faux);
      expect(s.aReprendre.length, 1);

      s.lancerReprise();
      s.repondre(Resultat.juste);
      expect(s.toutEstJuste, isTrue);
      // La reprise ne change pas la note.
      expect(s.notePremierPassage, closeTo(11.75, 1e-9));
      expect(s.essais.length, 7);
    });

    test('refuse un test sans question', () {
      expect(() => SeanceDeTest(chapitreId: chap.id, questions: []), throwsArgumentError);
    });

    test('pas de reprise si tout est juste', () {
      final s = seance();
      for (var i = 0; i < 4; i++) {
        s.repondre(Resultat.juste);
      }
      expect(s.toutEstJuste, isTrue);
      expect(s.lancerReprise, throwsStateError);
    });
  });

  group('Bilan et couleurs', () {
    test('couleur selon l\'objectif et la limite de 10/20', () {
      expect(couleurPour(null, 15), Couleur.gris);
      expect(couleurPour(9.9, 15), Couleur.rouge);
      expect(couleurPour(10, 15), Couleur.orange);
      expect(couleurPour(15, 15), Couleur.vert);
    });

    test('la note d\'un chapitre est celle du dernier test, premier passage', () {
      expect(d.couleurChapitre(chap.id), Couleur.gris);

      final s1 = SeanceDeTest(
          chapitreId: chap.id, questions: d.questionsDe(chap.id), debut: DateTime(2026, 12, 1));
      for (var i = 0; i < 4; i++) {
        s1.repondre(i == 0 ? Resultat.juste : Resultat.faux, date: DateTime(2026, 12, 1));
      }
      d.ajouterEssais(s1.essais);
      expect(d.derniereNote(chap.id), 5);
      expect(d.couleurChapitre(chap.id), Couleur.rouge);

      final s2 = SeanceDeTest(chapitreId: chap.id, questions: d.questionsDe(chap.id));
      for (var i = 0; i < 4; i++) {
        s2.repondre(Resultat.juste, date: DateTime(2026, 12, 5));
      }
      d.ajouterEssais(s2.essais);
      expect(d.seancesDe(chap.id).length, 2);
      expect(d.derniereNote(chap.id), 20);
      expect(d.couleurChapitre(chap.id), Couleur.vert);
    });
  });

  group('Données', () {
    test('export puis import redonne les mêmes données', () {
      final s = seance();
      for (var i = 0; i < 4; i++) {
        s.repondre(Resultat.moitie);
      }
      d.ajouterEssais(s.essais);
      final ctrl = d.ajouterControle(d.matieres.single.id, DateTime(2026, 12, 15), [chap.id]);
      d.noterControle(ctrl.id, 14, sur: 20);

      final copie = Donnees.depuisTexte(d.versTexte());
      expect(copie.matieres.single.nom, 'Histoire');
      expect(copie.matieres.single.objectif, 15);
      expect(copie.questionsDe(chap.id).length, 4);
      expect(copie.essais.length, 4);
      expect(copie.derniereNote(chap.id), closeTo(7, 1e-9)); // 4 × « à moitié » = 0,35 × 20
      expect(copie.controlesDuChapitre(chap.id).single.sur20, 14);
    });

    test('refuse un fichier qui n\'est pas une sauvegarde', () {
      expect(() => Donnees.depuisTexte('bonjour'), throwsFormatException);
      expect(() => Donnees.depuisTexte('{"a":1}'), throwsFormatException);
    });

    test('une question déjà testée est retirée, pas effacée', () {
      final q = d.questionsDe(chap.id).first;
      final s = seance();
      for (var i = 0; i < 4; i++) {
        s.repondre(Resultat.juste);
      }
      d.ajouterEssais(s.essais);
      d.supprimerQuestion(q.id);
      expect(d.questionsDe(chap.id).length, 3);
      expect(d.questions.length, 4);
      expect(d.essais.length, 4);

      final neuve = d.ajouterQuestion(chap.id, 'Nouvelle ?', 'Oui');
      d.supprimerQuestion(neuve.id);
      expect(d.questions.length, 4);
    });

    test('le journal ne se modifie pas de l\'extérieur', () {
      expect(() => d.essais.clear(), throwsUnsupportedError);
    });

    test('supprimer une matière supprime tout ce qui va avec', () {
      d.supprimerMatiere(d.matieres.single.id);
      expect(d.chapitres, isEmpty);
      expect(d.questions, isEmpty);
    });

    test('note réelle impossible refusée', () {
      final c = d.ajouterControle(d.matieres.single.id, DateTime(2026, 12, 15), [chap.id]);
      expect(() => d.noterControle(c.id, 25), throwsArgumentError);
    });

    test('prochain contrôle : le plus proche à partir d\'aujourd\'hui', () {
      final m = d.matieres.single.id;
      d.ajouterControle(m, DateTime(2026, 12, 20), [chap.id]);
      d.ajouterControle(m, DateTime(2026, 12, 1), [chap.id]);
      d.ajouterControle(m, DateTime(2026, 12, 12), [chap.id]);
      expect(d.prochainControle(m, maintenant: DateTime(2026, 12, 12, 18))!.date, DateTime(2026, 12, 12));
      expect(d.prochainControle(m, maintenant: DateTime(2026, 12, 21)), isNull);
    });

    test('ancienne sauvegarde (version 1) : les vraies notes deviennent des contrôles', () {
      final v1 = '{"format":"appli-revision","version":1,'
          '"matieres":[{"id":"m","nom":"SVT","objectif":14}],'
          '"chapitres":[{"id":"c","matiereId":"m","titre":"Cellules"}],'
          '"questions":[],"essais":[],'
          '"notesReelles":[{"id":"n","chapitreId":"c","note":12,"sur":20,"date":"2026-12-10T10:00:00"}]}';
      final lu = Donnees.depuisTexte(v1);
      expect(lu.matieres.single.limiteRouge, 10);
      expect(lu.matieres.single.coefficient, 1);
      final c = lu.controlesDe('m').single;
      expect(c.chapitreIds, ['c']);
      expect(c.note, 12);
    });
  });

  group('Notions', () {
    test('lire une fiche : titres = notions, lignes « q | r » = questions', () {
      final f = lireFiche('''
# Les croisades
Qui lance l'appel en 1095 ? | Le pape Urbain II, au concile de Clermont
- une puce de cours, ignorée
## La Reconquista
Jusqu'à quand dure-t-elle ? | 1492
Tolède reprise en ? | 1085
#
''');
      expect(f.notions, ['Les croisades', 'La Reconquista']);
      expect(f.questions.length, 3);
      expect(f.questions[0].notion, 'Les croisades');
      expect(f.questions[2].notion, 'La Reconquista');
      expect(f.lignesIgnorees, [3, 7]); // la 1re ligne vide après les guillemets ne compte pas
    });

    test('importer une fiche range les questions et réutilise une notion existante', () {
      final ch = d.ajouterChapitre(d.matieres.single.id, 'Autre');
      final existante = d.ajouterNotion(ch.id, 'Les croisades');
      const texte = '# les croisades\nA ? | a\n# Venise\nB ? | b\nC ? | c';
      final r = d.importerFiche(ch.id, lireFiche(texte));
      expect(r.notionsCreees, 1);
      expect(r.questionsAjoutees, 3);
      // Recoller la même fiche n'ajoute rien.
      final r2 = d.importerFiche(ch.id, lireFiche(texte));
      expect((r2.notionsCreees, r2.questionsAjoutees, r2.doublons), (0, 0, 3));
      expect(d.questionsDeNotion(existante.id).single.enonce, 'A ?');
      final venise = d.notionParTitre(ch.id, 'Venise')!;
      expect(d.questionsDeNotion(venise.id).length, 2);
    });

    test('note par notion : chaque notion pèse autant', () {
      final ch = d.ajouterChapitre(d.matieres.single.id, 'Test notions');
      final a = d.ajouterNotion(ch.id, 'A');
      final b = d.ajouterNotion(ch.id, 'B', type: TypeNotion.definition);
      // 3 questions pour A (toutes justes), 1 pour B (fausse).
      for (var i = 0; i < 3; i++) {
        d.ajouterQuestion(ch.id, 'a$i', 'r', notionId: a.id);
      }
      d.ajouterQuestion(ch.id, 'b', 'r', notionId: b.id);
      final s = SeanceDeTest(chapitreId: ch.id, questions: d.questionsDe(ch.id));
      while (!s.passageFini) {
        s.repondre(s.questionActuelle.notionId == a.id ? Resultat.juste : Resultat.faux);
      }
      // Par question : 15/20. Par notion : (20 + 0) / 2 = 10/20.
      expect(s.notePremierPassage, 10);
      expect(s.notesDesNotions[b.id], 0);
      d.ajouterEssais(s.essais);
      // Le journal est figé : changer la notion d'une question après coup
      // ne change pas l'ancienne note.
      d.questionsDeNotion(b.id).single.notionId = a.id;
      expect(d.derniereNote(ch.id), 10);
      d.questionsDeNotion(a.id).last.notionId = b.id;
      expect(d.derniereNote(ch.id), 10);
      expect(d.couleurNotion(a.id), Couleur.vert);
      expect(d.couleurNotion(b.id), Couleur.rouge);
      expect(d.seancesDe(ch.id).single.notionsRatees, [b.id]);
      // Sauvegarde : le type de notion est gardé.
      expect(Donnees.depuisTexte(d.versTexte()).notion(b.id)!.type, TypeNotion.definition);
    });

    test('une notion jamais testée est grise', () {
      final n = d.ajouterNotion(chap.id, 'Neuve');
      expect(d.couleurNotion(n.id), Couleur.gris);
    });

    test('supprimer une notion garde ses questions, sans notion', () {
      final n = d.ajouterNotion(chap.id, 'X');
      final q = d.ajouterQuestion(chap.id, 'q', 'r', notionId: n.id);
      d.supprimerNotion(n.id);
      expect(d.question(q.id)!.notionId, isNull);
      expect(d.notionsDe(chap.id), isEmpty);
    });

    test('limite du rouge réglable', () {
      expect(couleurPour(11, 15, limiteRouge: 12), Couleur.rouge);
      expect(couleurPour(12, 15, limiteRouge: 12), Couleur.orange);
    });
  });

  group('Test arrêté', () {
    test('un test arrêté en route reste dans l\'historique mais ne compte pas', () {
      final s1 = seance();
      for (var i = 0; i < 4; i++) {
        s1.repondre(Resultat.juste);
      }
      d.ajouterEssais(s1.essais);
      final s2 = seance();
      s2.repondre(Resultat.faux);
      d.ajouterEssais(s2.essais);
      final h = d.seancesDe(chap.id);
      expect(h.length, 2);
      expect(h.where((s) => !s.complet).length, 1);
      expect(d.derniereNote(chap.id), 20);
    });

    test('sans notion : les questions forment un seul groupe', () {
      final ch = d.ajouterChapitre(d.matieres.single.id, 'Mixte');
      final a = d.ajouterNotion(ch.id, 'A');
      for (var i = 0; i < 4; i++) {
        d.ajouterQuestion(ch.id, 'a$i', 'r', notionId: a.id);
      }
      d.ajouterQuestion(ch.id, 'x', 'r');
      d.ajouterQuestion(ch.id, 'y', 'r');
      final s = SeanceDeTest(chapitreId: ch.id, questions: d.questionsDe(ch.id));
      while (!s.passageFini) {
        s.repondre(s.questionActuelle.notionId == null ? Resultat.faux : Resultat.juste);
      }
      expect(s.notePremierPassage, 10); // (20 + 0) / 2
    });

    test('sauvegarde abîmée : message clair', () {
      expect(
          () => Donnees.depuisTexte('{"format":"appli-revision","version":2,"matieres":[{"id":1}]}'),
          throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('abîmée'))));
    });
  });

  group('Feuille blanche et causes', () {
    test('les notions oubliées passent en tête du test', () {
      final ch = d.ajouterChapitre(d.matieres.single.id, 'FB');
      final a = d.ajouterNotion(ch.id, 'A');
      final b = d.ajouterNotion(ch.id, 'B');
      for (var i = 0; i < 5; i++) {
        d.ajouterQuestion(ch.id, 'a$i', 'r', notionId: a.id);
      }
      d.ajouterQuestion(ch.id, 'b0', 'r', notionId: b.id);
      d.ajouterQuestion(ch.id, 'b1', 'r', notionId: b.id);
      for (var graine = 0; graine < 20; graine++) {
        final s = SeanceDeTest(
            chapitreId: ch.id,
            questions: d.questionsDe(ch.id),
            alea: Random(graine),
            notionsPrioritaires: {b.id});
        expect(s.questionActuelle.notionId, b.id);
        s.repondre(Resultat.juste);
        expect(s.questionActuelle.notionId, b.id);
        s.repondre(Resultat.juste);
        expect(s.questionActuelle.notionId, a.id);
      }
    });

    test('cause gardée pour une erreur, ignorée si juste, comptée', () {
      final s = seance();
      s.repondre(Resultat.faux, cause: CauseErreur.oubli);
      s.repondre(Resultat.moitie, cause: CauseErreur.confusion);
      s.repondre(Resultat.juste, cause: CauseErreur.oubli);
      s.repondre(Resultat.faux, cause: CauseErreur.oubli);
      expect(s.causes, {CauseErreur.oubli: 2, CauseErreur.confusion: 1});
      d.ajouterEssais(s.essais);
      final copie = Donnees.depuisTexte(d.versTexte());
      expect(copie.causesDuChapitre(chap.id), {CauseErreur.oubli: 2, CauseErreur.confusion: 1});
    });

    test('feuille blanche : enregistrée, sauvegardée, effacée avec le chapitre', () {
      d.ajouterFeuille(FeuilleBlanche(
        id: 'f1',
        chapitreId: chap.id,
        seanceId: 's1',
        date: DateTime(2026, 12, 11),
        notionsEcrites: ['n1'],
        notionsOubliees: ['n2', 'n3'],
        dureeMs: 600000,
      ));
      final copie = Donnees.depuisTexte(d.versTexte());
      expect(copie.feuillesDe(chap.id).single.notionsOubliees, ['n2', 'n3']);
      copie.supprimerChapitre(chap.id);
      expect(copie.feuilles, isEmpty);
    });
  });

  test('ancien essai sans notion : reçoit la notion de sa question à la lecture', () {
    const v2 = '{"format":"appli-revision","version":2,'
        '"matieres":[{"id":"m","nom":"H","objectif":14}],'
        '"chapitres":[{"id":"c","matiereId":"m","titre":"C"}],'
        '"notions":[{"id":"n","chapitreId":"c","titre":"N"}],'
        '"questions":[{"id":"q","chapitreId":"c","notionId":"n","enonce":"?","reponse":"!"}],'
        '"essais":[{"id":"e","questionId":"q","chapitreId":"c","seanceId":"s","passage":1,'
        '"resultat":"juste","date":"2026-12-10T10:00:00"}]}';
    final d2 = Donnees.depuisTexte(v2);
    expect(d2.essais.single.notionId, 'n');
    expect(d2.derniereNoteNotion('n'), 20);
  });
}
