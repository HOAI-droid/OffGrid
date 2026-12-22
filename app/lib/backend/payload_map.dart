// Umrechnung zwischen dem Rust-Payload (flutter_rust_bridge) und dem
// Dart-Modell [Attach], dazu Foto/Sprache ueber den Rust-Kern.
import 'dart:typed_data';

import '../src/rust/api/content.dart' as c;
import '../src/rust/api/radio.dart' as rr show SendInfo;
import 'backend.dart';

c.PayloadKind _kind(AttachKind k) => switch (k) {
      AttachKind.phrases => c.PayloadKind.status,
      AttachKind.position => c.PayloadKind.position,
      AttachKind.meet => c.PayloadKind.meet,
      AttachKind.poll => c.PayloadKind.poll,
      AttachKind.vote => c.PayloadKind.vote,
      AttachKind.sensor => c.PayloadKind.sensor,
      AttachKind.image => c.PayloadKind.image,
      AttachKind.voice => c.PayloadKind.voice,
      AttachKind.sos => c.PayloadKind.sos,
      AttachKind.safe => c.PayloadKind.safe,
      AttachKind.seek => c.PayloadKind.seek,
      AttachKind.other => c.PayloadKind.other,
      AttachKind.invite => c.PayloadKind.invite,
      AttachKind.live => c.PayloadKind.live,
    };

c.Payload toPayload(Attach a, [Extra w = const Extra()]) => _payload(_kind(a.kind), a, w);

/// Text, Sticker und die Einstellung "loescht sich nach ..." (fuer Antworten
/// und Nachrichten, die sich selbst loeschen).
c.Payload textPayload(String t, Extra w) => _payload(c.PayloadKind.text, Attach(AttachKind.other, text: t), w);
c.Payload stickerPayload(int n, Extra w) => _payload(c.PayloadKind.sticker, Attach(AttachKind.other, num: n), w);
c.Payload timerPayload(int minutes) => _payload(c.PayloadKind.timer, const Attach(AttachKind.other), Extra(ttl: minutes));

Extra wrapOf(c.Payload? p) => p == null || p.kind == c.PayloadKind.timer
    ? const Extra()
    : Extra(reply: p.reply, replyKey: p.replyKey, ttl: p.ttl);

c.Payload _payload(c.PayloadKind kind, Attach a, Extra w) => c.Payload(
      kind: kind,
      text: a.text,
      num: a.num,
      choice: a.choice,
      options: a.options,
      lat: a.lat,
      lon: a.lon,
      accM: a.accM,
      timeS: BigInt.from(a.timeS),
      battery: a.battery,
      pressureHpa: a.pressureHpa,
      altitudeM: a.altitudeM,
      tempC: a.tempC,
      humidity: a.humidity,
      width: a.width,
      height: a.height,
      levels: a.levels,
      color: a.color,
      shades: Uint8List.fromList(a.shades),
      colors: Uint8List.fromList(a.colors),
      mode: a.mode,
      data: Uint8List.fromList(a.data),
      nums: Int32List.fromList(a.nums),
      key: a.key,
      reply: w.reply,
      replyKey: w.replyKey,
      ttl: w.ttl,
    );

/// `null` fuer Text und Sticker (die stehen in [MeshEv.text]).
Attach? fromPayload(c.Payload? p) {
  if (p == null) return null;
  final k = switch (p.kind) {
    c.PayloadKind.text || c.PayloadKind.sticker || c.PayloadKind.timer || c.PayloadKind.hello => null,
    c.PayloadKind.status => AttachKind.phrases,
    c.PayloadKind.position => AttachKind.position,
    c.PayloadKind.meet => AttachKind.meet,
    c.PayloadKind.poll => AttachKind.poll,
    c.PayloadKind.vote => AttachKind.vote,
    c.PayloadKind.sensor => AttachKind.sensor,
    c.PayloadKind.image => AttachKind.image,
    c.PayloadKind.voice => AttachKind.voice,
    c.PayloadKind.sos => AttachKind.sos,
    c.PayloadKind.safe => AttachKind.safe,
    c.PayloadKind.seek => AttachKind.seek,
    c.PayloadKind.other => AttachKind.other,
    c.PayloadKind.invite => AttachKind.invite,
    c.PayloadKind.live => AttachKind.live,
  };
  if (k == null) return null;
  return Attach(
    k,
    text: p.text,
    num: p.num,
    choice: p.choice,
    options: p.options,
    lat: p.lat,
    lon: p.lon,
    accM: p.accM,
    timeS: p.timeS.toInt(),
    battery: p.battery,
    pressureHpa: p.pressureHpa,
    altitudeM: p.altitudeM,
    tempC: p.tempC,
    humidity: p.humidity,
    width: p.width,
    height: p.height,
    levels: p.levels,
    color: p.color,
    shades: p.shades,
    colors: p.colors,
    mode: p.mode,
    data: p.data,
    nums: p.nums,
    key: p.key,
  );
}

Sent sentOf(rr.SendInfo s) =>
    Sent(msgId: s.msgId, textBytes: s.textBytes, packedBytes: s.packedBytes, wireBytes: s.wireBytes);

/// Foto, Sprache und WAV ueber den Rust-Kern (fuer [RustBackend] und [LiveBackend]).
mixin RustMedia on Backend {
  @override
  Attach photo(Uint8List rgba, int width, int height,
          {int cols = 64,
          int levels = 16,
          bool color = true,
          double contrast = 1,
          double brightness = 0,
          bool dots = false}) =>
      fromPayload(c.imageFromRgba(
          rgba: rgba,
          width: width,
          height: height,
          cols: cols,
          levels: levels,
          color: color,
          contrast: contrast,
          brightness: brightness,
          dots: dots))!;

  @override
  Attach voice(Int16List pcm, int sampleRate) =>
      fromPayload(c.voiceEncode(pcm: pcm, sampleRate: sampleRate, mode: 1))!;

  @override
  Uint8List voiceWav(Attach a) => c.voiceWav(p: toPayload(a));
}
