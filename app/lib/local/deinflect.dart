// Déconjugaison : retrouver la forme du dictionnaire d'un mot conjugué.
//
// Le japonais colle les terminaisons au verbe : 食べられなかった =
// 食べ (manger) + られ (passif / possible) + なかっ (négation) + た (passé).
// Le dictionnaire ne contient que 食べる. Sur le PC, Sudachi fait ce travail
// avec un modèle statistique ; sur le téléphone, on applique des règles à
// l'envers, comme les extensions de lecture Yomitan ou 10ten :
//
//   食べられなかった --(passé : かった -> い)----> 食べられない
//   食べられない     --(négation : ない -> る)---> 食べられる
//   食べられる       --(passif : られる -> る)---> 食べる   ✓ dans le dico
//
// Chaque règle dit quel TYPE de mot elle produit (v1 = verbe en -iru/-eru,
// v5 = verbe à 5 bases, adj-i = adjectif en -i…), et quel type elle accepte
// en entrée. Ça évite des absurdités : « ない -> る » ne s'applique qu'à une
// forme qui se conjugue comme un adjectif en -i.
//
// Ce fichier ne lit pas le dictionnaire : il propose des candidats, et le
// découpage (segmenter.dart) garde ceux qui existent avec le bon type.
//
// Dart pur : testé par test/deinflect_test.dart.

/// Types de mots (comme les étiquettes JMdict).
/// (cop = だ / です, qui a ses propres formes : だった, でした.)
enum WordType { v1, v5, vs, vk, adjI, te, cop }

/// Une étape de grammaire retrouvée : 「られる」 « passif / possible ».
class Step {
  const Step(this.form, this.meaning);
  final String form;
  final String meaning;
}

/// Un candidat : forme supposée du dictionnaire + ce qu'on a retiré.
class Candidate {
  const Candidate(this.term, this.types, this.steps);

  final String term; // 食べる
  /// Types possibles du mot du dictionnaire ; vide = forme telle quelle
  /// (aucune règle appliquée), qui accepte n'importe quel mot.
  final Set<WordType> types;

  /// Dans l'ordre de lecture : passif, négation, passé.
  final List<Step> steps;

  bool get isRaw => steps.isEmpty;
}

class _Rule {
  const _Rule(this.inSuffix, this.outSuffix, this.inTypes, this.outType, this.step);
  final String inSuffix;
  final String outSuffix;
  final Set<WordType> inTypes; // vide = seulement la forme finale (rien après)
  final WordType outType;
  final Step step;
}

// ---------------------------------------------------------------- les règles

const _neg = Step('ない', 'négation');
const _past = Step('た', 'passé / action finie');
const _te = Step('て', 'forme en -te (relie à la suite)');
const _polite = Step('ます', 'politesse');
const _passive = Step('られる', 'passif / possible / respect');
const _potential = Step('える', 'pouvoir (forme potentielle)');
const _causative = Step('させる', 'faire faire');
const _volition = Step('よう', 'volonté (« allons… »)');
const _imperative = Step('ろ', 'ordre');
const _want = Step('たい', 'vouloir');
const _cond = Step('ば', 'si… (condition)');
const _tara = Step('たら', 'si / quand… (condition)');
const _tari = Step('たり', 'entre autres actions');
const _zu = Step('ず', 'négation (style écrit)');
const _nu = Step('ぬ', 'négation (style ancien)');
const _iru = Step('ている', 'en train de / état');
const _shimau = Step('てしまう', 'complètement / par mégarde');
const _kudasai = Step('ください', 's\'il vous plaît');
const _kureru = Step('くれる', 'faire pour moi');
const _miru = Step('みる', 'essayer de');
const _oku = Step('おく', 'faire à l\'avance');
const _nasai = Step('なさい', 'ordre poli');
const _adverb = Step('く', 'forme adverbiale');
const _noun = Step('さ', 'nom (le fait d\'être…)');
const _sou = Step('そう', 'avoir l\'air de');
const _teiku = Step('いく', 'en s\'éloignant / de plus en plus');
const _tekuru = Step('くる', 'en venant / se mettre à');
const _ageru = Step('あげる', 'faire pour quelqu\'un');
const _morau = Step('もらう', 'se faire faire (par quelqu\'un)');
const _yaru = Step('やる', 'faire pour quelqu\'un (familier)');
const _hoshii = Step('ほしい', 'vouloir que quelqu\'un…');
const _sugiru = Step('すぎる', 'trop');
const _nagara = Step('ながら', 'tout en…');
const _yagaru = Step('やがる', 'marque la colère ou le mépris');
const _yasui = Step('やすい', 'facile à');
const _nikui = Step('にくい', 'difficile à');
const _nen = Step('ん', 'négation (familier)');
// Radical seul (食べ, 読み) : devant に (« aller manger »), ou en liaison.
const _stem = Step('', 'radical (forme liée)');

// Les 9 terminaisons des verbes v5 et leurs bases : -a (négation), -i (ます),
// -e (potentiel, ordre), -o (volonté), et la forme en -te / -ta.
const _v5 = [
  // (dico, -a, -i, -e, -o, te, ta)
  ('う', 'わ', 'い', 'え', 'お', 'って', 'った'),
  ('く', 'か', 'き', 'け', 'こ', 'いて', 'いた'),
  ('ぐ', 'が', 'ぎ', 'げ', 'ご', 'いで', 'いだ'),
  ('す', 'さ', 'し', 'せ', 'そ', 'して', 'した'),
  ('つ', 'た', 'ち', 'て', 'と', 'って', 'った'),
  ('ぬ', 'な', 'に', 'ね', 'の', 'んで', 'んだ'),
  ('ぶ', 'ば', 'び', 'べ', 'ぼ', 'んで', 'んだ'),
  ('む', 'ま', 'み', 'め', 'も', 'んで', 'んだ'),
  ('る', 'ら', 'り', 'れ', 'ろ', 'って', 'った'),
];

const _none = <WordType>{};
const _adj = {WordType.adjI};
const _ichidan = {WordType.v1};
const _godan = {WordType.v5};
const _teForm = {WordType.te};

// Ce qui se colle au radical (食べ, 読み) de tous les verbes.
const _afterStem = [
  ('ながら', _none, _nagara), // 笑いながら
  ('すぎる', _ichidan, _sugiru), // 食べすぎる
  ('過ぎる', _ichidan, _sugiru),
  ('すぎ', _none, _sugiru),
  ('過ぎ', _none, _sugiru),
  ('やがる', _godan, _yagaru),
  ('やすい', _adj, _yasui),
  ('にくい', _adj, _nikui),
];

List<_Rule> _buildRules() {
  final r = <_Rule>[];
  void add(String i, String o, Set<WordType> inT, WordType outT, Step s) =>
      r.add(_Rule(i, o, inT, outT, s));

  // Verbes v1 (食べる), する (vs), 来る (vk) : la base est simple.
  for (final (base, type, stem) in [
    ('る', WordType.v1, ''),
    ('する', WordType.vs, 'し'),
    ('くる', WordType.vk, 'き'),
    ('来る', WordType.vk, '来'),
  ]) {
    final neg = switch (type) { WordType.vs => 'し', WordType.vk => base == '来る' ? '来' : 'こ', _ => '' };
    add('$negない', base, _adj, type, _neg); // 食べない (se conjugue comme un adj-i)
    add('$negない', base, _none, type, _neg);
    add('$stemた', base, _none, type, _past);
    add('$stemて', base, _teForm, type, _te);
    add('$stemて', base, _none, type, _te);
    add('$stemます', base, _none, type, _polite);
    add('$stemません', base, _none, type, const Step('ません', 'politesse + négation'));
    add('$stemませんでした', base, _none, type, const Step('ませんでした', 'politesse + négation + passé'));
    add('$stemました', base, _none, type, const Step('ました', 'politesse + passé'));
    add('$stemましょう', base, _none, type, const Step('ましょう', 'proposition polie (« allons… »)'));
    add('$stemたい', base, _adj, type, _want);
    add('$stemたら', base, _none, type, _tara);
    add('$stemたり', base, _none, type, _tari);
    add('$stemなさい', base, _none, type, _nasai);
    add('$stemそう', base, _none, type, _sou);
    if (stem.isNotEmpty || type == WordType.v1) add(stem, base, _none, type, _stem); // 食べ(に行く)
    add('$negずに', base, _none, type, _zu);
    add('$negず', base, _none, type, _zu);
    for (final (suffix, t, step) in _afterStem) {
      add('$stem$suffix', base, t, type, step);
    }
    add('$negぬ', base, _none, type, _nu);
  }
  // Spécifiques à chaque petit groupe.
  add('られる', 'る', _ichidan, WordType.v1, _passive); // 食べられる
  add('れる', 'る', _ichidan, WordType.v1, _potential); // 食べれる (familier)
  add('させる', 'る', _ichidan, WordType.v1, _causative);
  add('よう', 'る', _none, WordType.v1, _volition);
  add('ろ', 'る', _none, WordType.v1, _imperative);
  add('れば', 'る', _none, WordType.v1, _cond);
  add('される', 'する', _ichidan, WordType.vs, _passive);
  add('させる', 'する', _ichidan, WordType.vs, _causative);
  add('できる', 'する', _ichidan, WordType.vs, _potential);
  add('しよう', 'する', _none, WordType.vs, _volition);
  add('しろ', 'する', _none, WordType.vs, _imperative);
  add('すれば', 'する', _none, WordType.vs, _cond);
  add('こられる', 'くる', _ichidan, WordType.vk, _passive);
  add('こよう', 'くる', _none, WordType.vk, _volition);
  add('こい', 'くる', _none, WordType.vk, _imperative);
  add('くれば', 'くる', _none, WordType.vk, _cond);
  add('来られる', '来る', _ichidan, WordType.vk, _passive);
  add('来よう', '来る', _none, WordType.vk, _volition);
  add('来い', '来る', _none, WordType.vk, _imperative);
  add('来れば', '来る', _none, WordType.vk, _cond);

  // Verbes v5 : une règle par terminaison.
  for (final (u, a, i, e, o, te, ta) in _v5) {
    add('$aない', u, _adj, WordType.v5, _neg);
    add('$aない', u, _none, WordType.v5, _neg);
    add('$aずに', u, _none, WordType.v5, _zu);
    add('$aず', u, _none, WordType.v5, _zu);
    add('$aん', u, _none, WordType.v5, _nen); // わからん
    add('$aされる', u, _ichidan, WordType.v5, const Step('される', 'être forcé de'));
    for (final (suffix, t, step) in _afterStem) {
      add('$i$suffix', u, t, WordType.v5, step);
    }
    add('$aぬ', u, _none, WordType.v5, _nu);
    add('$aれる', u, _ichidan, WordType.v5, _passive);
    add('$aせる', u, _ichidan, WordType.v5, _causative);
    add('$iます', u, _none, WordType.v5, _polite);
    add('$iません', u, _none, WordType.v5, const Step('ません', 'politesse + négation'));
    add('$iませんでした', u, _none, WordType.v5, const Step('ませんでした', 'politesse + négation + passé'));
    add('$iました', u, _none, WordType.v5, const Step('ました', 'politesse + passé'));
    add('$iましょう', u, _none, WordType.v5, const Step('ましょう', 'proposition polie (« allons… »)'));
    add('$iたい', u, _adj, WordType.v5, _want);
    add('$iなさい', u, _none, WordType.v5, _nasai);
    add('$iそう', u, _none, WordType.v5, _sou);
    add(i, u, _none, WordType.v5, _stem); // 読み(に行く)
    add('$eる', u, _ichidan, WordType.v5, _potential); // 読める
    add(e, u, _none, WordType.v5, _imperative); // 読め
    add('$eば', u, _none, WordType.v5, _cond);
    add('$oう', u, _none, WordType.v5, _volition);
    add(te, u, _teForm, WordType.v5, _te);
    add(te, u, _none, WordType.v5, _te);
    add(ta, u, _none, WordType.v5, _past);
    add('$taら', u, _none, WordType.v5, _tara);
    add('$taり', u, _none, WordType.v5, _tari);
  }
  // 行く : 行って / 行った (et non 行いて).
  for (final k in ['行', 'い']) {
    add('$kって', '$kく', _teForm, WordType.v5, _te);
    add('$kって', '$kく', _none, WordType.v5, _te);
    add('$kった', '$kく', _none, WordType.v5, _past);
  }

  // Auxiliaires collés à la forme en -te (食べて + いる…). La « forme en
  // -te » est un type à part (te), que les règles ci-dessus retirent ensuite.
  for (final t in ['て', 'で']) {
    add('$tいる', t, _ichidan, WordType.te, _iru);
    add('$tる', t, _ichidan, WordType.te, _iru); // 食べてる (familier)
    add('$tしまう', t, _godan, WordType.te, _shimau);
    add('$tください', t, _none, WordType.te, _kudasai);
    add('$tくれる', t, _ichidan, WordType.te, _kureru);
    add('$tみる', t, _ichidan, WordType.te, _miru);
    add('$tおく', t, _godan, WordType.te, _oku);
    add('$tくれ', t, _none, WordType.te, const Step('くれ', 'demande directe (« fais… »)'));
    for (final iku in ['いく', '行く']) {
      add('$t$iku', t, _godan, WordType.te, _teiku);
    }
    for (final kuru in ['くる', '来る']) {
      add('$t$kuru', t, const {WordType.vk}, WordType.te, _tekuru);
    }
    add('$tあげる', t, _ichidan, WordType.te, _ageru);
    add('$tもらう', t, _godan, WordType.te, _morau);
    add('$tやる', t, _godan, WordType.te, _yaru);
    add('$tほしい', t, _adj, WordType.te, _hoshii);
    add('$tみせる', t, _ichidan, WordType.te, const Step('みせる', 'montrer qu\'on va y arriver'));
    add('$tごらん', t, _none, WordType.te, const Step('ごらん', 'essaie de… (gentiment)'));
  }
  // ては / では contractés.
  for (final (cha, t) in [('ちゃ', 'て'), ('じゃ', 'で')]) {
    add(cha, t, _none, WordType.te, const Step('ては', 'si… (souvent suivi d\'un interdit)'));
    add('$chaいない', t, _none, WordType.te, const Step('てはいない', 'ne… pas du tout'));
  }
  add('ちゃう', 'て', _godan, WordType.te, _shimau); // 食べちゃう
  add('じゃう', 'で', _godan, WordType.te, _shimau); // 読んじゃう
  add('とく', 'て', _godan, WordType.te, _oku); // 食べとく
  add('どく', 'で', _godan, WordType.te, _oku);

  // Adjectifs en -i (高い).
  add('くない', 'い', _adj, WordType.adjI, _neg);
  add('くない', 'い', _none, WordType.adjI, _neg);
  add('かった', 'い', _none, WordType.adjI, _past);
  add('くて', 'い', _none, WordType.adjI, _te);
  add('ければ', 'い', _none, WordType.adjI, _cond);
  add('かったら', 'い', _none, WordType.adjI, _tara);
  add('く', 'い', _none, WordType.adjI, _adverb);
  add('さ', 'い', _none, WordType.adjI, _noun);
  add('そう', 'い', _none, WordType.adjI, _sou);

  // La négation ない, déformée à l'oral ou suivie d'autre chose.
  for (final nee in ['ねえ', 'ねぇ', 'ねー']) {
    add(nee, 'ない', _none, WordType.adjI, Step(nee, 'prononciation rude de ない'));
  }
  add('んない', 'らない', _adj, WordType.adjI, const Step('んない', 'prononciation relâchée de らない')); // わかんない
  add('なきゃ', 'ない', _none, WordType.adjI, const Step('なきゃ', 'il faut (« si on ne… pas »)'));
  add('なくちゃ', 'ない', _none, WordType.adjI, const Step('なくちゃ', 'il faut (« si on ne… pas »)'));
  add('ないで', 'ない', _none, WordType.adjI, const Step('で', 'sans… / ne… pas (demande)'));
  add('すぎる', 'い', _ichidan, WordType.adjI, _sugiru); // 高すぎる

  // だ et です.
  add('でした', 'です', _none, WordType.cop, _past);
  add('でしたら', 'です', _none, WordType.cop, _tara);
  add('だったら', 'だ', _none, WordType.cop, _tara);
  add('んだった', 'んだ', _none, WordType.cop, _past);
  add('んだろう', 'んだ', _none, WordType.cop, const Step('だろう', 'probablement, je me demande'));
  add('んでしょう', 'んだ', _none, WordType.cop, const Step('でしょう', 'probablement (poli)'));
  return r;
}

final List<_Rule> _rules = _buildRules();

/// Les règles qui peuvent servir pour un mot finissant par ce caractère, dans
/// l'ordre d'origine : on évite d'essayer les autres (des centaines).
final Map<String, List<_Rule>> _rulesByEnd = {};
List<_Rule> _rulesFor(String term) {
  final end = term[term.length - 1];
  return _rulesByEnd[end] ??= [
    for (final r in _rules)
      if (r.inSuffix.isEmpty || r.inSuffix.endsWith(end)) r,
  ];
}

/// Tous les candidats « forme du dictionnaire » pour [text], y compris
/// [text] lui-même (sans règle). Au plus [maxDepth] règles enchaînées.
List<Candidate> deinflect(String text, {int maxDepth = 6}) {
  final out = <Candidate>[Candidate(text, const {}, const [])];
  final seen = <String>{'$text|'};
  for (var i = 0; i < out.length; i++) {
    final cur = out[i];
    if (cur.steps.length >= maxDepth) continue;
    for (final rule in _rulesFor(cur.term)) {
      if (!cur.term.endsWith(rule.inSuffix)) continue;
      // Forme telle quelle : toute règle s'applique. Sinon il faut que le
      // type produit par l'étape précédente soit accepté par cette règle.
      if (!cur.isRaw && cur.types.intersection(rule.inTypes).isEmpty) continue;
      final term = cur.term.substring(0, cur.term.length - rule.inSuffix.length) + rule.outSuffix;
      if (term.isEmpty || term == rule.outSuffix && rule.outSuffix.length <= 1) continue;
      final key = '$term|${rule.outType.name}';
      if (!seen.add(key)) continue;
      // L'étape retirée en dernier est la plus proche du mot : on l'ajoute
      // devant, pour garder l'ordre de lecture (passif, négation, passé).
      out.add(Candidate(term, {rule.outType}, [rule.step, ...cur.steps]));
    }
  }
  return out;
}

/// Types JMdict (libellés anglais de la base) -> types de déconjugaison.
Set<WordType> typesFromPos(Iterable<String> pos) {
  final types = <WordType>{};
  for (final p in pos) {
    if (p.startsWith('Ichidan verb')) types.add(WordType.v1);
    if (p.startsWith('Godan verb')) types.add(WordType.v5);
    if (p.startsWith('suru verb')) types.add(WordType.vs);
    if (p.startsWith('Kuru verb')) types.add(WordType.vk);
    if (p.startsWith('adjective (keiyoushi)')) types.add(WordType.adjI);
    if (p.startsWith('copula')) types.add(WordType.cop);
  }
  return types;
}
