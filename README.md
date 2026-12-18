# ABC Shqip – Udhëtimi i Shkronjave 🇦🇱

Ett lekfullt 2D-spel (all text i spelet är på albanska) i Godot 4 (GDScript) för Android i stående läge (1080×1920) där man reser genom
det albanska alfabetets 36 bokstäver. Alla 9 stationer är spelbara och täcker hela alfabetet: 36 bokstäver, 36 ord och 18 byggord.

Spelet startar med en start- och laddskärm (illustration med "ABC SHQIP", en riktig laddningsbar med tåg och knappen **LUAJ**). Därefter visas reskartan.

Varje station har tre moment:

1. **Upptäck & Lyssna**: jättestor bokstav (studsar när man trycker), ord med markerad startbokstav, översättning, uttalstips och knappen Lyssna.
2. **Hitta rätt ord**: "Vilket ord börjar på bokstaven Dh?" med fyra stora bild/emoji-knappar. Rätt svar blir grönt och ger en flygande stjärna, fel svar blir rött och skakar.
3. **Bygg ordet**: tryck på utblandade bokstavsbrickor i rätt ordning (t.ex. `DH-Ë-M-B`). Digrafer som DH är egna brickor, precis som i alfabetet.

4. **Lojë (minispel)** – ett av tre bonusspel, olika per station:
   - **Kap shkronjat** – dra korgen med björnen Arusha i sidled och fånga rätt bokstäver.
   - **Prit shkronjat** – svep (Fruit Ninja-stil) över rätt bokstäver och frukter som kastas upp.
   - **Kërcimi i Arushës** – Arusha hoppar automatiskt mellan plattformar; håll vänster/höger halva av skärmen för att styra. Faller hon studsar hon upp från säkerhetsmattan.

   Inget game over: man spelar tills målet är nått.

Därefter visas resultatet med 1–3 stjärnor (0–1 fel = 3, 2–4 fel = 2, fler = 1) och nästa station låses upp.

## Mappstruktur

```
res://
├── project.godot              # portrait 1080×1920, autoloads, GL Compatibility
├── icon.svg
├── data/
│   └── alphabet_levels.json   # all speldata: stationer, bokstäver, ord, byggord
├── scenes/
│   └── Main.tscn              # hela spelet: HUD, 3 moment, karta, resultat
├── scripts/
│   ├── audio_manager.gd       # Autoload "AudioManager"
│   ├── level_manager.gd       # Autoload "LevelManager" (data + sparning)
│   └── main.gd                # spellogik och UI
├── export_presets.cfg         # Android-preset (com.rugovani.abc, arm64 + armv7)
├── fonts/
│   ├── NotoColorEmoji.ttf     # emoji-ikoner som fungerar på alla telefoner (OFL)
│   └── Fredoka-Bold.ttf       # rubriktypsnitt på startskärmen (OFL)
├── audio/
│   ├── letters/  words/  sfx/ # lägg röstinspelningar här (se audio/README.md)
└── images/
    ├── letters/               # ordbilderna (512×512 PNG) – byt gärna mot egna
    ├── icon/                  # launcher-ikon 192 px + adaptiva lager 432 px
    └── start_bg.png           # startskärm / boot splash (1080×1920)
```

## Nod-träd för `Main.tscn`

Noder med `%` har *Access as Unique Name* på (används som `%Namn` i koden).
"Full rect" = `layout_mode = 1`, `anchors_preset = 15` (anchor 0,0 → 1,1). Barn i containrar har `layout_mode = 2`.
`size_flags` 3 = Fill + Expand, 4 = Shrink Center.

```
Main (Control, full rect, script main.gd)
├── Background (ColorRect, full rect, mouse_filter Ignore, #FFF4E0)
├── SafeMargin (MarginContainer, full rect, marginaler 32/56/32/40)
│   └── Layout (VBoxContainer, separation 20)
│       ├── %HUD (PanelContainer)
│       │   └── HUDMargin (MarginContainer)
│       │       └── HUDBox (VBoxContainer)
│       │           ├── HUDTopRow (HBoxContainer)
│       │           │   ├── %MapButton (Button 120×120, "🗺")
│       │           │   ├── %StationLabel (Label, size_flags_h 3, ellips)
│       │           │   ├── %StarsLabel (Label, min 170 bred)
│       │           │   └── %MuteButton (Button 120×120, "🔊")
│       │           └── ProgressRow (HBoxContainer)
│       │               ├── %JourneyProgress (ProgressBar, h 44, size_flags_h 3, max 36)
│       │               └── %ProgressLabel (Label "0 / 36")
│       ├── %StepLabel (RichTextLabel, bbcode, fit_content) – "1. Upptäck › 2. Hitta ordet › 3. Bygg ordet"
│       └── %Content (Control, size_flags_v 3)
│           ├── %DiscoverPanel (VBoxContainer, full rect)
│           │   ├── %DiscoverCounter (Label)
│           │   ├── %LetterButton (Button 720×380, size_flags_h 4)
│           │   ├── %ImageHolder (PanelContainer 560×320, size_flags_h 4)
│           │   │   ├── %ImageRect (TextureRect, Keep Aspect Centered, dold tills bild finns)
│           │   │   └── %ImageFallback (Label, emoji)
│           │   ├── %WordLabel (RichTextLabel, bbcode – startbokstaven röd)
│           │   ├── %TranslationLabel (Label)
│           │   ├── %HintLabel (Label, autowrap)
│           │   ├── DiscoverSpacer (Control, size_flags_v 3)
│           │   └── DiscoverButtons (HBoxContainer)
│           │       ├── %ListenButton (Button h 150, size_flags_h 3)
│           │       └── %NextButton (Button h 150, size_flags_h 3)
│           ├── %QuizPanel (VBoxContainer, full rect, dold)
│           │   ├── %QuizCounter (Label)
│           │   ├── QuestionRow (HBoxContainer)
│           │   │   ├── %QuestionLabel (Label, size_flags_h 3, autowrap)
│           │   │   └── %QuizListenButton (Button 140×140)
│           │   ├── %OptionsGrid (GridContainer, columns 2, size_flags_v 3) – 4 knappar skapas i kod (min h 360)
│           │   └── %QuizFeedback (Label)
│           └── %BuildPanel (VBoxContainer, full rect, dold)
│               ├── %BuildCounter (Label)
│               ├── %BuildPrompt (Label)
│               ├── %BuildImageHolder (PanelContainer 420×300)
│               │   ├── %BuildImageRect (TextureRect)
│               │   └── %BuildImageFallback (Label)
│               ├── %SlotsRow (HBoxContainer, centrerad) – tomma rutor skapas i kod
│               ├── TilesLabel (Label)
│               ├── %TilesRow (HBoxContainer, centrerad) – brickor 140×160 skapas i kod
│               ├── %BuildFeedback (Label)
│               ├── BuildSpacer (Control, size_flags_v 3)
│               └── %BuildListenButton (Button 640×150)
├── %MapPanel (Control, full rect – ligger över spelet)
│   ├── MapBackground (ColorRect, full rect, ljusblå)
│   └── MapMargin (MarginContainer, full rect)
│       └── MapBox (VBoxContainer)
│           ├── MapHeaderRow (HBoxContainer): MapHeaderSpacer · %MapTitle · %MapMuteButton
│           ├── %MapSubtitle (Label)
│           ├── %MapProgressLabel (Label)
│           └── MapScroll (ScrollContainer, size_flags_v 3, horisontell scroll av)
│               └── %StationList (VBoxContainer) – reskartan: MapPath (scripts/map_path.gd ritar stigen) med runda stationsstopp, Arusha och LUAJ!-bubbla, skapas i kod
├── %StartPanel (Control, full rect – ligger överst vid start)
│   ├── StartBg (TextureRect, start_bg.png, Keep Aspect Covered) – rubrik, banner och tips är inritade i bilden
│   ├── %LoadingBar (ProgressBar, placeras i kod över bildens spår, START_TRACK_RECT) + 🚂-markör
│   └── %PlayButton "LUAJ ▶" (placeras i kod, START_BUTTON_RECT; visas när laddningen är klar)
├── %ResultOverlay (Control, full rect, dold)
│   ├── Dim (ColorRect, full rect, svart 72 %, fångar klick)
│   └── ResultCenter (CenterContainer, full rect)
│       └── %ResultCard (PanelContainer, min bredd 900)
│           └── ResultMargin → ResultBox (VBoxContainer)
│               ├── %ResultTitle
│               ├── StarsRow (HBoxContainer): %Star1 %Star2 %Star3 (Label 190×190)
│               ├── %ScoreLabel
│               ├── %ResultMessage
│               ├── %NextStationButton (Button h 150)
│               └── %ToMapButton (Button h 150)
└── %Toast (Label, bottom wide, dold) – t.ex. "Inspelning saknas ännu"
```

All styling (färger, rundade knappar med "3D-kant", typsnittsstorlekar) sätts i `main.gd` (`_apply_theme`
och `_style_static_ui`), så scenen har inga extra resursfiler.

## Project Settings (redan satta i `project.godot`)

| Inställning | Värde |
|---|---|
| `display/window/size/viewport_width` / `viewport_height` | `1080` / `1920` |
| `display/window/size/window_width_override` / `window_height_override` | `540` / `960` (bara för att testa på datorn) |
| `display/window/stretch/mode` | `canvas_items` |
| `display/window/stretch/aspect` | `expand` (fyller ut på långa telefoner) |
| `display/window/handheld/orientation` | `1` = Portrait |
| `application/config/quit_on_go_back` | `false` (Android-bakåt går till kartan i stället) |
| `input_devices/pointing/emulate_touch_from_mouse` | `true` |
| `audio/general/text_to_speech` | `true` (TTS som reserv om albansk röst finns) |
| `rendering/renderer/rendering_method(.mobile)` | `gl_compatibility` |
| `rendering/textures/vram_compression/import_etc2_astc` | `true` (krävs för Android-export) |
| Autoload | `AudioManager` → `res://scripts/audio_manager.gd`, `LevelManager` → `res://scripts/level_manager.gd` |

**Android-export:** `export_presets.cfg` finns redan i repot (paket `com.rugovani.abc`, `*.json` med i
exporten). I Godot: Project → Export → Android → ange din keystore under *Keystore → Release* och slå på
`package/signed`, eller exportera osignerat och signera själv.

## Lägga till fler stationer

Ta bort `"coming_soon": true` på en station i `data/alphabet_levels.json` och fyll i `letters` och
`build_words` på samma sätt som station 1 och 2. Ingen kod behöver ändras.

`build_words` refererar till en bokstav med `letter_ref` och anger brickorna:
`{ "letter_ref": "Dh", "tiles": ["DH", "Ë", "M", "B"] }`.

## Checklista – testa direkt

1. Öppna mappen i Godot 4.3 eller senare (Import → välj `project.godot`).
2. Kontrollera att **Project Settings → Globals → Autoload** visar `AudioManager` och `LevelManager`.
3. Tryck **F5**. Kartan ska visas med Station 1 upplåst och Station 2 låst 🔒.
4. Station 1: tryck på den stora bokstaven (studs + vickning) och på **Lyssna**. Utan ljudfiler ska en notis "Inspelning saknas ännu" visas, utan krasch.
5. Bläddra igenom A, B, C, Ç. Progress-baren i toppen ska öka (1/36 → 4/36).
6. Frågorna: svara fel en gång (röd + skakning) och rätt en gång (grön + stjärna som flyger till ⭐-räknaren).
7. Bygg ordet: tryck på en fel bricka (skakar), sedan rätt ordning `A-R-I` och `C-J-A-P`.
8. Resultatet ska visa 1–3 stjärnor med animation. **Nästa station** öppnar Station 2. Testa `DH-Ë-M-B`.
9. Gå tillbaka till kartan: stjärnbetyget syns på stationskorten. Starta om spelet – framstegen finns kvar (`user://progress.json`).
10. Testa 🔇: allt ljud tystnar och inställningen sparas.
11. Lägg en valfri `.ogg` som `audio/letters/a.ogg` och kontrollera att den spelas på bokstaven A.
12. Exportera till Android (se ovan) och testa på telefon: stående läge, stora touchytor, bakåtknappen tar dig till kartan.

Nollställa framsteg under test: radera `user://progress.json` (Project → Open User Data Folder) eller anropa
`LevelManager.reset_progress()`.

## Minispel – regler i JSON (`mini_game` per station)

```json
"mini_game": { "type": "catch", "mode": "letter", "target": "A", "goal": 5, "speed": 0.8, "fruits": ["🍎", "🍓"] }
"mini_game": { "type": "jump",  "mode": "word",   "word": ["DH", "Ë", "M", "B"], "speed": 1.0, "fruits": ["🍓"] }
"mini_game": { "type": "slice", "mode": "fruit",  "target": "X", "goal": 6, "bonus_fruit": "🍉", "speed": 1.1 }
```

| Fält | Värden |
|---|---|
| `type` | `catch` (Kap shkronjat), `slice` (Prit shkronjat), `jump` (Kërcimi i Arushës) |
| `mode` | `letter` = fånga målbokstaven · `fruit` = målbokstav + `bonus_fruit` inom 3 s ger kombo x2, löv 🍂 ska undvikas · `word` = brickorna i `word` i rätt ordning |
| `target` / `goal` | målbokstav och antal (lägena `letter`/`fruit`) |
| `word` | brickor i ordning, digrafer som en bricka (`"DH"`, `"LL"`) |
| `speed` | tempo 0.5–1.6 (1.0 = normalt) |
| `fruits` | bonusfrukter som dyker upp |

Scenerna är `scenes/CatchGame.tscn`, `SliceGame.tscn` och `ArushaGame.tscn`. Skripten ärver `scripts/minigame_base.gd`
(`MiniGameBase`), som sköter regler, rubrik, framsteg och slutskärm och skickar `game_finished(stars, score)`.
Main startar spelet i `%GameLayer` efter Bygg ordet (`_start_mini_game()` i `main.gd`).

## Fler funktioner (0.11)

- **Shkruaj** – efter Upptäck spårar barnet två av stationens bokstäver med fingret (mallar och kontrollpunkter i `images/trace/` och `data/trace_points.json`). Klart vid ~80 % täckning.
- **Çifto** – para ihop stor och liten bokstav (A – a, Dh – dh).
- **Përsërit** – fel registreras per bokstav; knappen på kartan startar en repetitionsrunda med de svåraste (max 6).
- **📒 Albumi** – klistermärken: varje klarad station ger sina fyra ord.
- **🐻 Garderoba e Arushës** – köp hattar, glasögon, halsduk m.m. för stjärnor; Arusha bär dem på kartan och i minispelen (`scripts/arusha_avatar.gd`).
- **🎨 Libri i ngjyrave** – ritbok med 36 sidor (bokstav + bild + ord). Tryck på en yta för att fylla den; en sida som är minst 80 % färglagd ger +2 ⭐. Sidorna genereras med `tools/make_coloring_pages.py` (linjer + etikettkarta i `images/coloring/`, `data/coloring_pages.json`); fyllningen sker i `shaders/coloring.gdshader`.
- **🎓 Diplomë** – när alla 36 bokstäver är klara: diplom med barnets namn som kan sparas som bild.

Stationsflöde: Zbulo › Shkruaj › Gjej › Çifto › Ndërto › Lojë.
