// Standort fuer eine Weile teilen (PROTOKOLL 5.18).
//
// Im Chat steht genau eine Karte je Teilen. Neue Staende ersetzen den alten in
// dieser Karte: niemand sammelt einen Weg, und nach dem Ende ist auch die
// letzte Position weg.
part of 'backend.dart';

/// Dauer zur Auswahl (Minuten).
const liveChoices = [15, 60, 240, 480];

class LiveShares {
  LiveShares(this._s);
  final ChatStore _s;

  /// Hoechstens so oft ein neuer Stand, und nur nach so vielen Metern.
  static const gap = Duration(minutes: 1);
  static const step = 20.0;

  /// Jeder Stand in diesem Abstand geht auch ueber LoRa, die dazwischen nicht.
  static const loraGap = Duration(minutes: 5);

  /// Ohne Bewegung: nach dieser Zeit neu messen und senden, damit man sieht, dass es noch laeuft.
  static const idle = Duration(minutes: 10);

  /// Angekommen, aber so lange keine Antwort: der andere hat eine aeltere Version.
  static const silence = Duration(minutes: 2);

  /// Laenger teilt niemand; alles darueber ist eine falsch gehende Uhr.
  static const maxAhead = Duration(hours: 24);

  /// Eigene Positionen, solange geteilt wird (die Sitzung setzt es). Laeuft auch
  /// weiter, wenn das Handy in der Tasche ist.
  Stream<({double lat, double lon, double acc})> Function()? track;

  final _run = <Msg>{};

  /// Je eigenem Teilen: zuletzt gesendet, zuletzt auch ueber LoRa.
  final _sent = <Msg, DateTime>{}, _lora = <Msg, DateTime>{};
  StreamSubscription<({double lat, double lon, double acc})>? _sub;
  bool _measuring = false;
  int _minute = 0;

  /// Alles, was gerade laeuft, mit seinem Chat. [mine]: nur eigenes, nur fremdes.
  List<(int, Msg)> running({bool? mine}) => _run.isEmpty
      ? const []
      : [
          for (final e in _s.chats.entries)
            for (final m in e.value)
              if (_run.contains(m) && (mine == null || m.out == mine)) (e.key, m),
        ];

  bool isRunning(Msg m) => _run.contains(m);

  /// Der andere hat es bekommen, antwortet aber nicht darauf.
  bool unanswered(int peer, Msg m) =>
      m.out && _run.contains(m) && _held(peer, m) && _s.clock().difference(m.timeOf(Receipt.delivered) ?? _s.clock()) >= silence;

  /// Angekommen, aber noch keine Antwort: bis dahin nichts nachschieben, es kann
  /// eine aeltere Version sein.
  bool _held(int peer, Msg m) => peer > 0 && m.attach!.mode == 0 && (m.receipt == Receipt.delivered || m.receipt == Receipt.read);

  // ------------------------------------------------------------- eigenes

  /// Teilen beginnen; ein laufendes in diesem Chat endet damit.
  bool start(int peer, int minutes, ({double lat, double lon, double acc}) at) {
    if (_s.protect >= Protect.hidden) return false;
    for (final (p, m) in running(mine: true)) {
      if (p == peer) end(m);
    }
    final now = _s.clock();
    // volle Minute, so geht es auch ueber die Luft
    final endS = (now.millisecondsSinceEpoch / 60000 + minutes).ceil() * 60;
    final m = _s.sendAttach(peer, _state(math.Random.secure().nextInt(0x10000), endS, at, now));
    if (m == null) return false;
    _run.add(m);
    _sent[m] = _lora[m] = now;
    _saveOwn();
    listen();
    return true;
  }

  static Attach _state(int id, int endS, ({double lat, double lon, double acc}) at, DateTime when, {int mode = 0}) => Attach(
    AttachKind.live,
    num: id,
    lat: at.lat,
    lon: at.lon,
    accM: at.acc,
    timeS: endS,
    nums: [math.max(0, endS - when.millisecondsSinceEpoch ~/ 1000)],
    mode: mode,
  );

  /// Eigenes Teilen beenden und es dem anderen sagen.
  void end(Msg m) {
    if (!m.out || !_run.contains(m)) return;
    final peer = running(mine: true).where((e) => identical(e.$2, m)).firstOrNull?.$1;
    final x = Attach(AttachKind.live, num: m.attach!.num, choice: 1);
    _finish(m);
    if (peer != null) {
      try {
        if (_s._group(peer) case final g?) {
          _s.backend.groupSendAttach(g, x);
        } else {
          _s.backend.cancel(m.msgId);
          // liegt sie noch hier, hat sie niemand bekommen
          if (m.receipt != Receipt.waiting) _s.backend.sendAttach(peer, x);
        }
      } catch (e) {
        debugPrint('standort beenden: $e');
      }
    }
    _s._changed();
  }

  void endAll() {
    for (final (_, m) in running(mine: true)) {
      end(m);
    }
  }

  void endIn(int peer) {
    for (final (p, m) in running(mine: true)) {
      if (p == peer) end(m);
    }
  }

  /// Neue eigene Position: senden, was faellig ist.
  void moved(({double lat, double lon, double acc}) f) {
    _s.here = f;
    var any = false;
    final now = _s.clock();
    for (final (p, m) in running(mine: true)) {
      final a = m.attach!, last = _sent[m];
      final wait = last == null ? gap : now.difference(last);
      final far = distanceM(a.lat, a.lon, f.lat, f.lon) >= math.max(step, math.min(f.acc, 200) / 2);
      if (wait < gap || !(far || wait >= idle)) continue;
      any = _push(p, m, f, now) || any;
    }
    // ohne `_changed`: sonst weckte jede Messung den Funk
    any ? _s._changed() : _s._show();
  }

  bool _push(int peer, Msg m, ({double lat, double lon, double acc}) f, DateTime now) {
    final a = m.attach!, g = _s._group(peer), seen = a.mode == 1;
    // der Anfang wartet noch: nur selten auffrischen
    if (_held(peer, m) || (g == null && !seen && now.difference(_sent[m] ?? m.at) < idle)) return false;
    final lora = now.difference(_lora[m] ?? DateTime(2000)) >= loraGap;
    final x = _state(a.num, a.timeS, f, now, mode: g == null && !seen ? 0 : (lora ? 2 : 1));
    try {
      if (g != null) {
        _s.backend.groupSendAttach(g, x);
      } else {
        // der alte Stand ist ueberholt
        _s.backend.cancel(m.msgId);
        m.msgId = _s.backend.sendAttach(peer, x).msgId;
      }
    } catch (e) {
      debugPrint('standort senden: $e');
      return false;
    }
    m.attach = _state(a.num, a.timeS, f, now, mode: a.mode);
    _sent[m] = now;
    if (lora) _lora[m] = now;
    return true;
  }

  // ------------------------------------------------------------- fremdes

  /// Empfangen: Stand, Ende oder "verstanden". Liefert eine neue Karte, sonst null.
  Msg? got(int peer, MeshEv e) {
    final a = e.attach!, now = _s.clock();
    if (a.choice == 2) {
      for (final (p, m) in running(mine: true)) {
        if (p == peer && m.attach!.num == a.num && e.group.isEmpty) m.attach = m.attach!.withMode(1);
      }
      return null;
    }
    final l = _s.of(peer);
    final had = l.reversed
        .where((m) => !m.out && m.attach?.kind == AttachKind.live && m.attach!.num == a.num && m.from == e.from)
        .firstOrNull;
    if (a.choice == 1) {
      if (had != null && _run.contains(had)) _finish(had);
      return null;
    }
    if (!a.time.isAfter(now) || a.time.difference(now) > maxAhead) return null;
    if (had != null) {
      if (had.msgId == 0) had.msgId = e.msgId;
      if (_run.contains(had) && a.liveAt.isAfter(had.attach!.liveAt)) had.attach = a;
      return null;
    }
    if (_s._set(peer)?.dead.contains('live${a.num}:${e.from}') ?? false) return null;
    // ein neues Teilen loest das alte ab
    for (final (p, m) in running(mine: false)) {
      if (p == peer && m.from == e.from) _finish(m);
    }
    final m = Msg(out: false, text: '', attach: a, at: now, msgId: e.msgId, hops: e.hops, from: e.from, wrap: e.wrap);
    l.add(m);
    _run.add(m);
    if (e.group.isEmpty) {
      try {
        _s.backend.sendAttach(peer, Attach(AttachKind.live, num: a.num, choice: 2));
      } catch (e) {
        debugPrint('standort bestaetigen: $e');
      }
    }
    return m;
  }

  // ------------------------------------------------------------- verlauf

  /// Zu Ende: die Position verschwindet, die Karte sagt nur noch, bis wann.
  void _finish(Msg m) {
    final a = m.attach!;
    final now = _s.clock().millisecondsSinceEpoch ~/ 1000;
    m.attach = Attach(AttachKind.live, num: a.num, choice: 1, timeS: math.min(a.timeS, now));
    _run.remove(m);
    _sent.remove(m);
    _lora.remove(m);
    if (m.out || m.readByMe) _s._startClock(m);
    if (m.out) {
      _saveOwn();
      if (running(mine: true).isEmpty) _stop();
    }
  }

  /// Nachricht oder Chat geloescht.
  void forget(Iterable<Msg> l) {
    for (final m in [
      for (final m in l)
        if (_run.contains(m)) m,
    ]) {
      m.out ? end(m) : _finish(m);
    }
  }

  void tick() {
    if (_run.isEmpty) return;
    final now = _s.clock();
    var any = false;
    for (final m in [..._run]) {
      if (m.attach!.time.isAfter(now)) continue;
      _finish(m);
      any = true;
    }
    final own = running(mine: true);
    if (own.any((e) => !_held(e.$1, e.$2) && now.difference(_sent[e.$2] ?? DateTime(2000)) >= idle) && !_measuring && _s.locate != null) {
      _measuring = true;
      unawaited(_measure([for (final e in own) e.$2]));
    }
    final min = now.millisecondsSinceEpoch ~/ 60000;
    if (any) {
      _s._changed();
    } else if (min != _minute) {
      // "noch 59 min"
      _s._show();
    }
    _minute = min;
  }

  Future<void> _measure(List<Msg> own) async {
    try {
      final f = await _s.locate!();
      if (f != null) {
        moved(f);
      }
    } catch (e) {
      debugPrint('standort: $e');
    }
    // ohne Empfang nicht jede Sekunde neu messen: der andere sieht das Alter
    final now = _s.clock();
    for (final m in own) {
      if (_run.contains(m) && now.difference(_sent[m] ?? DateTime(2000)) >= idle) _sent[m] = now.subtract(idle - gap * 3);
    }
    _measuring = false;
  }

  DateTime? get next {
    DateTime? t;
    for (final m in _run) {
      final e = m.attach!.time;
      if (t == null || e.isBefore(t)) t = e;
    }
    return t;
  }

  // ------------------------------------------------------------- positionen

  /// Positionen holen, solange etwas laeuft; [again] mit neuem Hinweistext.
  void listen({bool again = false}) {
    if (again) _stop();
    if (_sub != null || running(mine: true).isEmpty) return;
    _sub = track?.call().listen(
      moved,
      onError: (Object e) {
        debugPrint('standort: $e');
        _stop();
      },
    );
  }

  void _stop() {
    unawaited(_sub?.cancel());
    _sub = null;
  }

  /// Welche eigenen laufen, steht getrennt von den Chats und kommt nicht in die
  /// Sicherung: ein anderes Handy soll nie von selbst weiter teilen.
  void _saveOwn() =>
      unawaited(_s.store?.write('live', jsonEncode([for (final (_, m) in running(mine: true)) m.attach!.num])) ?? Future<void>.value());

  Future<void> load() async {
    final st = _s.store;
    var own = const <Object?>[];
    try {
      own = jsonDecode(await st?.read('live') ?? '[]') as List<dynamic>;
    } catch (_) {
      // unlesbar: dann laeuft nichts mehr
    }
    final now = _s.clock();
    for (final m in [for (final l in _s.chats.values) ...l]) {
      final a = m.attach;
      if (a?.kind != AttachKind.live || a!.choice != 0) continue;
      _run.add(m);
      if (!a.time.isAfter(now) || (m.out && !own.contains(a.num))) _finish(m);
    }
    if (_s.protect >= Protect.hidden) endAll();
    listen();
  }

  void dispose() {
    _stop();
    _run.clear();
  }
}
