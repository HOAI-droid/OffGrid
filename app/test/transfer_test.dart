// Kontakt-Link, Sicherung und Umzug: Seiten und Ablauf in der Oberflaeche.
// Mit echtem Kern: relay_test.dart (Link) und storage_test.dart (Sicherung).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:offgrid/ascii/widgets.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/backend/device.dart';
import 'package:offgrid/backend/session.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/main.dart';

import 'app_test.dart' show done, frames, hold, loadFonts, openSetting, phone, tapSeen;
import 'fake_backend.dart';
import 'finders.dart';

void main() {
  setUpAll(() async {
    setLang(Lang.de);
    await loadFonts();
  });

  Future<(FakeBackend, Session, FakeDevice)> app(WidgetTester t) async {
    await phone(t);
    final b = FakeBackend(), d = FakeDevice();
    final ses = Session.fixed(ChatStore(b, autoTick: false, clock: () => DateTime(2026, 12, 7, 12, 40)), device: d);
    await t.pumpWidget(OffGridApp(session: ses, stage: Stage.app));
    await t.pump();
    return (b, ses, d);
  }

  testWidgets('kontakt-link: seite, teilen, erneuern, einfuegen', (t) async {
    final (b, ses, d) = await app(t);
    await tapSeen(t, findTextContaining(tr.linkAdd));
    await frames(t, 14);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/page_link.png'));
    await tapSeen(t, find.widgetWithText(OgButton, ogUpper(tr.linkShare)));
    expect(d.shared.single, contains('https://hoai-droid.github.io/OffGrid/k/#AVoh'));
    expect(d.shared.single, endsWith('1'));
    await hold(t, find.byWidgetPredicate((w) => w is OgHoldButton && w.label == tr.linkRenew));
    await tapSeen(t, find.widgetWithText(OgButton, ogUpper(tr.linkShare)));
    expect(d.shared.last, endsWith('2'), reason: 'neuer link');

    // unsinn: hinweis, kein kontakt
    await t.enterText(find.byType(TextField), 'hallo');
    await tapSeen(t, find.widgetWithText(OgButton, ogUpper(tr.linkAddBtn)));
    await frames(t, 2);
    expect(findText(tr.linkBad), findsOneWidget);
    expect(b.contacts.length, 5);

    await t.enterText(find.byType(TextField), 'schau mal: https://x/k/#dora-41d0');
    await tapSeen(t, find.widgetWithText(OgButton, ogUpper(tr.linkAddBtn)));
    await frames(t, 4);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/link_add.png'));
    await t.tap(findText(tr.linkAddBtn).last);
    await frames(t, 6);
    expect(b.contacts.last.handle, 'dora#41d0');
    expect(ses.store.open, 5, reason: 'der chat ist offen');
    expect(findText(tr.linkWaitNote), findsOneWidget);
    ses.store.openChat(null);
    await frames(t, 4);
    expect(findTextContaining(tr.linkWaits), findsOneWidget);
    done();
  });

  testWidgets('link aus einer anderen app: erst nach dem taschenrechner-code', (t) async {
    final (b, ses, _) = await app(t);
    await ses.startCalc('1984');
    await frames(t, 2);
    final o = LinkObserver(ses.openUri);
    expect(await o.didPushRouteInformation(RouteInformation(uri: Uri.parse('/irgendwas'))), isFalse);
    expect(await o.didPushRouteInformation(RouteInformation(uri: Uri.parse('offgrid://k/#dora-41d0'))), isTrue);
    await frames(t, 4);
    expect(findTextContaining('dora'), findsNothing, reason: 'getarnt: nichts verraten');
    await ses.tryUnlock('1984');
    await frames(t, 4);
    expect(findTextContaining('dora#41d0'), findsWidgets);
    await t.tap(findText(tr.cancel));
    await frames(t, 4);
    expect(b.contacts.length, 5, reason: 'nur mit bestaetigung');
    expect(ses.pendingLink, isNull);
    done();
  });

  testWidgets('kaltstart mit link: die app oeffnet normal', (t) async {
    t.platformDispatcher.defaultRouteNameTestValue = 'offgrid://k/AVoh';
    addTearDown(t.platformDispatcher.clearDefaultRouteNameTestValue);
    await app(t);
    expect(findText('anna#9b6e'), findsOneWidget);
    expect(t.takeException(), isNull);
    done();
  });

  testWidgets('jemand hat meinen link benutzt: hinweis, behalten oder blockieren', (t) async {
    final (b, ses, _) = await app(t);
    b.contacts[4] = b.contacts[4].copyWith(viaLink: true);
    final notes = <(String, String)>[];
    ses.store
      ..onNotify = ((_, a, x) async => notes.add((a, x)))
      ..foreground = false;
    b.inject(const MeshEv(EvKind.linked, peer: 4));
    ses.store.tick(10);
    expect(notes, [('camp#5a21', tr.linkUsed)]);
    ses.store.openChat(4);
    await frames(t, 14);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/chat_link.png'));
    await t.tap(findText(tr.block));
    await frames(t, 4);
    expect(b.contacts[4].blocked, isTrue);
    done();
  });

  testWidgets('sicherung: seite', (t) async {
    await app(t);
    await openSetting(t, tr.pageBackup);
    await frames(t, 30);
    await expectLater(find.byType(OffGridApp), matchesGoldenFile('goldens/page_backup.png'));
    done();
  });

  testWidgets('beide seiten passen auch auf ein schmales handy mit grosser schrift', (t) async {
    final (_, ses, _) = await app(t);
    t.view.physicalSize = const Size(320 * 2, 640 * 2);
    await ses.setBigText(true);
    for (final l in Lang.values) {
      setLang(l);
      ses.store.openChat(null);
      await t.pumpWidget(OffGridApp(key: ValueKey(l), session: ses, stage: Stage.app));
      await t.pump();
      for (final way in [
        [tr.linkQr],
        [tr.settingsTitle, tr.pageBackup],
      ]) {
        await t.tap(findText('[${tr.tabs[3].replaceFirst(' ', ':')}]'));
        await frames(t, 2);
        for (final p in way) {
          await tapSeen(t, find.byWidgetPredicate((w) => w is OgLink && w.label == p));
          await frames(t, 2);
        }
        expect(t.takeException(), isNull, reason: l.name);
      }
    }
    setLang(Lang.de);
    done();
  });
}
