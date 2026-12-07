//! Antworten der Demo-Kontakte (ben, anna, cara, camp) in den Sprachen der App.

use og_core::content::{Content, Phrase};

/// Worauf ein Bot antwortet.
#[derive(Clone, Copy)]
pub(crate) enum Topic {
    Meet,
    Position,
    Photo,
    Voice,
    Sensor,
}

fn lang_idx(lang: &str) -> usize {
    match lang {
        "de" => 0,
        "es" => 2,
        "fr" => 3,
        "pt" => 4,
        "tr" => 5,
        _ => 1,
    }
}

/// Frage nach dem Ort? ("wo", "where", "dónde", "où", "onde", "nerede")
fn asks_where(t: &str) -> bool {
    let t: String = t
        .to_lowercase()
        .chars()
        .map(|c| {
            if c.is_alphanumeric() || c == '\'' {
                c
            } else {
                ' '
            }
        })
        .collect();
    let t = format!(" {t} ");
    [
        " wo ",
        " where ",
        " dónde ",
        " donde ",
        " où ",
        " ou ",
        " onde ",
        " nerede",
        " neredesin",
    ]
    .iter()
    .any(|w| t.contains(w))
}

const WHERE: [&str; 6] = [
    "am alten wasserturm, komm einfach vorbei",
    "at the old water tower, just come over",
    "en la vieja torre de agua, ven cuando quieras",
    "au vieux château d'eau, passe quand tu veux",
    "na velha caixa d'água, pode vir",
    "eski su kulesinin yanındayım, gel",
];

pub(crate) fn reply_text(name: &str, turn: usize, incoming: &str, lang: &str) -> String {
    let l = lang_idx(lang);
    if asks_where(incoming) {
        return WHERE[l].into();
    }
    if incoming.to_lowercase().contains("ping") {
        return "pong :)".into();
    }
    let lines: [&[&str]; 6] = match name {
        "anna" => [
            &[
                "hab dich! empfang ist mies, aber das mesh hält",
                "bin gleich am treffpunkt, ca. 20 min",
                "ben hat die nachricht weitergereicht, cool oder?",
                "alles gut hier, akku noch 60%",
            ],
            &[
                "got you! reception is bad, but the mesh holds",
                "almost at the meeting point, about 20 min",
                "ben passed the message on, cool right?",
                "all good here, battery still 60%",
            ],
            &[
                "¡te recibo! la cobertura es mala, pero la malla aguanta",
                "casi en el punto de encuentro, unos 20 min",
                "ben reenvió el mensaje, ¿genial, no?",
                "todo bien aquí, batería al 60%",
            ],
            &[
                "je te reçois ! le réseau est mauvais, mais le maillage tient",
                "presque au rendez-vous, environ 20 min",
                "ben a relayé le message, cool non ?",
                "tout va bien ici, batterie encore à 60%",
            ],
            &[
                "te recebi! o sinal está ruim, mas a malha aguenta",
                "quase no ponto de encontro, uns 20 min",
                "o ben repassou a mensagem, legal né?",
                "tudo bem aqui, bateria ainda em 60%",
            ],
            &[
                "seni aldım! çekim kötü ama ağ dayanıyor",
                "buluşma noktasına az kaldı, yaklaşık 20 dk",
                "ben mesajı iletti, harika değil mi?",
                "burada her şey yolunda, pil hâlâ %60",
            ],
        ],
        "ben" => [
            &[
                "jo, bin da",
                "hab wasser und powerbank dabei",
                "treffpunkt bleibt wie besprochen?",
            ],
            &[
                "yep, i'm here",
                "got water and a power bank",
                "meeting point as agreed?",
            ],
            &[
                "sí, estoy aquí",
                "llevo agua y una batería externa",
                "¿el punto de encuentro sigue igual?",
            ],
            &[
                "oui, je suis là",
                "j'ai de l'eau et une batterie externe",
                "le rendez-vous reste comme prévu ?",
            ],
            &[
                "sim, estou aqui",
                "tenho água e um carregador portátil",
                "o ponto de encontro continua o combinado?",
            ],
            &[
                "evet, buradayım",
                "yanımda su ve powerbank var",
                "buluşma noktası konuştuğumuz gibi mi?",
            ],
        ],
        "cara" => [
            &["angekommen!", "sehe dich auf der karte", "bis später"],
            &["arrived!", "i see you on the map", "see you later"],
            &["¡llegué!", "te veo en el mapa", "hasta luego"],
            &["arrivée !", "je te vois sur la carte", "à plus tard"],
            &["cheguei!", "te vejo no mapa", "até mais"],
            &["vardım!", "seni haritada görüyorum", "sonra görüşürüz"],
        ],
        _ => [
            &["ok", "verstanden"],
            &["ok", "got it"],
            &["ok", "entendido"],
            &["ok", "compris"],
            &["ok", "entendido"],
            &["tamam", "anlaşıldı"],
        ],
    };
    let ls = lines[l];
    ls[turn % ls.len()].into()
}

pub(crate) fn reply_topic(t: Topic, lang: &str) -> String {
    let l = lang_idx(lang);
    let r: [&str; 6] = match t {
        Topic::Meet => [
            "bin dabei, sehe den treffpunkt",
            "i'm in, i see the meeting point",
            "me apunto, veo el punto de encuentro",
            "je viens, je vois le rendez-vous",
            "estou dentro, vejo o ponto de encontro",
            "katılıyorum, buluşma noktasını görüyorum",
        ],
        Topic::Position => [
            "hab deine position, komme hin",
            "got your position, coming over",
            "tengo tu posición, voy para allá",
            "j'ai ta position, j'arrive",
            "tenho sua posição, estou indo",
            "konumunu aldım, geliyorum",
        ],
        Topic::Photo => [
            "schickes foto!",
            "nice photo!",
            "¡bonita foto!",
            "jolie photo !",
            "foto legal!",
            "güzel fotoğraf!",
        ],
        Topic::Voice => [
            "hab deine sprachnachricht gehört",
            "heard your voice message",
            "escuché tu mensaje de voz",
            "j'ai écouté ton message vocal",
            "ouvi sua mensagem de voz",
            "sesli mesajını dinledim",
        ],
        Topic::Sensor => [
            "danke, sieht gut aus",
            "thanks, looks good",
            "gracias, se ve bien",
            "merci, ça a l'air bien",
            "valeu, parece bom",
            "teşekkürler, iyi görünüyor",
        ],
    };
    r[l].into()
}

// Notfallbausteine (Katalog in app/lib/backend/phrases.dart, Codes sind fest).
const HELP: u8 = 5;
const INJURED: u8 = 3;
const UNDERSTOOD: u8 = 82;
const HELP_COMING: u8 = 83;
const IN_MINUTES: u8 = 84;
const WHERE_ARE_YOU: u8 = 85;

/// Antwort auf Notfallbausteine: Frage nach dem Ort → Text, Bedarf/Verletzung →
/// "verstanden, hilfe kommt, in 15 minuten", Antworten (ab 80) → nichts.
pub(crate) fn reply_phrases(ps: &[Phrase], lang: &str) -> Option<Content> {
    let has = |f: &dyn Fn(u8) -> bool| ps.iter().any(|p| f(p.code));
    if has(&|c| c == WHERE_ARE_YOU) {
        return Some(Content::Text(WHERE[lang_idx(lang)].into()));
    }
    if has(&|c| c < 80 && (c == HELP || c == INJURED || (20..60).contains(&c))) {
        return Some(Content::Status(vec![
            Phrase::new(UNDERSTOOD),
            Phrase::new(HELP_COMING),
            Phrase::with(IN_MINUTES, 15),
        ]));
    }
    if has(&|c| c < 80) {
        return Some(Content::Status(vec![Phrase::new(UNDERSTOOD)]));
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn where_in_all_languages() {
        for (q, l) in [
            ("wo bist du?", "de"),
            ("where are you?", "en"),
            ("¿dónde estás?", "es"),
            ("où es-tu ?", "fr"),
            ("onde você está?", "pt"),
            ("neredesin?", "tr"),
        ] {
            assert_eq!(reply_text("anna", 0, q, l), WHERE[lang_idx(l)], "{q}");
        }
        assert_ne!(reply_text("anna", 0, "word game", "en"), WHERE[1]);
    }

    #[test]
    fn phrases_get_phrases_back() {
        let need = reply_phrases(&[Phrase::with(2, 4), Phrase::new(20)], "de").unwrap();
        assert_eq!(
            need,
            Content::Status(vec![Phrase::new(82), Phrase::new(83), Phrase::with(84, 15)])
        );
        assert_eq!(
            reply_phrases(&[Phrase::new(1)], "de"),
            Some(Content::Status(vec![Phrase::new(82)]))
        );
        assert!(reply_phrases(&[Phrase::new(82)], "de").is_none(), "kein ping-pong");
        assert_eq!(
            reply_phrases(&[Phrase::new(85)], "pt"),
            Some(Content::Text(WHERE[4].into()))
        );
    }

    #[test]
    fn unknown_language_is_english() {
        assert_eq!(reply_text("cara", 0, "hi", "ar"), "arrived!");
        assert_eq!(reply_topic(Topic::Photo, "xx"), "nice photo!");
    }
}
