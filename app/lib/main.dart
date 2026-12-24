// Point d'entrée : charge les données puis ouvre l'appli à 4 onglets
// (Bibliothèque, Révision, Cours, Profil), dans le style « cartoon pastel ».

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';

import 'app_data.dart';
import 'app_prefs.dart';
import 'import/share_receiver.dart';
import 'library.dart';
import 'screens/import_flow.dart';
import 'screens/reader_screen.dart';
import 'screens/course_screen.dart';
import 'screens/legal_screens.dart' show registerLicenses;
import 'screens/library_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/revision_screen.dart';
import 'screens/tutorial_screen.dart';
import 'sounds.dart';
import 'storage.dart';
import 'ui/cartoon.dart';
import 'ui/celebration.dart';
import 'ui/intro.dart';
import 'ui/pressable.dart' show animate;
import 'ui/snappy_physics.dart';

Future<void> main() async {
  // Nécessaire avant d'utiliser un plugin (ici shared_preferences) dans main.
  WidgetsFlutterBinding.ensureInitialized();
  registerLicenses();
  // Le son d'ouverture doit être prêt avec le logo. On ne l'attend jamais plus
  // d'une demi-seconde : mieux vaut une ouverture muette qu'une appli lente.
  final player = sounds.player = DeviceSoundPlayer();
  await player.prepare(Sfx.intro).timeout(const Duration(milliseconds: 500), onTimeout: () {});
  await _open(intro: true);
  // Pas d'await : les autres sons arrivent une fois l'appli ouverte.
  player.load();
}

/// Charge les données et ouvre l'accueil. Relancé après la reprise d'une
/// sauvegarde : la nouvelle clé jette les anciens écrans et leurs données.
Future<void> _open({bool intro = false}) async {
  final prefs = await AppPrefs.load();
  final deck = await loadDeck();
  if (prefs.dailyKana) deck.maybeIntroduceNewRow(DateTime.now().toUtc());
  await saveDeck(deck);
  final data = AppData(
    deck: deck,
    vocab: await loadVocab(),
    library: await loadLibrary(),
    prefs: prefs,
    course: await loadCourse(),
    grammar: await loadGrammar(),
    achievements: await loadAchievements(),
    confusions: await loadConfusions(),
    reload: _open,
  );
  runApp(MangaApp(key: UniqueKey(), data: data, intro: intro));
}

/// Prévient l'accueil quand on y revient (voir _HomeShellState.didPopNext).
final _routes = RouteObserver<PageRoute<void>>();

class MangaApp extends StatelessWidget {
  const MangaApp({super.key, required this.data, this.intro = false});

  final AppData data;
  final bool intro; // dessiner le logo à l'ouverture

  @override
  Widget build(BuildContext context) {
    // ListenableBuilder : quand un réglage change (le thème par exemple),
    // l'appli entière est redessinée.
    return ListenableBuilder(
      listenable: data.prefs,
      builder: (context, _) => MaterialApp(
        title: 'Yonde',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: data.prefs.themeMode,
        navigatorObservers: [_routes],
        home: HomeShell(data: data, intro: intro),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.data, this.intro = false});

  final AppData data;
  final bool intro;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with RouteAware, WidgetsBindingObserver {
  int _tab = 0;
  late bool _intro = widget.intro;

  // PageView : on change d'onglet en glissant le doigt vers la gauche ou la
  // droite. La lecture d'une page s'ouvre en plein écran par-dessus (route à
  // part) : le glissement ne gêne donc ni le zoom ni le cadre tracé au doigt.
  final _pages = PageController();

  // Fichiers partagés à Yonde par une autre appli (voir share_receiver.dart).
  // Pendant l'animation d'ouverture, ils attendent dans _shared.
  final _receiver = ShareReceiver();
  final _shared = <SharedInput>[];
  bool _importing = false;

  /// L'appli revient au premier plan. Android la garde souvent ouverte
  /// plusieurs jours : sans cela, ni la rangée de kana du jour ni les cartes
  /// arrivées à échéance n'apparaîtraient avant un vrai redémarrage.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final data = widget.data;
    if (data.prefs.dailyKana && data.deck.maybeIntroduceNewRow(DateTime.now().toUtc())) saveDeck(data.deck);
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!_intro) WidgetsBinding.instance.addPostFrameCallback((_) => _welcome());
    _receiver.start((files) {
      _shared.addAll(files);
      _importShared();
    });
  }

  /// Importe les fichiers reçus dans la Bibliothèque, puis ouvre le tome
  /// s'il n'y en a qu'un.
  Future<void> _importShared() async {
    if (_intro || _importing || _shared.isEmpty || !mounted) return;
    _importing = true;
    final files = [..._shared];
    _shared.clear();
    if (_tab != 0) _pages.jumpToPage(0);
    final List<Manga> done;
    try {
      done = await importIntoLibrary(context, widget.data, files: files);
    } finally {
      _importing = false; // même après une erreur, le prochain partage passera
    }
    if (!mounted) return;
    setState(() {});
    if (done.length == 1) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ReaderScreen(data: widget.data, manga: done.single, initialPage: 0)),
      );
      if (mounted) setState(() {});
    }
    _importShared(); // d'autres fichiers sont peut-être arrivés entre-temps
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.of(context) case final PageRoute<void> route) _routes.subscribe(this, route);
  }

  /// Première ouverture : le tutoriel. Sinon, ce qui reste à fêter.
  Future<void> _welcome() async {
    if (!mounted) return;
    final prefs = widget.data.prefs;
    if (prefs.tutorialSeen) return _celebrate();
    prefs.setTutorialSeen(true);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TutorialScreen()));
  }

  /// On revient à l'accueil : une révision ou une leçon vient peut-être de
  /// finir. C'est le bon moment pour fêter, sans interrompre personne, et
  /// aucun écran n'a à s'en occuper.
  @override
  void didPopNext() => WidgetsBinding.instance.addPostFrameCallback((_) => _celebrate());

  void _celebrate() {
    if (!mounted) return;
    setState(() {}); // compteurs et série à jour, quel que soit l'écran quitté
    final data = widget.data;
    final news = data.achievements.sync(data, DateTime.now());
    saveAchievements(data.achievements);
    if (news.isEmpty || !data.prefs.celebrations) return;
    Navigator.of(context).push(celebrationRoute(news, data));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _receiver.stop();
    _routes.unsubscribe(this);
    _pages.dispose();
    super.dispose();
  }

  /// Toucher un onglet de la barre : glissement animé s'il est voisin, saut
  /// direct sinon (pour ne pas faire défiler les onglets intermédiaires).
  void _goTo(int i) {
    if ((i - _tab).abs() == 1 && animate(context)) {
      _pages.animateToPage(i, duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic);
    } else {
      _pages.jumpToPage(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Les onglets hors de l'écran ne sont pas gardés en mémoire : chacun est
    // reconstruit quand on y revient, et ses compteurs tiennent ainsi compte
    // des mots ajoutés pendant la lecture.
    final home = Scaffold(
      body: Halftone(
        child: Stack(
          children: [
            Positioned.fill(
              child: SafeArea(
                bottom: false,
                child: PageView(
                  controller: _pages,
                  // pageSnapping: false, sinon PageView ajoute par-dessus sa
                  // propre PageScrollPhysics, qui choisit la page à 50 % et
                  // ignore la nôtre. Le calage page par page est fait par
                  // SnappyPageScrollPhysics (50 % lent, 20 % rapide).
                  pageSnapping: false,
                  // Le geste compte depuis le premier contact, « zone morte »
                  // du doigt comprise : un petit coup de pouce va plus loin.
                  dragStartBehavior: DragStartBehavior.down,
                  physics: const SnappyPageScrollPhysics(),
                  onPageChanged: (i) => setState(() => _tab = i),
                  children: [
                    LibraryScreen(data: widget.data),
                    RevisionScreen(data: widget.data),
                    CourseScreen(data: widget.data),
                    ProfileScreen(data: widget.data),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: FloatingTabBar(index: _tab, onTap: _goTo),
            ),
          ],
        ),
      ),
    );
    return Stack(
      children: [
        home,
        if (_intro)
          Positioned.fill(
            child: Intro(
              sound: widget.data.prefs.introSound,
              onDone: () {
                setState(() => _intro = false);
                _welcome();
                _importShared();
              },
            ),
          ),
      ],
    );
  }
}
