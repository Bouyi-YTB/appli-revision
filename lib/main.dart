// 🐒 : appli Flutter pour Android, avec mise à jour en un bouton.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:ota_update/ota_update.dart';
import 'poses.dart';

// ---------------------------------------------------------------
// Couleurs et styles
// ---------------------------------------------------------------
const Color kBg = Color(0xFF14110F);
const Color kCard = Color(0xFF1F1B18);
const Color kCard2 = Color(0xFF2B2622);
const Color kAccent = Color(0xFFFF6B35);
const Color kAccentSoft = Color(0x33FF6B35);
const Color kText = Color(0xFFF4EDE6);
const Color kMuted = Color(0xFFA89E94);
const Color kGood = Color(0xFF7BD88F);

const TextStyle sTitle =
    TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kText);
const TextStyle sH =
    TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kText);
const TextStyle sBody = TextStyle(fontSize: 14.5, height: 1.4, color: kText);
const TextStyle sMuted = TextStyle(fontSize: 13, height: 1.4, color: kMuted);
const TextStyle sAccent =
    TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kAccent);

void main() {
  runApp(const MuscuApp());
  maj.verifier();
}

// ---------------------------------------------------------------
// Mise à jour en un bouton
// Les versions sont publiées sur GitHub sous le nom plan-muscu-N.
// Le numéro N est aussi le numéro de version de l'appli installée.
// ---------------------------------------------------------------
const int kBuild = int.fromEnvironment('BUILD', defaultValue: 0);
const String kDepot = 'Bouyi-YTB/appli-revision';
const String kPrefixe = 'plan-muscu-';

class Maj extends ChangeNotifier {
  // 'rien' | 'cherche' | 'a_jour' | 'dispo' | 'telecharge' | 'installe' | 'echec'
  String etat = 'rien';
  int? numero;
  String? url;
  double? progres;
  String detail = '';
  StreamSubscription<OtaEvent>? _abo;

  void _set(String e, {String d = '', double? p}) {
    etat = e;
    detail = d;
    progres = p;
    notifyListeners();
  }

  Future<void> verifier() async {
    if (etat == 'cherche' || etat == 'telecharge') return;
    _set('cherche');
    try {
      final c = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      final req = await c.getUrl(
          Uri.parse('https://api.github.com/repos/$kDepot/releases?per_page=40'));
      req.headers.set('Accept', 'application/vnd.github+json');
      req.headers.set('User-Agent', 'plan-muscu');
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw Exception('GitHub ${res.statusCode}');
      }
      final corps = await res.transform(utf8.decoder).join();
      c.close();
      int meilleur = 0;
      String? lien;
      for (final j in (jsonDecode(corps) as List)) {
        final tag = (j['tag_name'] ?? '') as String;
        if (!tag.startsWith(kPrefixe)) continue;
        final n = int.tryParse(tag.substring(kPrefixe.length)) ?? 0;
        for (final a in (j['assets'] as List)) {
          final nom = (a['name'] ?? '') as String;
          if (nom.endsWith('.apk') && n > meilleur) {
            meilleur = n;
            lien = a['browser_download_url'] as String;
          }
        }
      }
      numero = meilleur;
      url = lien;
      if (lien != null && meilleur > kBuild) {
        _set('dispo');
      } else {
        _set('a_jour');
      }
    } catch (e) {
      _set('echec', d: 'Pas de réseau ?');
    }
  }

  void installer() {
    final u = url;
    if (u == null) return;
    _set('telecharge', p: 0);
    _abo?.cancel();
    _abo = OtaUpdate().execute(u, destinationFilename: 'muscu.apk').listen(
      (e) {
        switch (e.status) {
          case OtaStatus.DOWNLOADING:
            final v = (double.tryParse(e.value ?? '') ?? 0) / 100;
            _set('telecharge', d: '${e.value ?? ''} %', p: v);
          case OtaStatus.INSTALLING:
          case OtaStatus.INSTALLATION_DONE:
            _set('installe');
          default:
            _set('echec', d: 'Échec du téléchargement.');
        }
      },
      onError: (Object e) => _set('echec', d: 'Échec du téléchargement.'),
    );
  }
}

final Maj maj = Maj();


// ---------------------------------------------------------------
// Données : séances (rien à acheter)
// Matériel : sac à dos + livres, bidons ou bouteilles d'eau,
// serviette, deux chaises solides, escalier.
// ---------------------------------------------------------------
class Exo {
  final String nom;
  final int sets;
  final String reps;
  final int bloc;
  final String why;
  final String how;
  final String tip;
  const Exo(
      this.nom, this.sets, this.reps, this.bloc, this.why, this.how, this.tip);
}

class Seance {
  final String id;
  final String titre;
  final String quand;
  final String duree;
  final String resume;
  final List<Exo> exos;
  const Seance(
      this.id, this.titre, this.quand, this.duree, this.resume, this.exos);
}

const Seance seanceA = Seance(
  "A",
  "Lundi : pousser et tirer",
  "Lundi",
  "25 min",
  "Pompes, dos, épaules, biceps et triceps avec ton sac à dos.",
  [
    Exo(
      "Pompes pieds sur une marche",
      3,
      "10–20",
      1,
      "Pectoraux, épaules et triceps : un torse plus large et des bras plus forts. Les pieds en hauteur travaillent surtout le haut des pectoraux.",
      "Mains sous les épaules, pieds sur la marche, corps droit. Descends la poitrine près du sol, puis remonte sans cambrer le dos.",
      "Arrête à 1 ou 2 répétitions de l'échec. Trop dur ? Garde les pieds au sol.",
    ),
    Exo(
      "Rowing penché avec le sac à dos",
      3,
      "10–15",
      1,
      "Dos et biceps : un dos plus large et plus épais, qui donne de la carrure et redresse la posture.",
      "Sac chargé de livres tenu par les deux anses, jambes un peu fléchies, dos plat, buste penché. Tire le sac vers le bas du ventre en serrant les omoplates, puis redescends lentement.",
      "Charge le sac pour que 12 à 15 répétitions soient difficiles. N'arrondis jamais le dos.",
    ),
    Exo(
      "Pike push-ups",
      3,
      "6–12",
      2,
      "Épaules : c'est le « développé » des épaules, pour les rendre plus fortes et plus rondes.",
      "Hanches en l'air, corps en V inversé, mains et pieds au sol. Descends la tête entre les mains, puis pousse pour remonter.",
      "Pour plus dur : pose les pieds sur la marche.",
    ),
    Exo(
      "Pullover allongé avec le sac",
      3,
      "10–15",
      2,
      "Grand dorsal (le muscle qui élargit le dos) et pectoraux. Il remplace les tractions pour la largeur du dos.",
      "Allongé sur le dos, sac tenu à deux mains, bras tendus au-dessus de la poitrine. Descends le sac derrière la tête en gardant les bras presque tendus, puis remonte.",
      "Mouvement lent, sans cambrer le dos.",
    ),
    Exo(
      "Curl biceps avec le sac",
      2,
      "10–15",
      3,
      "Biceps : la face avant du bras.",
      "Debout, sac tenu par les anses, coudes collés au corps. Monte le sac vers les épaules, puis redescends en 3 secondes.",
      "Pas d'élan avec le dos.",
    ),
    Exo(
      "Extension triceps avec le sac",
      2,
      "10–15",
      3,
      "Triceps : la face arrière du bras, qui fait la plus grosse part du volume du bras.",
      "Debout ou assis, sac tenu à deux mains derrière la tête, coudes vers le haut. Tends les bras, puis redescends lentement.",
      "Les coudes ne s'écartent pas.",
    ),
  ],
);

const Seance miniMardi = Seance(
  "M1",
  "Mardi : épaules, dos, avant-bras",
  "Mardi",
  "20 min",
  "Largeur des épaules, haut du dos, force de prise.",
  [
    Exo(
      "Élévations latérales avec les bidons",
      3,
      "15–25",
      1,
      "Côté des épaules (deltoïde latéral) : c'est lui qui rend les épaules larges, et ça se voit même sous un pull.",
      "Un bidon dans chaque main, bras presque tendus. Monte jusqu'à hauteur d'épaules en menant avec les coudes, puis redescends en 2 secondes.",
      "Pas d'élan. Si les bidons sont légers, monte à 25 répétitions et remplis-les plus.",
    ),
    Exo(
      "Oiseau penché avec les bidons",
      3,
      "15–20",
      1,
      "Arrière des épaules et haut du dos : des épaules plus épaisses et un dos plus droit, contre les épaules rentrées en avant.",
      "Penché en avant, dos plat, bidons qui pendent. Ouvre les bras sur les côtés en serrant les omoplates, puis redescends.",
      "Mouvement lent, sans balancer le buste.",
    ),
    Exo(
      "Haussements d'épaules avec le sac",
      2,
      "15–20",
      2,
      "Trapèzes : ils donnent de la carrure entre le cou et les épaules.",
      "Sac tenu par les anses, bras tendus. Monte les épaules vers les oreilles, pause 1 seconde, puis redescends.",
      "Ne tourne pas les épaules, monte tout droit.",
    ),
    Exo(
      "Marche du fermier",
      2,
      "30–40 s",
      2,
      "Avant-bras, force de prise, trapèzes et tronc : tu tiens plus fort et plus longtemps.",
      "Un bidon (ou un sac) dans chaque main. Marche droit, épaules en arrière, en serrant fort.",
      "Si c'est facile, remplis plus les bidons.",
    ),
    Exo(
      "Essorer la serviette",
      1,
      "20 s",
      3,
      "Avant-bras et poignets : plus de force dans les mains.",
      "Tords la serviette le plus fort possible, puis dans l'autre sens. Si elle est mouillée, c'est encore mieux.",
      "Les avant-bras doivent chauffer.",
    ),
    Exo(
      "Pincer un gros livre",
      1,
      "20–30 s",
      3,
      "Force des doigts et de la pince, pour mieux tenir tout ce que tu attrapes.",
      "Tiens un gros livre épais par la tranche, du bout des doigts : le pouce d'un côté, les doigts de l'autre.",
      "Si ça devient facile, prends un livre plus épais ou plus lourd.",
    ),
  ],
);

const Seance seanceB = Seance(
  "B",
  "Mercredi : triceps, dos, abdos",
  "Mercredi",
  "25 min",
  "Triceps, dos, côté des épaules et abdos.",
  [
    Exo(
      "Pompes diamant",
      3,
      "8–15",
      1,
      "Triceps surtout, et l'intérieur des pectoraux : des bras plus gros derrière.",
      "Mains rapprochées sous la poitrine, pouces et index forment un triangle. Coudes près du corps. Descends, puis pousse.",
      "Trop dur ? Fais la dernière série à genoux.",
    ),
    Exo(
      "Rowing un bras avec le sac",
      3,
      "10–15 par bras",
      1,
      "Dos, un côté à la fois : épaissit le dos et corrige les différences entre la gauche et la droite.",
      "Une main et un genou appuyés sur une chaise calée contre un mur. L'autre main tient une anse du sac. Tire vers la hanche, coude près du corps.",
      "Dos plat. Vérifie que la chaise ne bouge pas.",
    ),
    Exo(
      "Dips sur chaise",
      2,
      "8–15",
      2,
      "Triceps et bas des pectoraux.",
      "Mains sur le bord d'une chaise calée contre un mur, derrière toi, jambes pliées. Descends les coudes jusqu'à 90 degrés, puis pousse.",
      "Pour plus dur : jambes tendues, pieds sur la deuxième chaise. Si l'épaule fait mal, arrête.",
    ),
    Exo(
      "Élévations latérales avec les bidons",
      2,
      "15–25",
      2,
      "Côté des épaules (deltoïde latéral) : des épaules larges, visibles sous un t-shirt.",
      "Un bidon dans chaque main, bras presque tendus. Monte jusqu'à hauteur d'épaules en menant avec les coudes, puis redescends en 2 secondes.",
      "Pas d'élan.",
    ),
    Exo(
      "Relevés de jambes allongé",
      2,
      "10–15",
      3,
      "Bas des abdos : la partie du « six-pack » sous le nombril.",
      "Sur le dos, mains sous les fesses, jambes tendues. Monte les jambes à 90 degrés, puis redescends lentement sans toucher le sol.",
      "Garde le bas du dos plaqué au sol.",
    ),
    Exo(
      "Planche",
      2,
      "20–40 s",
      3,
      "Gainage : abdos profonds et tronc solide, qui protège le dos et aide tous les autres exercices.",
      "Avant-bras au sol, corps aligné de la tête aux talons, ventre et fesses serrés.",
      "Arrête si ton bas du dos se creuse.",
    ),
  ],
);

const Seance miniJeudi = Seance(
  "M2",
  "Jeudi : abdos, bras, avant-bras",
  "Jeudi",
  "20 min",
  "Abdominaux, bras et force de poignet.",
  [
    Exo(
      "Crunch",
      2,
      "15–20",
      1,
      "Haut des abdos : le « six-pack » que l'on voit en premier.",
      "Sur le dos, genoux pliés, mains près des tempes. Enroule le haut du dos pour décoller les omoplates, puis redescends.",
      "Ne tire pas sur la nuque.",
    ),
    Exo(
      "Relevés de jambes allongé",
      2,
      "10–15",
      1,
      "Bas des abdos : la partie du « six-pack » sous le nombril.",
      "Sur le dos, jambes tendues. Monte à 90 degrés, puis redescends lentement sans toucher le sol.",
      "Bas du dos plaqué au sol.",
    ),
    Exo(
      "Curl biceps avec le sac",
      2,
      "10–15",
      2,
      "Biceps : la face avant du bras.",
      "Debout, sac tenu par les anses, coudes collés au corps. Monte le sac vers les épaules, puis redescends en 3 secondes.",
      "Pas d'élan avec le dos.",
    ),
    Exo(
      "Extension triceps avec le sac",
      2,
      "10–15",
      2,
      "Triceps : la face arrière du bras, la plus grosse part du volume du bras.",
      "Debout ou assis, sac tenu à deux mains derrière la tête, coudes vers le haut. Tends les bras, puis redescends lentement.",
      "Les coudes ne s'écartent pas.",
    ),
    Exo(
      "Curls de poignet avec un bidon",
      2,
      "15–20",
      3,
      "Avant-bras (dessus et dessous) : plus de force de prise et des avant-bras plus gros.",
      "Avant-bras posé sur la cuisse, paume vers le haut. Plie le poignet vers toi, puis redescends. Ensuite fais la même chose paume vers le bas.",
      "Fais les deux sens pour garder des poignets équilibrés.",
    ),
    Exo(
      "Planche latérale",
      2,
      "20–30 s par côté",
      3,
      "Côtés du ventre (obliques) : un tronc stable et solide.",
      "Sur un avant-bras, corps aligné, hanches hautes.",
      "Fais les deux côtés.",
    ),
  ],
);

const Seance seanceVendredi = Seance(
  "V",
  "Vendredi : jambes et abdos",
  "Vendredi",
  "25 min",
  "Jambes, gainage et un tour de pompes.",
  [
    Exo(
      "Squats avec le sac",
      3,
      "15–20",
      1,
      "Cuisses et fessiers : des jambes fortes, un physique équilibré, et une base pour tous les sports.",
      "Sac sur la poitrine ou sur le dos, pieds largeur d'épaules. Descends jusqu'à ce que les cuisses soient parallèles au sol, puis remonte.",
      "Genoux dans l'axe des pieds, dos droit.",
    ),
    Exo(
      "Planche",
      3,
      "20–40 s",
      1,
      "Gainage : abdos profonds et tronc solide, qui protège le dos.",
      "Avant-bras au sol, corps aligné de la tête aux talons, ventre et fesses serrés.",
      "Arrête si ton bas du dos se creuse.",
    ),
    Exo(
      "Montées sur marche",
      2,
      "10 par jambe",
      2,
      "Cuisses et fessiers, une jambe à la fois : force et équilibre.",
      "Pose le pied entier sur la marche, monte en poussant avec cette jambe, puis redescends lentement.",
      "Pour plus dur : mets le sac sur le dos.",
    ),
    Exo(
      "Mollets sur la marche",
      2,
      "15–20",
      2,
      "Mollets : chevilles solides et jambes mieux proportionnées.",
      "Pointe des pieds sur le bord de la marche, tiens-toi au mur. Monte sur la pointe, puis descends lentement.",
      "Va jusqu'en haut, puis jusqu'en bas.",
    ),
    Exo(
      "Pompes classiques",
      2,
      "15–25",
      3,
      "Pectoraux, épaules et triceps : ta base. Elles te permettent de suivre tes progrès.",
      "Mains sous les épaules, corps droit. Descends la poitrine près du sol, puis remonte.",
      "Arrête à 1 ou 2 répétitions de l'échec.",
    ),
    Exo(
      "Planche latérale",
      2,
      "20–30 s par côté",
      3,
      "Côtés du ventre (obliques) : un tronc stable et solide.",
      "Sur un avant-bras, corps aligné, hanches hautes.",
      "Fais les deux côtés.",
    ),
  ],
);

const List<Seance> toutesLesSeances = [
  seanceA,
  miniMardi,
  seanceB,
  miniJeudi,
  seanceVendredi,
];

const List<String> jours = [
  "Lundi",
  "Mardi",
  "Mercredi",
  "Jeudi",
  "Vendredi",
  "Samedi",
  "Dimanche",
];

const List<String> mois = [
  "janvier",
  "février",
  "mars",
  "avril",
  "mai",
  "juin",
  "juillet",
  "août",
  "septembre",
  "octobre",
  "novembre",
  "décembre",
];

Seance? seanceDuJour(int weekday) {
  switch (weekday) {
    case 1:
      return seanceA;
    case 2:
      return miniMardi;
    case 3:
      return seanceB;
    case 4:
      return miniJeudi;
    case 5:
      return seanceVendredi;
    default:
      return null;
  }
}

// ---------------------------------------------------------------
// Horaires : réveil, travail, départ, coucher
// mode 0 = cours à 8h30 (bus 7h45), 1 = cours à 9h30 (bus 8h45),
// 2 = week-end
// ---------------------------------------------------------------
String hm(int minutes) {
  final m = ((minutes % 1440) + 1440) % 1440;
  final h = m ~/ 60;
  final mm = m % 60;
  return "${h}h${mm.toString().padLeft(2, '0')}";
}

String mmss(int s) => "${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}";

class Plan {
  final String titre;
  final List<List<String>> rows;
  final int wake;
  final int bedIdeal;
  final int bedLimit;
  const Plan(this.titre, this.rows, this.wake, this.bedIdeal, this.bedLimit);
}

Plan planFor(int mode) {
  if (mode == 2) {
    const wake = 450; // 7h30
    return Plan(
      "Week-end",
      [
        [hm(wake), "Réveil"],
        [hm(wake + 30), "Petit-déjeuner copieux"],
        ["9h00 – 11h30", "Travail"],
        ["Après-midi", "Repos, sortie, marche"],
      ],
      wake,
      wake - 510,
      wake - 480,
    );
  }
  final leave = mode == 0 ? 460 : 520; // 7h40 ou 8h40
  final wake = leave - 80;
  return Plan(
    mode == 0 ? "Cours à 8h30 (bus 7h45)" : "Cours à 9h30 (bus 8h45)",
    [
      [hm(wake), "Réveil, verre d'eau"],
      ["${hm(wake + 10)} – ${hm(wake + 40)}", "Travail (30 min)"],
      ["${hm(wake + 40)} – ${hm(leave - 5)}", "Petit-déjeuner, habillage, sac"],
      [hm(leave), "Départ, 5 min de course jusqu'au bus"],
    ],
    wake,
    wake - 510,
    wake - 480,
  );
}

const List<List<String>> soirEcole = [
  ["18h00", "Goûter"],
  ["18h30", "Séance (25 min maximum)"],
  ["19h00", "Douche"],
  ["19h30", "Dîner"],
  ["Ensuite", "Devoirs et temps libre"],
  ["30 min avant le coucher", "Écrans éteints"],
];

// ---------------------------------------------------------------
// État de l'appli (en mémoire)
// ---------------------------------------------------------------
class LogEntry {
  final DateTime date;
  final double? weight;
  final int? pushups;
  final double? arm;
  LogEntry(this.date, this.weight, this.pushups, this.arm);
}

class AppState extends ChangeNotifier {
  int start = 0; // 0 = 8h30, 1 = 9h30
  int age = 14;
  double? weight;
  int sessionsDone = 0;
  final List<LogEntry> logs = [];

  void setStart(int v) {
    start = v;
    notifyListeners();
  }

  void setAge(int v) {
    age = v;
    notifyListeners();
  }

  void setWeight(double? v) {
    weight = v;
    notifyListeners();
  }

  void sessionFinished() {
    sessionsDone++;
    notifyListeners();
  }

  void addLog(LogEntry e) {
    logs.insert(0, e);
    if (e.weight != null) {
      weight = e.weight;
    }
    notifyListeners();
  }
}

final AppState app = AppState();

// ---------------------------------------------------------------
// Application
// ---------------------------------------------------------------
class MuscuApp extends StatelessWidget {
  const MuscuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "🐒",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(
          primary: kAccent,
          secondary: kAccent,
          surface: kCard,
        ),
      ),
      home: const Home(),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int i = 0;
  final List<Widget> pages = const [
    TodayPage(),
    SessionsPage(),
    RepasPage(),
    SleepPage(),
    SuiviPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: i, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        backgroundColor: kCard,
        indicatorColor: kAccentSoft,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: "Aujourd'hui",
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center),
            label: "Séances",
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            selectedIcon: Icon(Icons.restaurant),
            label: "Repas",
          ),
          NavigationDestination(
            icon: Icon(Icons.bedtime_outlined),
            selectedIcon: Icon(Icons.bedtime),
            label: "Sommeil",
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart),
            selectedIcon: Icon(Icons.show_chart),
            label: "Suivi",
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------
// Petits composants
// ---------------------------------------------------------------
class MajCard extends StatelessWidget {
  const MajCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: maj,
      builder: (context, _) {
        switch (maj.etat) {
          case 'dispo':
            return Panel(
              color: kAccentSoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Nouvelle version disponible", style: sH),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: maj.installer,
                    icon: const Icon(Icons.system_update),
                    label: const Text("Mettre à jour"),
                    style: FilledButton.styleFrom(
                      backgroundColor: kAccent,
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ],
              ),
            );
          case 'telecharge':
            return Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Téléchargement… ${maj.detail}", style: sH),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: maj.progres,
                    color: kAccent,
                    backgroundColor: kCard2,
                  ),
                ],
              ),
            );
          case 'installe':
            return const Panel(
              child: Text(
                "Android te demande de confirmer : appuie sur « Installer ».",
                style: sH,
              ),
            );
          case 'echec':
            return Panel(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      maj.detail.isEmpty ? "Échec." : maj.detail,
                      style: sMuted,
                    ),
                  ),
                  TextButton(
                    onPressed: maj.verifier,
                    child: const Text("Réessayer"),
                  ),
                ],
              ),
            );
          case 'a_jour':
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      "À jour · version ${kBuild == 0 ? '?' : kBuild}",
                      style: sMuted,
                    ),
                  ),
                  TextButton(
                    onPressed: maj.verifier,
                    child: const Text("Vérifier"),
                  ),
                ],
              ),
            );
          default:
            return const SizedBox.shrink();
        }
      },
    );
  }
}

class PosePainter extends CustomPainter {
  final List<Cmd> cmds;
  const PosePainter(this.cmds);

  static const List<double> _largeur = [2.6, 2.0, 2.0, 1.0, 1.3];

  Color _couleur(int role) {
    switch (role) {
      case 0:
        return kText;
      case 1:
        return kMuted;
      case 3:
        return const Color(0x55A89E94);
      default:
        return kAccent;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 100.0;
    canvas.clipRect(Offset.zero & size);
    for (final c in cmds) {
      final p = c.p;
      final trait = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = _largeur[c.role] * k
        ..color = _couleur(c.role);
      final plein = Paint()
        ..style = PaintingStyle.fill
        ..color = _couleur(c.role);
      switch (c.k) {
        case 'p':
          final chemin = Path()..moveTo(p[0] * k, p[1] * k);
          for (int i = 2; i + 1 < p.length; i += 2) {
            chemin.lineTo(p[i] * k, p[i + 1] * k);
          }
          canvas.drawPath(chemin, trait);
        case 'c':
          canvas.drawCircle(Offset(p[0] * k, p[1] * k), p[2] * k, trait);
        case 'C':
          canvas.drawCircle(Offset(p[0] * k, p[1] * k), p[2] * k, plein);
        case 'R':
          final r = (p[2] < p[3] ? p[2] : p[3]) / 2;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(p[0] * k, p[1] * k, p[2] * k, p[3] * k),
              Radius.circular((r < 1.6 ? r : 1.6) * k),
            ),
            plein,
          );
        case 'r':
          canvas.drawRect(
            Rect.fromLTWH(p[0] * k, p[1] * k, p[2] * k, p[3] * k),
            trait,
          );
      }
    }
  }

  @override
  bool shouldRepaint(covariant PosePainter old) => old.cmds != cmds;
}

class PoseView extends StatelessWidget {
  final String nom;
  const PoseView({super.key, required this.nom});

  Widget _vignette(List<Cmd> cmds, String titre) {
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 100 / 66,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ColoredBox(
              color: kCard2,
              child: CustomPaint(painter: PosePainter(cmds)),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(titre, style: sMuted),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final poses = kPoses[nom];
    if (poses == null || poses.isEmpty) return const SizedBox.shrink();
    final legende = kLegendes[nom];
    final Widget rangee = poses.length == 1
        ? FractionallySizedBox(
            widthFactor: 0.7,
            child: _vignette(poses[0], "Position"),
          )
        : Row(
            children: [
              Expanded(child: _vignette(poses[0], "Départ")),
              const SizedBox(width: 10),
              Expanded(child: _vignette(poses[1], "Fin")),
            ],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: rangee),
        if (legende != null) ...[
          const SizedBox(height: 6),
          Text(legende, style: sMuted),
        ],
      ],
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final Color? color;
  const Panel({super.key, required this.child, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color ?? kCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class PageShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  const PageShell({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Text(title, style: sTitle),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(subtitle!, style: sMuted),
          ),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }
}

class TimeRow extends StatelessWidget {
  final String time;
  final String label;
  const TimeRow(this.time, this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 118, child: Text(time, style: sAccent)),
          Expanded(child: Text(label, style: sBody)),
        ],
      ),
    );
  }
}

class Bullets extends StatelessWidget {
  final List<String> items;
  const Bullets(this.items, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final t in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("•  ", style: sAccent),
                Expanded(child: Text(t, style: sBody)),
              ],
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------
// Onglet 1 : Aujourd'hui
// ---------------------------------------------------------------
class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final weekend = now.weekday >= 6;
    final s = seanceDuJour(now.weekday);
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final mode = weekend ? 2 : app.start;
        final plan = planFor(mode);
        return PageShell(
          title: "${jours[now.weekday - 1]} ${now.day} ${mois[now.month - 1]}",
          subtitle: "Ton plan du jour",
          children: [
            const MajCard(),
            if (!weekend)
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Tes cours commencent à", style: sMuted),
                    const SizedBox(height: 8),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment<int>(value: 0, label: Text("8h30")),
                        ButtonSegment<int>(value: 1, label: Text("9h30")),
                      ],
                      selected: {app.start},
                      onSelectionChanged: (v) => app.setStart(v.first),
                    ),
                  ],
                ),
              ),
            if (s != null)
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Entraînement du jour", style: sMuted),
                    const SizedBox(height: 6),
                    Text(s.titre, style: sH),
                    const SizedBox(height: 4),
                    Text("${s.duree} · ${s.resume}", style: sBody),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SessionPage(seance: s),
                          ),
                        );
                      },
                      child: const Text("Ouvrir la séance"),
                    ),
                  ],
                ),
              )
            else
              const Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Jour de repos", style: sH),
                    SizedBox(height: 6),
                    Text(
                      "Les muscles grossissent pendant le repos. Marche, sors, et garde ta matinée pour le travail.",
                      style: sBody,
                    ),
                  ],
                ),
              ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(plan.titre, style: sH),
                  const SizedBox(height: 8),
                  for (final r in plan.rows) TimeRow(r[0], r[1]),
                  const Divider(height: 24, color: kCard2),
                  TimeRow(hm(plan.bedIdeal), "Coucher idéal (8h30 de sommeil)"),
                  TimeRow(hm(plan.bedLimit), "Coucher au plus tard (8h)"),
                  const SizedBox(height: 6),
                  const Text(
                    "Un matin sans travail : tu peux dormir 30 min de plus.",
                    style: sMuted,
                  ),
                ],
              ),
            ),
            if (!weekend)
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Exemple de soirée", style: sH),
                    const SizedBox(height: 8),
                    for (final r in soirEcole) TimeRow(r[0], r[1]),
                  ],
                ),
              ),
            Panel(
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: kGood),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Séances terminées : ${app.sessionsDone}",
                      style: sBody,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------
// Onglet 2 : Séances
// ---------------------------------------------------------------
class SessionsPage extends StatelessWidget {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: "Séances",
      subtitle: "Rien à acheter : tout se fait avec ce que tu as chez toi.",
      children: [
        const Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Ton matériel", style: sH),
              SizedBox(height: 8),
              Bullets([
                "Un sac à dos solide, rempli de livres pour le charger",
                "Deux bidons ou bouteilles d'eau (1,5 L ou plus)",
                "Une serviette ou un drap",
                "Deux chaises solides, calées contre un mur",
                "L'escalier : une marche pour les pieds",
              ]),
            ],
          ),
        ),
        const Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Semaine type", style: sH),
              SizedBox(height: 8),
              TimeRow("Lundi", "Pousser et tirer (25 min)"),
              TimeRow("Mardi", "Épaules, dos, avant-bras (20 min)"),
              TimeRow("Mercredi", "Triceps, dos, abdos (25 min)"),
              TimeRow("Jeudi", "Abdos, bras, avant-bras (20 min)"),
              TimeRow("Vendredi", "Jambes et abdos (25 min)"),
              TimeRow("Week-end", "Repos, travail le matin"),
            ],
          ),
        ),
        for (final s in toutesLesSeances)
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SessionPage(seance: s)),
              );
            },
            child: Panel(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.titre, style: sH),
                        const SizedBox(height: 4),
                        Text("${s.quand} · ${s.duree}", style: sAccent),
                        const SizedBox(height: 4),
                        Text(s.resume, style: sMuted),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: kMuted),
                ],
              ),
            ),
          ),
        const Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Les règles", style: sH),
              SizedBox(height: 8),
              Bullets([
                "Les séances de semaine durent 25 minutes maximum, échauffement compris.",
                "Un bloc, ce sont 2 exercices enchaînés : une série du premier, 45 secondes de repos, une série du second, 45 secondes de repos, puis tu recommences. Ça fait gagner beaucoup de temps.",
                "Chaque série s'arrête à 1 ou 2 répétitions de l'échec : tu sens que tu pourrais en faire encore une ou deux, pas plus.",
                "Semaines 1 et 2 : 2 séries par exercice pour apprendre les gestes. Ensuite le nombre de séries indiqué.",
                "Progression : quand tu atteins le haut de la fourchette sur toutes les séries, rends l'exercice plus dur (plus de livres, pieds plus hauts, mouvement plus lent).",
                "Technique avant tout. Jamais de charge maximale. Si quelque chose fait mal, arrête.",
                "Montre tes gestes une fois à un parent ou à ton prof d'EPS.",
                "Toutes les 4 semaines, refais ton test de pompes max et note-le dans Suivi.",
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

class SessionPage extends StatefulWidget {
  final Seance seance;
  const SessionPage({super.key, required this.seance});

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  late final List<List<bool>> done = widget.seance.exos
      .map((e) => List<bool>.filled(e.sets, false))
      .toList();
  Timer? _timer;
  int rest = 0;

  void startRest(int sec) {
    _timer?.cancel();
    setState(() => rest = sec);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (rest <= 1) {
        t.cancel();
        setState(() => rest = 0);
      } else {
        setState(() => rest = rest - 1);
      }
    });
  }

  void stopRest() {
    _timer?.cancel();
    setState(() => rest = 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String reposTexte(Exo e) {
    final autres = widget.seance.exos
        .where((x) => x.bloc == e.bloc && x.nom != e.nom)
        .toList();
    if (autres.isEmpty) return "Repos : 45 s après chaque série.";
    return "Repos : 45 s après chaque série. Puis enchaîne avec « ${autres.first.nom} ».";
  }

  Widget exoCard(int i) {
    final e = widget.seance.exos[i];
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text("${i + 1}. ${e.nom}", style: sH)),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: kAccentSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text("${e.sets} × ${e.reps}", style: sAccent),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text("Bloc ${e.bloc}", style: sMuted),
          const SizedBox(height: 10),
          PoseView(nom: e.nom),
          const SizedBox(height: 10),
          const Text("À quoi ça sert", style: sAccent),
          const SizedBox(height: 2),
          Text(e.why, style: sBody),
          const SizedBox(height: 10),
          Text(e.how, style: sBody),
          const SizedBox(height: 6),
          Text(e.tip, style: sMuted),
          const SizedBox(height: 10),
          Text(reposTexte(e), style: sAccent),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: List.generate(e.sets, (j) {
              return FilterChip(
                label: Text("Série ${j + 1}"),
                selected: done[i][j],
                selectedColor: kAccentSoft,
                checkmarkColor: kAccent,
                onSelected: (v) {
                  setState(() => done[i][j] = v);
                  if (v) startRest(45);
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.seance;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBg,
        foregroundColor: kText,
        title: Text(s.titre, style: const TextStyle(fontSize: 17)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text("${s.quand} · ${s.duree}", style: sAccent),
          const SizedBox(height: 10),
          const Panel(
            color: kCard2,
            child: Text(
              "Échauffement, 2 min : 10 cercles d'épaules dans chaque sens, 10 squats sans poids. Les exercices vont par blocs de deux : série du premier, repos 45 s, série du second, repos 45 s, puis recommence.",
              style: sBody,
            ),
          ),
          for (int i = 0; i < s.exos.length; i++) exoCard(i),
          FilledButton(
            onPressed: () {
              app.sessionFinished();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Séance terminée. Bien joué.")),
              );
              Navigator.pop(context);
            },
            child: const Text("Séance terminée"),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        color: kCard,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  rest > 0 ? "Repos ${mmss(rest)}" : "Repos : choisis un chrono",
                  style: sH,
                ),
              ),
              TextButton(
                onPressed: () => startRest(45),
                child: const Text("0:45"),
              ),
              TextButton(
                onPressed: () => startRest(60),
                child: const Text("1:00"),
              ),
              TextButton(
                onPressed: () => startRest(90),
                child: const Text("1:30"),
              ),
              if (rest > 0)
                TextButton(onPressed: stopRest, child: const Text("Stop")),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// Onglet 3 : Repas
// ---------------------------------------------------------------
class RepasPage extends StatefulWidget {
  const RepasPage({super.key});

  @override
  State<RepasPage> createState() => _RepasPageState();
}

class _RepasPageState extends State<RepasPage> {
  final TextEditingController weightC = TextEditingController();

  @override
  void dispose() {
    weightC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final kcal = app.age == 14 ? 2400 : 2600;
        final w = app.weight;
        final String proteinText = w == null
            ? "Entre ton poids pour voir ta cible."
            : "${(w * 1.2).round()} à ${(w * 1.6).round()} g de protéines par jour";
        return PageShell(
          title: "Repas",
          subtitle: "Quand on est mince, la clé est de manger assez.",
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Ta cible", style: sH),
                  const SizedBox(height: 10),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment<int>(value: 14, label: Text("14 ans")),
                      ButtonSegment<int>(value: 15, label: Text("15 ans")),
                    ],
                    selected: {app.age},
                    onSelectionChanged: (v) => app.setAge(v.first),
                  ),
                  const SizedBox(height: 12),
                  Text("Environ $kcal calories par jour", style: sAccent),
                  const Text(
                    "Repère pour un ado modérément actif. Plus si tu bouges beaucoup.",
                    style: sMuted,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: weightC,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: kText),
                    decoration: const InputDecoration(
                      labelText: "Ton poids (kg)",
                      filled: true,
                      fillColor: kCard2,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (t) =>
                        app.setWeight(double.tryParse(t.replaceAll(",", "."))),
                  ),
                  const SizedBox(height: 10),
                  Text(proteinText, style: sAccent),
                  const Text(
                    "Les repères officiels à ton âge sont autour de 1 g par kg. Quand on s'entraîne, viser 1,2 à 1,6 g par kg est une bonne cible.",
                    style: sMuted,
                  ),
                ],
              ),
            ),
            const Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Ordres de grandeur de protéines", style: sH),
                  SizedBox(height: 8),
                  Bullets([
                    "Un verre de lait (250 ml) : environ 8 g",
                    "Un œuf : environ 6 g",
                    "Un yaourt : environ 5 g",
                    "100 g de poulet ou de thon : environ 25 g",
                    "Fromage, jambon, lentilles, haricots : de bonnes sources aussi",
                  ]),
                ],
              ),
            ),
            const Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Ta journée type", style: sH),
                  SizedBox(height: 8),
                  TimeRow("Matin", "Œufs ou flocons d'avoine avec du lait, pain, fruit"),
                  TimeRow("Cantine", "Plat complet : viande ou poisson, féculents, légumes, laitage, fruit. Ne saute rien."),
                  TimeRow("Goûter", "Banane, noix, pain avec fromage ou jambon, lait chocolaté"),
                  TimeRow("Après la séance", "Pâtes ou riz avec poulet, œufs ou thon, légumes, yaourt"),
                  TimeRow("Avant de dormir", "Fromage blanc ou yaourt, un morceau de pain"),
                ],
              ),
            ),
            const Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Recettes simples à faire chez toi", style: sH),
                  SizedBox(height: 8),
                  Bullets([
                    "Omelette au fromage avec du pain",
                    "Pâtes au thon et aux légumes",
                    "Riz, poulet et légumes",
                    "Œufs durs à emporter",
                    "Flocons d'avoine chauds au lait avec une banane",
                  ]),
                ],
              ),
            ),
            const Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Si ton poids n'augmente pas", style: sH),
                  SizedBox(height: 8),
                  Text(
                    "Pèse-toi une fois par semaine, le matin. Si le poids n'a pas bougé après 3 ou 4 semaines, ajoute environ 300 calories par jour : un verre de lait, deux tartines de beurre de cacahuète et une banane, par exemple.",
                    style: sBody,
                  ),
                ],
              ),
            ),
            const Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Pas besoin de", style: sH),
                  SizedBox(height: 8),
                  Bullets([
                    "Compléments (protéines en poudre, créatine) : la nourriture suffit, et les médecins les réservent souvent aux plus de 18 ans.",
                    "Régime ou privation : tu es mince, tu dois manger plus, pas moins.",
                    "Boissons énergisantes : elles abîment le sommeil.",
                  ]),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------
// Onglet 4 : Sommeil
// ---------------------------------------------------------------
class SleepPage extends StatefulWidget {
  const SleepPage({super.key});

  @override
  State<SleepPage> createState() => _SleepPageState();
}

class _SleepPageState extends State<SleepPage> {
  int mode = 0;
  TimeOfDay? custom;

  Future<void> pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 7, minute: 0),
    );
    if (!mounted) return;
    if (t != null) {
      setState(() => custom = t);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = planFor(mode);
    final c = custom;
    return PageShell(
      title: "Sommeil",
      subtitle: "À ton âge : 8 à 10 heures par nuit. Cible : 8h30.",
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment<int>(value: 0, label: Text("8h30")),
                  ButtonSegment<int>(value: 1, label: Text("9h30")),
                  ButtonSegment<int>(value: 2, label: Text("Week-end")),
                ],
                selected: {mode},
                onSelectionChanged: (v) => setState(() => mode = v.first),
              ),
              const SizedBox(height: 14),
              Text(plan.titre, style: sH),
              const SizedBox(height: 8),
              for (final r in plan.rows) TimeRow(r[0], r[1]),
              const Divider(height: 24, color: kCard2),
              TimeRow(hm(plan.bedIdeal), "Coucher idéal : 8h30 de sommeil"),
              TimeRow(hm(plan.bedLimit), "Coucher au plus tard : 8h de sommeil"),
            ],
          ),
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Calcule ton coucher", style: sH),
              const SizedBox(height: 6),
              const Text(
                "Choisis l'heure de réveil que tu veux.",
                style: sMuted,
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: pickTime,
                child: Text(
                  c == null
                      ? "Choisir l'heure de réveil"
                      : "Réveil à ${hm(c.hour * 60 + c.minute)}",
                ),
              ),
              if (c != null) ...[
                const SizedBox(height: 10),
                TimeRow(hm(c.hour * 60 + c.minute - 510), "Coucher idéal (8h30)"),
                TimeRow(hm(c.hour * 60 + c.minute - 480), "Coucher au plus tard (8h)"),
              ],
            ],
          ),
        ),
        const Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Les bonnes habitudes", style: sH),
              SizedBox(height: 8),
              Bullets([
                "Écrans éteints 30 à 45 minutes avant de dormir.",
                "Garde presque la même heure de réveil toute la semaine : au maximum 1 heure de décalage le week-end.",
                "Le dimanche soir, couche-toi comme un soir d'école.",
                "Un sommeil trop court freine la récupération des muscles.",
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------
// Onglet 5 : Suivi et savoir
// ---------------------------------------------------------------
class SuiviPage extends StatefulWidget {
  const SuiviPage({super.key});

  @override
  State<SuiviPage> createState() => _SuiviPageState();
}

class _SuiviPageState extends State<SuiviPage> {
  final TextEditingController wC = TextEditingController();
  final TextEditingController pC = TextEditingController();
  final TextEditingController aC = TextEditingController();

  @override
  void dispose() {
    wC.dispose();
    pC.dispose();
    aC.dispose();
    super.dispose();
  }

  void add() {
    final w = double.tryParse(wC.text.replaceAll(",", "."));
    final p = int.tryParse(pC.text);
    final a = double.tryParse(aC.text.replaceAll(",", "."));
    if (w == null && p == null && a == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Entre au moins une valeur : poids, pompes ou tour de bras."),
        ),
      );
      return;
    }
    app.addLog(LogEntry(DateTime.now(), w, p, a));
    wC.clear();
    pC.clear();
    aC.clear();
  }

  String twoDigits(int n) => n.toString().padLeft(2, "0");

  Widget field(TextEditingController c, String label) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(color: kText),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: kCard2,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget suiviTab() {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final ws = app.logs.where((l) => l.weight != null).toList();
        String? delta;
        if (ws.length >= 2) {
          final d = ws.first.weight! - ws.last.weight!;
          final sign = d >= 0 ? "+" : "";
          delta = "Poids : $sign${d.toStringAsFixed(1).replaceAll(".", ",")} kg depuis ta première mesure";
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Nouvelle mesure", style: sH),
                  const SizedBox(height: 4),
                  const Text(
                    "Poids : une fois par semaine, le matin. Pompes max : toutes les 4 semaines. Tour de bras : détendu, à mi-hauteur.",
                    style: sMuted,
                  ),
                  const SizedBox(height: 12),
                  field(wC, "Poids (kg)"),
                  const SizedBox(height: 10),
                  field(pC, "Pompes max d'affilée"),
                  const SizedBox(height: 10),
                  field(aC, "Tour de bras (cm)"),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: add, child: const Text("Ajouter")),
                ],
              ),
            ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Ton évolution", style: sH),
                  const SizedBox(height: 8),
                  Text("Séances terminées : ${app.sessionsDone}", style: sBody),
                  if (delta != null) Text(delta, style: sBody),
                  const SizedBox(height: 8),
                  if (app.logs.isEmpty)
                    const Text("Aucune mesure pour l'instant.", style: sMuted)
                  else
                    for (final l in app.logs.take(12))
                      TimeRow(
                        "${twoDigits(l.date.day)}/${twoDigits(l.date.month)}",
                        [
                          if (l.weight != null) "${l.weight} kg",
                          if (l.pushups != null) "${l.pushups} pompes",
                          if (l.arm != null) "bras ${l.arm} cm",
                        ].join(" · "),
                      ),
                  const SizedBox(height: 8),
                  const Text(
                    "Tes mesures restent tant que l'appli est ouverte.",
                    style: sMuted,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget savoirTab() {
    Widget card(String title, String text) {
      return Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: sH),
            const SizedBox(height: 6),
            Text(text, style: sBody),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        card(
          "Pourquoi ça marche sans salle",
          "Quand tu t'approches de l'échec, des charges légères font grossir le muscle à peu près autant que des charges lourdes. Ce qui compte, c'est de rendre l'effort de plus en plus dur : plus de répétitions, puis une variante plus difficile. Vise 10 à 15 séries par semaine pour chaque muscle, réparties sur 2 séances ou plus.",
        ),
        card(
          "Le physique sous un t-shirt ou un pull",
          "Ce qui se voit habillé : les côtés des épaules (la largeur), le haut du dos, les triceps et les bras, le haut des pectoraux, les avant-bras, et une bonne posture. Les abdos se voient surtout torse nu. À ta taille et en étant mince, c'est la quantité de muscle qui change le plus l'allure : mange assez. Choisis des vêtements ajustés aux épaules, ni trop larges ni trop moulants.",
        ),
        card(
          "Avant-bras et force de prise",
          "Ta prise est souvent ce qui lâche avant tes muscles sur les exercices de tirage. Des avant-bras plus forts te laissent donc travailler plus longtemps et plus dur sur le dos et les bras. Travaille les deux sens du poignet (vers toi et vers l'extérieur), la marche du fermier, la serviette et le livre pincé, 2 fois par semaine.",
        ),
        card(
          "Abdos et six-pack",
          "Un six-pack, c'est le muscle abdominal que l'on voit quand il y a peu de gras dessus. Tu es mince : ne fais surtout pas de régime. Entraîne tes abdos 3 fois par semaine avec des charges de plus en plus difficiles et mange assez. En prenant du muscle, ils paraîtront plus gros. À ton âge, la puberté change beaucoup le corps : sois patient.",
        ),
        card(
          "Sécurité à ton âge",
          "La musculation est sûre pour un ado quand la technique est bonne et que la charge reste raisonnable. Les blessures viennent surtout d'une mauvaise technique et de charges trop lourdes. Pas de test de maximum. Cale les chaises contre un mur. Arrête si une douleur apparaît. Montre tes gestes une fois à un adulte.",
        ),
        card(
          "Un jour, des tractions gratuites",
          "Si tu as accès à une barre (parc, city-stade, école), ajoute : suspension 3 fois le maximum, puis tractions descendues lentement, puis tractions complètes. C'est le meilleur exercice pour la largeur du dos et le biceps.",
        ),
        card(
          "Sommeil",
          "À ton âge : 8 à 10 heures. Le sommeil aide la récupération des muscles et des tissus. Garde des horaires réguliers et coupe les écrans avant de dormir.",
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text("Suivi et savoir", style: sTitle),
            ),
          ),
          const TabBar(
            indicatorColor: kAccent,
            labelColor: kText,
            unselectedLabelColor: kMuted,
            tabs: [
              Tab(text: "Mon suivi"),
              Tab(text: "À savoir"),
            ],
          ),
          Expanded(
            child: TabBarView(children: [suiviTab(), savoirTab()]),
          ),
        ],
      ),
    );
  }
}
