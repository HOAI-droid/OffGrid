import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/storage.dart';
import 'package:offgrid/map/basemap.dart';
import 'package:offgrid/map/maps.dart';
import 'package:offgrid/map/pack.dart';
import 'package:offgrid/map/regions.dart';
import 'package:offgrid/net/relays.dart' show NetLink;
import 'package:offgrid/net/share_server.dart';
import 'package:offgrid/screens/maps.dart' show standOf;

import 'fake_tiles.dart';

void main() {
  final regions = Regions.parse(File('assets/map/regions.ogr').readAsBytesSync());
  final base = BaseMap.parse(File('assets/map/base.ogm').readAsBytesSync());

  test('ort erkennen: darmstadt, hessen, deutschland', () {
    final p = placeAt(49.872, 8.651, base, regions);
    // Natural Earth kennt Darmstadt nicht: ohne Netz der naechste grosse Ort
    expect(p.town, 'frankfurt');
    expect(p.state!.names[0], 'Hessen');
    expect(p.country!.iso, 'DE');
  });

  test('ortsname aus der kachel am ort', () async {
    final m = MapsService(store: MemPackStore(), source: FakeTiles(), kv: MemStore());
    await m.init();
    final p = await m.refine(placeAt(49.872, 8.651, base, regions));
    expect(p.town, 'darmstadt');
    expect(p.state!.names[0], 'Hessen');
  });

  test('stufen: kacheln und groessen', () {
    final p = placeAt(49.872, 8.651, base, regions);
    final a = areaRequest(p);
    final at = tilesFor(a.box, a.z);
    expect(at.length, inInclusiveRange(600, 1000));
    final s = regionRequest(p.state!, PackStage.state);
    expect(s.z, 13);
    final st = tilesFor(s.box, s.z, s.clip);
    expect(st.length, inInclusiveRange(1500, 4000), reason: 'nur hessen, nicht das ganze rechteck');
    expect(st.length, lessThan(tilesFor(s.box, s.z).length));
    final c = regionRequest(p.country!, PackStage.country);
    expect(c.z, 12, reason: 'das land mit allen strassen');
    final (cdl, ckept) = estimate(c.tiles());
    expect(cdl ~/ (1 << 20), inInclusiveRange(200, 280));
    expect(ckept ~/ (1 << 20), inInclusiveRange(70, 110));
    final (dl, kept) = estimate(a.tiles());
    expect(dl ~/ (1 << 20), inInclusiveRange(10, 30));
    expect(kept, lessThan(dl));
    // riesige gebiete werden groeber
    final ru = regions.countries.firstWhere((c) => c.iso == 'RU');
    final r = regionRequest(ru, PackStage.country);
    expect(r.z, lessThan(12));
    expect(tilesFor(r.box, r.z, r.clip).length, lessThanOrEqualTo(maxTiles(PackStage.country)));
  });

  MapsService svc(FakeTiles src, PackStore st, KeyValueStore kv) =>
      MapsService(store: st, source: src, kv: kv, clock: () => DateTime.utc(2026, 12, 11));

  test('laden, umwandeln, speichern, neu starten', () async {
    final src = FakeTiles(), st = MemPackStore(), kv = MemStore();
    final m = svc(src, st, kv);
    final links = StreamController<NetLink>();
    await m.init(links: links.stream);
    final req = MapRequest(
      stage: PackStage.area,
      key: 'a:49.872,8.651',
      names: List.filled(6, 'Darmstadt'),
      box: (49.85, 8.62, 49.89, 8.68),
    );
    await m.start(req);
    await until(() => m.jobs.isEmpty);
    expect(m.packs, hasLength(1));
    final p = m.packs.single;
    expect(p.source, 'openfreemap 20261122_124456_pt');
    expect(p.key, 'a:49.872,8.651');
    expect(p.tiles, greaterThan(0));
    expect(st.parts, isEmpty);
    // nach dem Neustart wieder da
    final m2 = svc(src, st, kv);
    await m2.init();
    expect(m2.packs.single.name, 'darmstadt');
    await m2.remove(m2.packs.single);
    expect(st.packs, isEmpty);
  });

  test('nur im wlan; mobilfunk erst nach erlaubnis', () async {
    final src = FakeTiles(), st = MemPackStore(), kv = MemStore();
    final m = svc(src, st, kv);
    final links = StreamController<NetLink>();
    await m.init(links: links.stream);
    links.add(NetLink.mobile);
    await until(() => m.link == NetLink.mobile);
    await m.start(MapRequest(stage: PackStage.area, key: 'a:1,1', names: List.filled(6, 'x'), box: (49.85, 8.62, 49.89, 8.68)));
    await until(() => m.jobs.single.state != JobState.running);
    expect(m.jobs.single.state, JobState.waitWifi);
    expect(src.calls, 0);
    await m.setMobile(true);
    await until(() => m.jobs.isEmpty);
    expect(m.packs, hasLength(1));
    expect(await kv.read('mapMobile'), '1');
  });

  test('abbruch und fortsetzen nach neustart', () async {
    final src = FakeTiles()..failFrom = 5, st = MemPackStore(), kv = MemStore();
    final m = svc(src, st, kv);
    await m.init();
    final req = MapRequest(stage: PackStage.area, key: 'a:2,2', names: List.filled(6, 'x'), box: (49.80, 8.55, 49.95, 8.75));
    final total = req.tiles().length;
    await m.start(req);
    await until(() => m.jobs.single.state != JobState.running);
    final done = m.jobs.single.done.length;
    expect(done, inInclusiveRange(1, total - 1));
    m.dispose();
    // neues Netz, neue App: macht weiter, ohne Fertiges nochmal zu holen
    final src2 = FakeTiles();
    final m2 = svc(src2, st, kv);
    await m2.init();
    await until(() => m2.jobs.isEmpty);
    expect(m2.packs, hasLength(1));
    expect(src2.calls, total - done);
  });

  test('paket von einem anderen handy uebernehmen', () async {
    final st = MemPackStore();
    final m = svc(FakeTiles(), st, MemStore());
    await m.init();
    expect(await m.import(Stream.value([1, 2, 3])), isNull);
    final b = writePack(
      stage: PackStage.state,
      key: 's:1',
      created: DateTime.utc(2026),
      source: 'x',
      names: List.filled(6, 'Hessen'),
      box: (49, 7, 51, 10),
      chunks: [],
    );
    final p = await m.import(Stream.fromIterable([b.sublist(0, 9), b.sublist(9)]));
    expect(p!.name, 'hessen');
    expect(st.packs, hasLength(1));
  });

  test('weitergeben: anderes handy findet und laedt die karte ueber wlan', () async {
    final a = MapsService(store: MemPackStore(), source: FakeTiles(), kv: MemStore(), clock: () => DateTime.utc(2026, 12, 11));
    await a.init();
    await a.start(MapRequest(stage: PackStage.area, key: 'a:1,1', names: List.filled(6, 'Darmstadt'), box: (49.86, 8.64, 49.88, 8.66)));
    await until(() => a.jobs.isEmpty);
    final p = a.packs.single;
    final s = ShareServer(asset: (_) async => null, port: 0, loopback: true);
    await s.start();
    addTearDown(s.stop);
    s.maps[MapsService.packId(p)] = (MapsService.describe(p, standOf(p)), p);

    final b = MapsService(store: MemPackStore(), source: FakeTiles(), kv: MemStore());
    await b.init();
    final offers = await b.nearbyOffers(['127.0.0.1'], port: s.boundPort!);
    expect(offers, hasLength(1));
    expect(offers.single.size, p.size);
    final got = await b.fetchOffer(offers.single);
    expect(got, isNotNull);
    expect(b.packs.single.name, 'darmstadt');
    expect(b.packs.single.tiles, p.tiles);
    // kaputte Antworten: nichts uebernehmen
    b.httpGetOverride = (_) async => throw const SocketException('weg');
    expect(await b.fetchOffer(offers.single), isNull);
  });
}
