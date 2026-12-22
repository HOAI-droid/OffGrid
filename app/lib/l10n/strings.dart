// Texte der App in allen Sprachen. Jede Sprache ist eine eigene Klasse
// (s_de.dart, s_en.dart, ...), die [S] vollstaendig umsetzen muss: fehlt ein
// Text, meldet es schon der Compiler.
//
// Nur Sprachen mit lateinischer Schrift; alle anderen bekommen Englisch.
// Neue Texte: zuerst in s_en.dart, dann `S` hier und alle anderen Sprachen.
//
// Die Texte stehen in normaler Gross-/Kleinschreibung. Die App zeigt
// standardmaessig alles klein: s_xx_lower.dart wird daraus erzeugt
// (`dart run tool/lower_strings.dart`), nie von Hand geaendert.
import 'dart:ui' as ui;

import 's_de.dart';
import 's_de_lower.dart';
import 's_en.dart';
import 's_en_lower.dart';
import 's_es.dart';
import 's_es_lower.dart';
import 's_fr.dart';
import 's_fr_lower.dart';
import 's_pt.dart';
import 's_pt_lower.dart';
import 's_tr.dart';
import 's_tr_lower.dart';

enum Lang {
  de('Deutsch'),
  en('English'),
  es('Español'),
  fr('Français'),
  pt('Português'),
  tr('Türkçe');

  const Lang(this._label);

  final String _label;

  /// Name der Sprache in ihr selbst, in der eingestellten Schreibung.
  String get label => normalCase ? _label : _label.toLowerCase();

  static Lang? byCode(String? code) => Lang.values.where((l) => l.name == code).firstOrNull;
}

/// Normale Gross-/Kleinschreibung (Einstellungen > Darstellung); sonst alles klein.
bool normalCase = false;

S of(Lang l) => normalCase
    ? switch (l) {
        Lang.de => const SDe(),
        Lang.en => const SEn(),
        Lang.es => const SEs(),
        Lang.fr => const SFr(),
        Lang.pt => const SPt(),
        Lang.tr => const STr(),
      }
    : switch (l) {
        Lang.de => const SDeLower(),
        Lang.en => const SEnLower(),
        Lang.es => const SEsLower(),
        Lang.fr => const SFrLower(),
        Lang.pt => const SPtLower(),
        Lang.tr => const STrLower(),
      };

/// Aktuelle Texte. Wechselt mit [setLang]. Kurz: `tr.send`, `tr.hops(2)`.
S tr = const SEnLower();

void setLang(Lang l) => tr = of(l);

/// Text in der eingestellten Schreibung (fuer die wenigen, die auch im
/// Kleinschrift-Stil gross geschrieben vorliegen).
String inCase(String s) =>
    normalCase ? s : (tr.lang == Lang.tr ? s.replaceAll('İ', 'i').replaceAll('I', 'ı') : s).toLowerCase();

/// Schreibung umschalten (behaelt die Sprache).
void setNormalCase(bool on) {
  normalCase = on;
  tr = of(tr.lang);
}

/// Sprache des Geraets, falls unterstuetzt, sonst Englisch.
Lang deviceLang() {
  for (final l in ui.PlatformDispatcher.instance.locales) {
    final x = Lang.byCode(l.languageCode);
    if (x != null) return x;
  }
  return Lang.en;
}

abstract class S {
  Lang get lang;

  // ------------------------------------------------------------ allgemein
  String get back;
  String get backBtn;
  String get send;
  String get ok;
  String get close;
  String get you;
  String get none;
  String get chat;
  String get searchingGps;
  String get noGps;
  String get noGpsLong;
  String hops(int n);
  String get now;
  String inMin(int m);
  String inHours(int h);
  String agoMin(int m);
  String agoHours(int h);
  List<String> get compass;
  String get nearYou;
  String fromYou(String dist, String dir);

  // ------------------------------------------------------------ start
  String get tagline;
  String get bootKeys;
  String get bootPack;
  String get bootReady;
  String get bootOn;
  String get bootSlogan;
  String get startApp;

  // ------------------------------------------------------------ navigation
  List<String> get tabs;
  String get sosSemantic;
  String get sosReceived;
  String get tap;

  // ------------------------------------------------------------ chats
  String contacts(int n);
  String get noContacts;
  String get noContactsHint;
  String get whoNearby;
  String get typing;
  String get noMessage;
  String chatWith(String name, int unread);
  String get receiptLegend;
  List<String> get receipts;

  // ------------------------------------------------------------ chat
  String get noSensors;
  String get sendFailed;
  String get stickerSem;
  String get attachSem;
  String get messageHint;
  String draftInfo(int chars, int packed, int air);
  List<String> get stickerNames;

  // ------------------------------------------------------------ inhalte
  String get photoSem;
  String get position;
  String get onMap;
  String get onMapSem;
  String get meetTitle;
  String get noName;
  String get sensors;
  String get battery;
  String get pressure;
  String get altitude;
  String get temperature;
  String get humidity;
  String photoInfo(int w, int h, int levels, bool color);
  String get unknownContent;
  String get poll;
  String answerSem(String o);
  String get tapToVote;
  String votes(int n);
  String get stop;
  String get playSem;
  String voiceInfo(String secs);
  List<String> get attachMenu;

  // ------------------------------------------------------------ erstellen
  String get pollTitle;
  String get question;
  String answer(String letter);
  String get addAnswer;
  String get meetHere;
  String get meetHint;
  String at(String time);
  String get photoAscii;
  String get colorOn;
  String get colorOff;
  String photoSize(int w, int h, int bytes);
  String get photoBig;
  String get voiceTitle;
  String get voiceIntro;
  String recording(int secs);
  String voiceSize(String secs, int bytes);
  String get noMic;
  String get recStart;
  String get listen;
  String get photo;
  String get camera;
  String get gallery;

  // ------------------------------------------------------------ kurzform
  String get sumPosition;
  String get sumMeet;
  String get sumPoll;
  String get sumVote;
  String get sumSensors;
  String get sumPhoto;
  String sumVoice(int secs);
  String get sumContent;

  // ------------------------------------------------------------ karte
  String get mapTitle;
  String get loadingMap;
  String get zoomIn;
  String get zoomOut;
  String get toMe;
  String get meetDefault;

  // ------------------------------------------------------------ sos
  String get sosTitle;
  String get sosSendSem;
  String get sosIdle;

  /// SOS gedrueckt, aber noch keine Verbindung.
  String get sosWaiting;

  /// Der Funk-Kern liess sich nicht starten.
  String get startFailed;

  /// Hinweis unter dem SOS-Knopf, solange niemand in Reichweite ist ([acc] = Genauigkeit).
  String sosQueued(String? acc);

  /// Was dem Funk fehlt, je [RadioIssue] (off, unauthorized, unsupported, browser, pick).
  List<String> get radioIssues;

  /// Knopf zur Abhilfe je [RadioIssue]; leer = kein Knopf.
  List<String> get radioFixes;
  String get sosSent;
  String get sentNoPos;
  String sentPos(String acc);
  String sosInNet(int n);
  List<String> get sosCodes;
  String get unknown;
  String get positionUnknown;

  // ------------------------------------------------------------ ich
  String get meTitle;
  String get name;
  String get renameSem;
  String logoInfo(String style, String v);
  String get logoStyle;
  List<String> get logoNames;
  String get newVariant;
  String get appearance;
  String accentSem(String n);
  List<String> get accentNames;
  String get animation;
  String get scanlines;
  String get language;
  String get languageAuto;

  // ------------------------------------------------------------ mesh
  String get radioTitle;
  String radioStats(int frames, String sent, String stored);
  String get logTitle;
  String get searching;
  String get nearbyHint;
  String get contactHint;
  String get addContact;
  String addTitle(String handle);
  String addBody(String fp, String name, String mine);
  String get cancel;
  String get matches;
  String get wifi;

  /// Zuletzt gemessene Empfangsrate einer Verbindung, z. B. "zuletzt 42 kB/s".
  String lastRate(String r);
  String get enduranceToggle;
  String get enduranceInfo;
  String get enduranceOn;
  String get enduranceHint;
  String get switchOn;
  String wakesPerMin(int n);
  String loraState(int airtime, int queued, int held);
  String get notOverLora;
  String get bigText;
  String get normalCaseToggle;
  String get noWifi;
  String myAddress(String a);
  String get connect;
  String get connected;
  String get unreachable;

  // ------------------------------------------------------------ funk-zustand
  List<String> get bleStates;
  String status(String ble, String wifi, int near);
  String get wifiNoNet;
  /// WLAN ohne gemeinsames Netz ist an (Wi-Fi Aware/Direct, Multipeer).
  String get wifiDirect;

  // Meshtastic-Weg
  String get mtInfo;
  String get mtScan;
  String get mtStop;
  String get mtNone;
  /// [state]: MtState.index (off, connecting, config, ready, noSlot).
  String mtStatus(int state, String n, int s);
  String mtStats(int a, int b, int c);
  String get mtForget;
  String logStarted(String h, String adv);
  String logContact(String h);
  String logHello(String h);
  String logSos(String h);
  String logConnecting(String n);
  String logWifiConnecting(String a);
  String logWifiUnreachable(String a);
  String logLink(int link, bool me, int chunk);
  String logLinkDown(int link);

  // ------------------------------------------------------------ einrichtung
  String get setupTitle;
  String get yourName;
  String get nameHint;
  String get done;

  String get contrast;
  String get viewDots;
  String get viewAscii;
  String get brightness;

  // ------------------------------------------------------------ notfallbausteine
  String get phrasesTitle;
  String get phraseHint;
  /// lage, bedarf, gesundheit, gefahr, antwort (wie [PhraseCat])
  List<String> get phraseCats;
  String get phraseUnknown;
  String phrasePicked(int n, int b);
  /// Code → Text, `#` = Zahl
  Map<int, String> get phrases;

  // ------------------------------------------------------------ sicher / personensuche
  String get safeTag;
  String get seekTag;
  /// notruf, sicher, personen
  List<String> get notfallTabs;
  String get safeTitle;
  String get safeInfo;
  /// 0 sicher, 1 leicht verletzt, 2 unterkunft, 3 verlasse gebiet, 4 hilfe nicht dringend (Protokoll)
  List<String> get safeStatus;
  String get safePeople;
  String safePeopleN(int n);
  String get safeName;
  String get safeWithPos;
  String get safeSend;
  String safeSent(String t);
  String get seekHint;
  String get seekSend;
  String seekSent(String q);
  String get seekTooShort;
  String safeInNet(int n);
  String seekingYou(String q);
  String get seekingYouAct;

  // ------------------------------------------------------------ app weitergeben / browser-gast
  String get webIntro;
  String get webGetApk;
  String get webApkHint;
  String get webOpenBrowser;
  String get webBrowserHint;
  String get webNothing;
  String get guestTitle;
  String get guestIntro;
  String get guestYourName;
  String get guestStart;
  String get guestConnecting;
  String guestConnected(String a);
  String get guestLost;
  String get guestWaiting;
  String guestChatWith(String a);
  String get guestWrite;
  String get guestTabChat;
  String get guestNoGps;
  String get guestSosIdle;
  String get guestSosArmed;
  String get shareInfo;
  String get shareHotspot;
  String get shareNoNet;
  String shareStats(int a, int b, int c);
  String shareHotspotFailed(String a);
  String get shareOwnWifi;
  String get buriedBtn;
  String get buriedHint;
  String get buriedTitle;
  String get buriedBeacon;
  String buriedBattery(int pct, String left);
  String get buriedNoBattery;
  String duration(int d, int h);
  List<String> get buriedTips;
  String get buriedSendNow;
  String get buriedStop;
  String sosRepeats(int n);
  String logBuriedOn(String adv);
  String get logBuriedOff;
  String logBuriedSeen(String n, int rssi);
  String get searchTitle;
  String get searchInfo;
  String get searchSoundOn;
  String get searchSoundOff;
  String get searchNone;
  String get searchWarmer;
  String get searchColder;
  String get searchSteady;
  String searchDist(String d);
  String searchSeen(int s);
  String get searchFoundBtn;
  String searchFoundBy(String who, String at);
  String logFound(String a, String b);
  String get protectTitle;
  List<String> get protectModes;
  String get protectWarn;
  String get wipeBtn;
  String get wipeInfo;
  String logProtect(String m);
  List<String> get markKinds;
  String get markHint;
  String get markAddTitle;
  String markSent(String k);
  String markInfo(int yes, int no, String ago, int known);
  String markLeft(String d);
  String get markYes;
  String get markNo;
  String get bgInfo;
  String bgText(int n);
  String get bgBuried;
  String get protectBlink;
  String get calcTitle;
  String get calcBtn;
  String get calcInfo;
  String get calcCodeHint;
  String get calcStart;
  String get calcBadCode;

  // ------------------------------------------------------------ rueckkanal zum notruf
  /// Eigener Notruf: so viele Handys haben ihn angezeigt.
  String sosHeard(int n);

  /// So viele Helfer sind unterwegs.
  String sosOnTheWay(int n);

  /// Ankunft in [m] Minuten bzw. ohne Zeitangabe.
  String sosEta(int m);
  String get sosEtaNone;

  /// Akkustand des Notrufenden.
  String sosBattery(int b);

  /// Hinweis: der Notruf wiederholt sich bis zur Entwarnung.
  String get sosRepeatInfo;
  String get sosEnd;
  String get sosEndHint;

  /// Entwarnung um [time].
  String sosEnded(String time);
  String get sosComeBtn;
  String get sosComeChange;
  String get sosReplyBtn;
  String get sosMapBtn;
  String get sosComeTitle;
  String get sosComeWithPos;

  /// Ich bin unterwegs ([eta] z. B. "ca. 10 min").
  String sosYouComing(String eta);

  /// Kontakt aus einem Notruf, noch nicht geprueft.
  String get sosContactNote;
  String get sosContactKeep;

  // hilfe, technische angaben, peilen
  String get radioOverhead;
  String logoShort(String style);
  String get encrypted;
  String get techToggle;
  String get techTitle;
  String get helpTitle;

  /// Begriff -> ein, zwei Saetze Erklaerung.
  Map<String, String> get help;

  /// schwach, mittel, stark
  List<String> get strengthWords;
  String signal(String word);
  String peilTarget(String who);
  String get peilStart;
  String get peilStartBtn;
  String peilTurning(int deg);
  String get peilUnclear;
  String get peilGo;
  String get peilRecheck;
  String get peilAgainBtn;
  String get peilNear;
  String get peilNoCompass;
  String get peilPick;
  String get peilSem;

  /// Eigene Nachricht wartet, weil niemand in Reichweite ist: was hilft.
  String get waitNoOne;

  /// Seit einer Stunde unterwegs, noch nicht angekommen.
  String longWay(String name);

  /// Nach 24 h nicht angekommen.
  String failedInfo(String name);
  String get resendBtn;

  /// Verlauf einer eigenen Nachricht (Antippen).
  String get receiptTitle;
  String get receiptSentAt;

  /// Lage (nur in einer Krise sichtbar, oben in der Chatliste).
  String get lageTitle;
  String lageLink(int n);
  String lageSos(int n);
  String lageOk(int n);
  String lageHelp(int n);
  String lageNone(int n);
  String get lagePeople;
  String get lageNoNews;
  String lageLastHeard(String time);
  String lageSafeDone(String time);
  String get lageConnected;
  /// Internet als zusaetzlicher Weg (oeffentliche Relays, Punkt 14b).
  String get netTitle;
  String get netToggle;
  String get netMobileToggle;
  String get netInfo;
  String get netProtectOff;
  String netLine(int up, int total);
  String get netLineOff;

  /// Relay-Zustaende: aus, verbinde, verbunden, gestoert.
  List<String> get relayStates;
  String get logNetOn;
  String get logNetOff;
  String logNet(int up, int total);
  /// Gruppen (Punkt 10).
  String get groupTag;
  String get groupInvite;
  String members(int n);
  String get groupOpen;
  String get groupJoin;
  String logGroupRemoved(String who);
  String get newGroup;
  String get groupName;
  String get groupInviteWho;
  String get groupCreate;
  String get groupAdmin;
  String get groupInviteBtn;
  String get groupLeave;
  String groupLeaveAsk(String name);
  String get makeAdmin;
  String get removeMember;
  String removeAsk(String who);
  String get groupRemovedNote;
  String get deleteChat;
  String groupDelivered(int d, int n);
  String groupRead(int r, int n);
  String get receiptNotYet;
  String get groupFull;
  String get groupNearbyHint;
  String groupInvited(String who);
  String get groupNoContacts;
  String get groupCatchUp;
  String get groupInfoSem;
  /// iPhone-Hinweis unter mesh (Punkt 8).
  String get iosHint;
  // Offline-Karten
  String get mapsInfo;
  String get mapsNoWeb;
  String mapsSize(int dl, int kept);
  String get mapsWhere;
  String stageArea(String town);
  Map<String, String> get stageInfo;
  Map<String, String> get stageNames;
  String get mapsNoGps;
  /// Schluessel: Continent-Name klein geschrieben.
  Map<String, String> get continents;
  String stageCoarse(String continent);
  String get mapsAll;
  String mapsLoadBtn(int mb);
  String get mapsWaitWifi;
  String get mapsPrivacy;
  String get mapsNone;
  String get mapsNewHead;
  /// Schluessel: JobState-Name klein geschrieben.
  Map<String, String> get jobStates;
  String get mapsPause;
  String get mapsResume;
  String get mapsCancel;
  String mapsStand(String date);
  String get mapsSend;
  String get mapsRefresh;
  String get mapsDelete;
  String get mapsNearbyInfo;
  String get mapsSearch;
  String get mapsSearching;
  String get mapsNoneNearby;
  String get mapsGet;
  String get mapsGot;
  String get mapsSendTitle;
  String get mapsSendInfo;
  String get mapsStop;
  // Einstellungen und Legende
  String get settingsTitle;
  String get grpGeneral;
  String get grpSecurity;
  String get grpConnect;
  String get grpMaps;
  String get grpMore;
  String get setLang;
  String get setCalc;
  String get setShake;
  String get valOn;
  String get valOff;
  String get notConnected;
  String get pageLegend;
  String get legendPlaces;
  String get legendWays;
  String get legendMarks;
  String get legendHow;
  String get setPower;
  String get setShare;
  String get wipeShort;
  String get pageMedia;
  String get pageName;
  String get linkQr;
  String get meshSettings;
  String get mapsExact;
  String get mapsOldHint;
  String mapsCount(int n);
  String mapNoCountry(String c);
  String mapOldCountry(String c);
  /// Reihenfolge wie poiSigns (map/map_scene.dart).
  List<String> get legendPoi;
  /// Autobahn, Haupt-, Land-, Nebenstrasse, Weg, Bahn, Wasser, Wald, Haeuser.
  List<String> get legendLines;

  // standort fuer eine weile teilen
  /// Standort fuer eine Weile teilen: Kopf der Karte im Chat.
  String get liveTitle;
  String get liveOver;
  String get liveSend;
  String get liveOnce;
  String get liveFor;
  String liveHours(int h);
  String liveAbout(String who, String t);
  String liveAboutGroup(String who, String t);
  String get liveHidden;
  String get liveShare;
  String get liveStop;
  /// `noch 59 min`
  String liveLeft(String t);
  String liveUntil(String t);
  String liveLast(String ago);
  /// Balken auf der Karte.
  String liveTo(String who);
  String liveEnded(String t);
  String liveSilent(String who);

  // karte: suchen
  String get mapSearch;
  /// Grau im Suchfeld der Karte, danach das Beispiel.
  String get mapSearchLabel;
  String get mapSearchHint;
  String get findNear;
  String get findPlaces;
  String get findStreets;
  String get findSpots;
  String get findStreet;
  String get findNote;
  String get findFromCenter;
  String get findWorking;
  String get findNothing;
  /// Kasten unter den Treffern: wofuer die genaue Karte da ist.
  String findExactHave(String c);
  String get findExactNone;
  String get findLoadHere;
  String findLoadAt(String c);
  String get findLoadOther;
  String get findLoadAsk;
  String get beeline;
  String findSent(String n);
  /// Stadt, Kleinstadt, Dorf, Ortsteil, Gewaesser.
  List<String> get findPlaceKinds;
  /// Andere Woerter fuer [legendPoi], gleiche Reihenfolge, mit Komma getrennt.
  List<String> get findWords;
  // Statuszeile oben
  String statusPeers(int n);
  String statusBattery(int p);
  String get notfallTitle;

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  String get statusSetup;
  String get sosHold;
  String get sosHoldSub;
  String get quickTitle;
  String get rescueBtn;
  String modeActive(String m);
  String get identityTitle;
  String get pagePower;
  String get pageLora;
  String get pageShare;
  String get pageContact;
  String get pageMaps;
  String get pageMesh;
  String get pageSafe;
  String get pageSearch;
  String get transports;
  String meshLine(int n, int h);
  String get peersTitle;
  String get relayTitle;
  String get relayOn;
  String get relayOff;
  String relayInfo(int n, int k);
  String get meshLegend;
  String get safeSection;
  String get seekSection;
  String get seekLabel;
  String get nameLabel;
  String get inputLabel;
  String get statusLabel;
  String get statusNone;
  String get peopleCount;
  String get buriedActive;
  String get buriedCall;
  String buriedCallInfo(int n, String at);
  String get buriedEnergy;
  String get buriedEco;
  String get tipsTitle;
  String get searchShort;
  String get signalLabel;
  String get distLabel;
  String get trendLabel;
  String get detectedTitle;
  String get setupWelcome;
  String get langHead;
  String get nameHead;
  String get keyLine;
  String get logoLine;
  String get mapHead;
  String get finish;
  String get mapsSource;
  String get sizeLabel;
  String get installed;
  String get ready;
  String get mapTransfer;
  String get wifiOnly;
  String get shareLead;
  String get shareStart;
  String get shareStep1;
  String get shareStep2;
  String shareNet(String s);
  String sharePass(String s);
  String get guestHead;
  String get fpLabel;
  String get fpCheck;
  String fpCompare(String mine);
  String get verified;
  String get unverified;
  String get verifyBtn;
  String get cryptoTitle;
  String get cryptoInfo;
  String get radioModule;
  String get noModule;
  String get outdated;
  String loraRows(int air, int queued, int held);
  String get bridgeTitle;
  String get trafficTitle;
  String trafficInfo(int n, String b);
  String get bgService;
  String get batteryTitle;
  String get batteryLevel;
  String get queueTitle;
  String queueInfo(int k);
  String get queuePrio;
  String get queueOrder;
  String get langSelector;
  String get voiceBox;
  String get voiceBoxInfo;
  String get logoPicker;
  String get activeLogo;
  String get quickSend;
  String get quickTo;
  String quickSent(String who);
  String get sosKind;
  String get activeTag;
  String get foundLabel;
  String get bgPause;
  String get bgResume;
  String queueWaiting(int n);
  String get audioTest;
  String get playTest;
  String get photoQuality;
  String get resolution;
  String get rendering;
  String get moduleHint;
  String get wipeChat;

  /// Kontakt loeschen und blockieren.
  String get blocked;
  String get blockedNote;
  String get unblock;
  String get deleteContact;
  String get blockContact;
  String get unblockContact;
  String get youHere;
  List<List<String>> get protectPoints;
  List<String> get guestPoints;

  // kontakt-link, chat, sicherung
  String get pageLink;
  String get linkLead;
  String get linkMine;
  String get linkMineInfo;
  String get linkShare;
  String get linkCopy;
  String get copied;
  String linkShareText(String url);
  String get linkAdd;
  String get linkPasteHint;
  String get linkAddBtn;
  String get linkScan;
  String get linkPic;
  String get linkBad;
  String get linkNoQr;
  String get linkOwn;
  String linkKnown(String who);
  String linkAddBody(String fp);
  String get linkNetOff;
  String get linkWaits;
  String get linkWaitNote;
  String get linkUsed;
  String get linkUsedNote;
  String get linkRenew;
  String get linkRenewInfo;
  String get linkRenewed;
  String get block;
  String get msgMenu;
  String get reply;
  String get copyText;
  String get delete;
  String get deleteInfo;
  String get deleteStops;
  String replyTo(String who);
  String get replyGone;
  String get replyStop;
  String get searchChats;
  String get findTag;
  String get searchHint;
  String get findNone;
  String get chatBox;
  String get muteToggle;
  String get muted;
  String get ttlTitle;
  String get ttlNever;
  String ttlAfter(String span);
  String ttlSub(String span);
  String get ttlInfo;
  String get pageBackup;
  String get backupLead;
  String get backupMake;
  String get passHint;
  String get passAgain;
  String get passShort;
  String get passDiffers;
  String get passInfo;
  String get backupSave;
  String get backupShare;
  String get backupWorking;
  String get backupSaved;
  String get backupFailed;
  String get backupNotIn;
  String get restoreTitle;
  String get restoreInfo;
  String get restorePick;
  String get restorePass;
  String get restoreOpen;
  String restoreFound(String name, String date, int contacts, int chats);
  String get restoreWarn;
  String get restoreOnce;
  String get restoreBtn;
  String get restoreDone;
  List<String> get restoreErrors;
  String get setupRestore;

  /// "1 Stunde", "2 Tage" ... aus Minuten.
  String ttlSpan(int min);
  String timerSet(int min);
}

/// Minuten in der groessten glatten Einheit: (Anzahl, 0 Minuten, 1 Stunden, 2 Tage, 3 Wochen).
(int, int) spanOf(int min) => min > 0 && min % 10080 == 0
    ? (min ~/ 10080, 3)
    : min > 0 && min % 1440 == 0
        ? (min ~/ 1440, 2)
        : min > 0 && min % 60 == 0
            ? (min ~/ 60, 1)
            : (min, 0);
