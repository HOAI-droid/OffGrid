// Sprachen: alle vollstaendig (das prueft schon der Compiler), keine leeren
// Texte, Listen gleich lang, Platzhalter eingesetzt, nur lateinische Schrift.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/art/logos.dart';
import 'package:offgrid/art/stickers.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/map/map_scene.dart';

import '../tool/lower_strings.dart' as gen;

void main() {
  tearDown(() => setLang(Lang.de));

  test('sechs sprachen, jede mit eigenem namen', () {
    expect(Lang.values.map((l) => l.name), ['de', 'en', 'es', 'fr', 'pt', 'tr']);
    expect(Lang.byCode('tr'), Lang.tr);
    expect(Lang.byCode('ar'), isNull, reason: 'arabisch: englisch');
    for (final l in Lang.values) {
      expect(of(l).lang, l);
    }
  });

  test('listen haben in jeder sprache die richtige laenge', () {
    for (final l in Lang.values) {
      final x = of(l);
      final why = l.name;
      expect(x.tabs.length, 4, reason: why);
      expect(x.compass.length, 8, reason: why);
      expect(x.receipts.length, Receipt.values.length, reason: why);
      expect(x.sosCodes.length, sosBuriedCode + 1, reason: 'letzter = verschuettet ($why)');
      expect(x.buriedTips.length, 4, reason: why);
      expect(x.attachMenu.length, 7, reason: why);
      expect(x.notfallTabs.length, 4, reason: why);
      expect(x.protectModes.length, 3, reason: why);
      expect(x.markKinds.length, MarkKinds.count, reason: why);
      expect(x.safeStatus.length, 5, reason: 'status 0..4 wie im protokoll ($why)');
      expect(x.phraseCats.length, PhraseCat.values.length, reason: why);
      expect(x.phrases.keys.toSet(), {for (final d in phraseCatalog) d.code}, reason: why);
      for (final d in phraseCatalog) {
        expect(x.phrases[d.code]!.contains('#'), d.hasNum, reason: '$why ${d.code}');
      }
      expect(x.stickerNames.length, stickers.length, reason: why);
      expect(x.logoNames.length, logoStyles.length, reason: why);
      expect(x.accentNames.length, 5, reason: why);
      expect(x.strengthWords.length, 3, reason: why);
      expect(x.help.length, 15, reason: why);
      expect(x.legendPoi.length, poiSigns.length, reason: why);
      expect(x.legendLines.length, 9, reason: why);
      for (final m in [x.stageInfo, x.stageNames]) {
        expect(m.keys.toSet(), {'area', 'state', 'country', 'coarse'}, reason: why);
      }
      expect(x.jobStates.keys.toSet(), {'running', 'waitwifi', 'waitnet', 'paused', 'failed'}, reason: why);
      expect(x.continents.keys.toSet(), {
        'africa',
        'antarctica',
        'asia',
        'europe',
        'northamerica',
        'oceania',
        'seas',
        'southamerica',
      }, reason: why);
      expect(x.bleStates.length, 5, reason: why);
    }
  });

  test('keine leeren texte, platzhalter eingesetzt, nur lateinische schrift', () {
    // nur Latein (mit Akzenten), Ziffern, Satzzeichen, ein paar Zeichen der App
    final ok = RegExp(r"^[\x20-\x7e -ɏ–…„“”●·\n]*$");
    for (final l in Lang.values) {
      final x = of(l);
      final all = <String>[
        x.back,
        x.pageLink,
        x.settingsTitle,
        x.grpGeneral,
        x.grpSecurity,
        x.grpConnect,
        x.grpMaps,
        x.grpMore,
        x.setLang,
        x.setCalc,
        x.setShake,
        x.valOn,
        x.valOff,
        x.notConnected,
        x.pageLegend,
        x.legendPlaces,
        x.legendWays,
        x.legendMarks,
        x.legendHow,
        x.pageMedia,
        x.setPower,
        x.setShare,
        x.wipeShort,
        x.pageName,
        x.linkQr,
        x.meshSettings,
        x.mapsExact,
        x.mapsOldHint,
        x.mapsCount(2),
        x.mapNoCountry('Peru'),
        x.mapOldCountry('Peru'),
        ...x.legendPoi,
        ...x.legendLines,
        x.linkLead,
        x.linkMine,
        x.linkMineInfo,
        x.linkShare,
        x.linkCopy,
        x.copied,
        x.linkShareText('x'),
        x.linkAdd,
        x.linkPasteHint,
        x.linkAddBtn,
        x.linkScan,
        x.linkPic,
        x.linkBad,
        x.linkNoQr,
        x.linkOwn,
        x.linkKnown('anna'),
        x.linkAddBody('b31c 0e4a'),
        x.linkNetOff,
        x.linkWaits,
        x.linkWaitNote,
        x.linkUsed,
        x.linkUsedNote,
        x.linkRenew,
        x.linkRenewInfo,
        x.linkRenewed,
        x.block,
        x.msgMenu,
        x.reply,
        x.copyText,
        x.delete,
        x.deleteInfo,
        x.deleteStops,
        x.replyTo('anna'),
        x.replyGone,
        x.replyStop,
        x.searchChats,
        x.searchHint,
        x.findNone,
        x.findTag,
        x.chatBox,
        x.muteToggle,
        x.muted,
        x.ttlTitle,
        x.ttlNever,
        x.ttlAfter('x'),
        x.ttlSub('x'),
        x.ttlInfo,
        x.pageBackup,
        x.backupLead,
        x.backupMake,
        x.passHint,
        x.passAgain,
        x.passShort,
        x.passDiffers,
        x.passInfo,
        x.backupSave,
        x.backupShare,
        x.backupWorking,
        x.backupSaved,
        x.backupFailed,
        x.backupNotIn,
        x.restoreTitle,
        x.restoreInfo,
        x.restorePick,
        x.restorePass,
        x.restoreOpen,
        x.restoreFound('anna', '1.2.2027', 3, 2),
        x.restoreWarn,
        x.restoreOnce,
        x.restoreBtn,
        x.restoreDone,
        ...x.restoreErrors,
        x.setupRestore,
        for (final m in [1, 5, 60, 120, 1440, 2880, 10080]) x.ttlSpan(m),
        x.timerSet(0),
        x.timerSet(60),
        x.send,
        x.searchingGps,
        x.noGpsLong,
        x.hops(1),
        x.hops(3),
        x.inMin(5),
        x.agoHours(2),
        x.fromYou('1,2 km', x.compass[1]),
        x.tagline,
        x.bootSlogan,
        x.contacts(1),
        x.contacts(4),
        x.noContactsHint,
        x.chatWith('anna', 2),
        x.draftInfo(40, 18, 49),
        x.photoInfo(64, 24, 16, true),
        x.votes(1),
        x.votes(3),
        x.voiceInfo('2.0'),
        x.photoSize(64, 24, 900),
        x.recording(3),
        x.voiceSize('2.0', 330),
        x.sentPos('8 m'),
        x.sosInNet(2),
        x.logoInfo('orb', 'a21'),
        x.radioStats(3, '120 b', '0 b'),
        x.radioOverhead,
        x.logoShort('orb'),
        x.encrypted,
        x.techToggle,
        x.helpTitle,
        ...x.help.keys,
        ...x.help.values,
        ...x.strengthWords,
        x.signal('stark'),
        x.peilTarget('anna'),
        x.peilStart,
        x.peilStartBtn,
        x.peilTurning(120),
        x.peilUnclear,
        x.peilGo,
        x.peilRecheck,
        x.peilAgainBtn,
        x.peilNear,
        x.peilNoCompass,
        x.peilPick,
        x.peilSem,
        x.nearbyHint,
        x.contactHint,
        x.addTitle('ben#b31c'),
        x.addBody('b31c 0e4a', 'ben', '5a21 77c0'),
        x.myAddress('192.168.1.5:47474'),
        x.status('on', ' · wifi 10.0.0.2', 1),
        x.sosQueued(null),
        x.sosQueued('8 m'),
        x.sosWaiting,
        x.startFailed,
        ...x.radioIssues,
        ...x.radioFixes.where((f) => f.isNotEmpty),
        x.logLink(3, true, 182),
        x.sumVoice(3),
        x.chatWith('ben', 0),
        ...x.tabs,
        ...x.receipts,
        ...x.sosCodes,
        ...x.attachMenu,
        ...x.stickerNames,
        ...x.logoNames,
        ...x.accentNames,
        ...x.phraseCats,
        ...x.phrases.values,
        x.phrasesTitle,
        x.phraseHint,
        x.phrasePicked(3, 33),

        ...x.notfallTabs,
        ...x.protectModes,
        ...x.markKinds,
        x.searchTitle,
        x.searchInfo,
        x.protectTitle,
        x.protectWarn,
        x.wipeBtn,
        x.wipeInfo,
        x.markHint,
        x.markAddTitle,
        ...x.safeStatus,
        x.safeTag,
        x.seekTag,
        x.safeTitle,
        x.safeInfo,
        x.safePeople,
        x.safePeopleN(0),
        x.safePeopleN(1),
        x.safePeopleN(4),
        x.safeName,
        x.safeWithPos,
        x.safeSend,
        x.safeSent('12:40'),
        x.seekHint,
        x.seekSend,
        x.seekSent('anna'),
        x.seekTooShort,
        x.safeInNet(3),
        x.seekingYou('anna'),
        x.seekingYouAct,
        x.receiptLegend,
        x.waitNoOne,
        x.longWay('anna'),
        x.failedInfo('anna'),
        x.resendBtn,
        x.receiptTitle,
        x.receiptSentAt,
        x.lageTitle,
        x.lageLink(0),
        x.lageLink(1),
        x.lageLink(3),
        x.lageSos(0),
        x.lageSos(1),
        x.lageSos(2),
        x.lageOk(2),
        x.lageHelp(1),
        x.lageHelp(2),
        x.lageNone(2),
        x.lagePeople,
        x.lageNoNews,
        x.lageLastHeard('11:05'),
        x.lageSafeDone('12:40'),
        x.lageConnected,
        x.groupTag,
        x.groupInvite,
        x.members(1),
        x.members(5),
        x.groupOpen,
        x.groupJoin,
        x.logGroupRemoved('ben'),
        x.newGroup,
        x.groupName,
        x.groupInviteWho,
        x.groupCreate,
        x.groupAdmin,
        x.groupInviteBtn,
        x.groupLeave,
        x.groupLeaveAsk('festival'),
        x.makeAdmin,
        x.removeMember,
        x.removeAsk('cara'),
        x.groupRemovedNote,
        x.deleteChat,
        x.groupDelivered(3, 5),
        x.groupRead(2, 5),
        x.receiptNotYet,
        x.groupFull,
        x.groupNearbyHint,
        x.groupInvited('ben'),
        x.groupNoContacts,
        x.groupCatchUp,
        x.groupInfoSem,
        x.iosHint,
        x.mapsInfo,
        x.mapsNoWeb,
        x.mapsSize(68, 9),
        x.mapsWhere,
        x.stageArea('darmstadt'),
        ...x.stageInfo.values,
        ...x.stageNames.values,
        x.mapsNoGps,
        ...x.continents.values,
        x.stageCoarse('europa'),
        x.mapsAll,
        x.mapsLoadBtn(77),
        x.mapsWaitWifi,
        x.mapsPrivacy,
        x.mapsNone,
        x.mapsNewHead,
        ...x.jobStates.values,
        x.mapsPause,
        x.mapsResume,
        x.mapsCancel,
        x.mapsStand('22.11.2026'),
        x.mapsSend,
        x.mapsRefresh,
        x.mapsDelete,
        x.mapsNearbyInfo,
        x.mapsSearch,
        x.mapsSearching,
        x.mapsNoneNearby,
        x.mapsGet,
        x.mapsGot,
        x.mapsSendTitle,
        x.mapsSendInfo,
        x.mapsStop,
        x.statusPeers(3),
        x.statusBattery(82),
        x.notfallTitle,
      ];
      for (final t in all) {
        expect(t.trim(), isNotEmpty, reason: l.name);
        expect(t.contains(r'$'), isFalse, reason: '${l.name}: "$t"');
        expect(ok.hasMatch(t), isTrue, reason: '${l.name}: "$t"');
      }
      // Platzhalter tauchen wirklich auf
      expect(x.chatWith('anna', 2), contains('anna'));
      expect(x.chatWith('anna', 2), contains('2'));
      expect(x.addBody('b31c 0e4a', 'ben', '5a21 77c0'), allOf(contains('b31c 0e4a'), contains('5a21 77c0')));
      expect(x.myAddress('192.168.1.5:47474'), contains('192.168.1.5:47474'));
      expect(x.longWay('anna'), contains('anna'));
      expect(x.failedInfo('anna'), contains('anna'));
      expect(x.groupDelivered(3, 5), allOf(contains('3'), contains('5')));
      expect(x.groupRead(2, 5), allOf(contains('2'), contains('5')));
      expect(x.groupLeaveAsk('festival'), contains('festival'));
      expect(x.removeAsk('cara'), contains('cara'));
    }
  });

  test('tuerkisch: echte buchstaben, kein falsches i', () {
    setLang(Lang.tr);
    expect(tr.sosCodes.first, 'yardım');
    expect(tr.tabs.last, '4 ben');
    expect(tr.noGps, 'gps yok');
  });

  test('notfallbausteine: feste nummern, eindeutig, unter 128', () {
    final codes = [for (final d in phraseCatalog) d.code];
    expect(codes.toSet().length, codes.length);
    expect(codes.every((c) => c > 0 && c < 128), isTrue);
    // die nummern sind protokoll: diese duerfen sich nie aendern
    expect(phraseDef(2)!.hasNum, isTrue);
    expect(phraseDef(20)!.cat, PhraseCat.need);
    expect(phraseDef(85)!.cat, PhraseCat.answer);
    expect(phraseBytes(const [(2, 4), (20, null), (84, 300)]), 2 + 1 + 3);
  });

  test('wechseln wirkt sofort', () {
    setLang(Lang.es);
    expect(tr.send, 'enviar');
    setLang(Lang.pt);
    expect(tr.send, 'enviar');
    setLang(Lang.fr);
    expect(tr.send, 'envoyer');
    setLang(Lang.en);
    expect(tr.send, 'send');
  });

  test('kleinschreibung ist aus den texten erzeugt und aktuell', () {
    for (final l in gen.langs) {
      final src = File('lib/l10n/s_$l.dart').readAsStringSync();
      final lower = File('lib/l10n/s_${l}_lower.dart').readAsStringSync();
      expect(lower, gen.lowerFile(src, l), reason: 's_${l}_lower.dart neu erzeugen: dart run tool/lower_strings.dart');
    }
  });

  test('kleinschreibung: nur text, nie namen oder code', () {
    expect(
      gen.lowerSource(r"f(n) => 'Hallo $Name ${n == 1 ? 'Eins' : x.Foo} OK';", 'de'),
      r"f(n) => 'hallo $Name ${n == 1 ? 'eins' : x.Foo} ok';",
    );
    expect(gen.lowerText(r'S O S\n\nLange drücken', 'de'), r'S O S\n\nlange drücken');
    expect(gen.lowerText('Kanal OffGrid · „OffGrid“ · OffGrid-Handy', 'de'), 'kanal OffGrid · „OffGrid“ · offgrid-handy');
    expect(gen.lowerText('VERSCHÜTTET', 'de'), 'VERSCHÜTTET');
    expect(gen.lowerText('Isı · İnternet · ASCII · PIN', 'tr'), 'ısı · internet · ascii · pin');
  });

  test('schreibung umschalten: standard klein, auf wunsch gross und klein', () {
    addTearDown(() => setNormalCase(false));
    setLang(Lang.de);
    expect(normalCase, isFalse);
    expect([tr.send, tr.safeTitle, Lang.de.label], ['senden', 'ich bin in sicherheit', 'deutsch']);
    setNormalCase(true);
    expect(tr.lang, Lang.de, reason: 'sprache bleibt');
    expect([tr.send, tr.safeTitle, Lang.de.label], ['Senden', 'Ich bin in Sicherheit', 'Deutsch']);
    for (final l in Lang.values) {
      setNormalCase(true);
      final big = of(l);
      setNormalCase(false);
      final small = of(l);
      expect(big.lang, l);
      expect(small.lang, l);
      expect(big.backBtn, isNot(small.backBtn), reason: '${l.name}: gross geschrieben');
    }
  });
}
