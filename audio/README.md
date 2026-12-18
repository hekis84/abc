# Ljudfiler

Spelet fungerar utan filer här: saknade röster ger en liten notis (eller albanskt text-till-tal
om telefonen har en albansk röst), och effektljud syntetiseras i kod.

Lägg in `.ogg` (rekommenderas), `.wav` eller `.mp3` med exakt dessa namn:

| Mapp | Filer |
|---|---|
| `audio/letters/` | `a.ogg` `b.ogg` `c.ogg` `c_cedilla.ogg` `d.ogg` `dh.ogg` `e.ogg` `e_umlaut.ogg` |
| `audio/words/` | `ari.ogg` `blete.ogg` `cjap.ogg` `celes.ogg` `det.ogg` `dhemb.ogg` `elefant.ogg` `embelsire.ogg` |
| `audio/sfx/` (valfritt) | `tap` `pop` `correct` `wrong` `star` `win` `whoosh` (+ .ogg/.wav/.mp3) – ersätter de syntetiska ljuden |

Röstfilernas sökvägar styrs av `data/alphabet_levels.json` (`audio_letter_path`, `audio_word_path`).
