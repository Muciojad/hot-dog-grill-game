# ASSET_PROMPTS — prompty do generowania grafik AI

Źródło listy plików: `docs/assets.txt` · Docelowy katalog: `assets/images/` (PROJECT_SPEC §5) · Perspektywa: PROJECT_SPEC §2.1.

Prompty są po angielsku (generatory najlepiej je rozumieją) i niezależne od narzędzia (Midjourney / Flux / SDXL / DALL·E / Imagen). Dla Midjourney zamień negative prompt na `--no …`, a proporcje na `--ar`.

---

## 1. Style Bible (wklejaj na początek KAŻDEGO promptu)

```
STYLE: stylized vibrant 2D arcade casual cartoon game asset, clean bold shapes, smooth cel shading with soft gradients, subtle dark-brown outline (not black), slightly exaggerated proportions, crisp edges, high readability at small size.
CAMERA: strictly top-down, 90-degree orthographic overhead view, camera looking straight down, no perspective, no vanishing point, no tilt, no isometric angle, object lies flat.
LIGHTING: soft even light from directly above, gentle top highlight, minimal self-shading, NO cast shadow on the background, no drop shadow, no ambient occlusion on the ground.
OUTPUT: single isolated object, centered, fully visible, nothing cropped, no text, no letters, no logo, no watermark, no frame, no border, no UI.
```

### Paleta (HEX) — trzymaj się jej, wpisuj odpowiednie kolory do promptów
| Rola | HEX | Użycie |
| :-- | :-- | :-- |
| Węgiel głęboki | `#141011` | tło pod rusztem, szczeliny |
| Węgiel / popiół | `#2A2426`, `#4A4245` | bryłki węgielków, szary popiół |
| Żar przygaszony | `#7A2A14`, `#B8461E` | ledwo tlące się krawędzie |
| Żar / ogień | `#FF7A1A`, `#FFB347` | tylko akcenty (pełna poświata idzie z kodu) |
| Stal rusztu | `#33363B`, `#5B6068`, highlight `#9AA1AA` | pręty rusztu |
| Parówka surowa | `#F2B5A8`, cień `#D98E80` | `sausage_raw` |
| Parówka upieczona | `#C8742E`, `#E09A4A`, paski `#5A2E14` | `sausage_cooked` |
| Parówka spalona | `#2B1A12`, `#3E2418`, pęknięcia `#7A3A1C` | `sausage_burnt` |
| Bułka | skórka `#E0A45C`, `#F1C27D`, miąższ `#FFF1D6` | `hotdog_bun_open` |
| Kontur | `#3B2416` | wszystkie obiekty |

### Wspólny negative prompt
```
perspective, 3/4 view, isometric, side view, tilted camera, vanishing point, photorealistic, photo, 3D render, hyperrealistic texture, noise, grain, blurry, low resolution, jpeg artifacts, cast shadow, drop shadow, shadow on background, ground plane, table, plate, hands, people, text, letters, numbers, logo, watermark, signature, frame, border, vignette, multiple objects, duplicates, cropped, cut off, out of frame, gradient background, patterned background
```

---

## 2. Tło do wycięcia (wszystkie pliki poza `grill_bg_coals`)

- Generuj na **jednolitym, płaskim tle w kolorze nieobecnym w obiekcie** — dopisz do promptu: `on a flat solid uniform <KOLOR> background, no gradient, no texture`.
- **Margines ≥ 8%** z każdej strony: obiekt zajmuje max ~84% krótszego boku kadru (dopisz `with generous empty margin around the object`).
- Dobór koloru tła:

| Plik | Tło | Dlaczego |
| :-- | :-- | :-- |
| `grill_grate` | zielony chroma `#00FF00` | stal jest szara, brak zieleni |
| `sausage_*` | zielony chroma `#00FF00` | parówki są różowe/brązowe/czarne |
| `hotdog_bun_open` | niebieski chroma `#0047FF` | bułka jest ciepła; niebieski daje czystsze krawędzie miąższu niż zieleń |
| `flame_glow`, `smoke_puff` | **czarne** `#000000` | `flame_glow`: alfa z jasności; `smoke_puff`: wycięcie + desaturacja (patrz §5) |

- Jeśli generator nie trzyma jednolitego tła — wygeneruj i tak, a tło usuń narzędziem (rembg / Photoshop „Remove Background” / Photopea), potem popraw krawędzie.

---

## 3. Prompty per plik

Format każdego promptu: `[Style Bible] + [prompt pozytywny] + [tło]`, negative prompt ze §1.

### 3.1 `grill_bg_coals.png` — 1024×1024, BEZ przezroczystości
- **Kompozycja:** cały kadr wypełniony węgielkami, brak obiektu centralnego, równomierny rozkład (bez jasnej plamy w jednym miejscu — rozkład ciepła rysuje kod). Krawędzie najlepiej bezszwowe (tileable).
- **Prompt:**
```
top-down view of a bed of dim, mostly extinguished charcoal briquettes and lumps filling the entire frame edge to edge, dark charcoal #2A2426 and #4A4245 with grey ash dust, only faint dull ember glow #7A2A14 in a few cracks, evenly distributed with no bright hotspot and no central focus, low overall brightness, seamless tileable texture, flat lighting from above
```
- **Uwaga:** tło ma być **ciemne i przygaszone** — świecenie stref i Flare-Upy dokłada w runtime `flame_glow` (BlendMode.plus). Za jasne tło zje kontrast poświaty.
- Tu **nie** stosujemy tła do wycięcia ani marginesu; „object centered” ze Style Bible zastąp `full-frame texture`.

### 3.2 `grill_grate.png` — 1024×1024, transparent
- **Kompozycja:** prostokątny ruszt wypełniający ~84% kadru, **pręty poziome** (równoległe do osi X, po której turla się pionowa parówka), 9–12 prętów, równe odstępy; szczeliny między prętami będą przezroczyste (widać przez nie węgielki).
- **Prompt:**
```
top-down view of a rectangular cast-iron barbecue grill grate, straight parallel horizontal metal bars evenly spaced, dark steel #33363B and #5B6068 with soft top highlight #9AA1AA, slightly worn with subtle soot, thick sturdy rounded frame around the edge, the gaps between the bars are fully empty, on a flat solid uniform pure green #00FF00 background visible through the gaps, with generous empty margin around the grate
```
- **Uwaga:** po wycięciu sprawdź, czy zielone tło zostało usunięte także **w szczelinach** między prętami (nie tylko na zewnątrz).

### 3.3 `sausage_cooked.png` — 256×512, transparent — **GENERUJ JAKO PIERWSZY**
- **Kompozycja:** pojedyncza parówka **pionowo**, idealnie wyprostowana, zaokrąglone końce, oś pionowa w centrum kadru, ~84% wysokości i ~45–55% szerokości kadru. Generuj w proporcji 1:2 (np. 768×1536), potem skaluj.
- **Prompt:**
```
top-down view of a single perfectly straight hot dog sausage lying vertically, rounded ends, smooth plump shape, juicy golden-brown grilled skin #C8742E and #E09A4A, glossy top highlight, evenly spaced dark grill marks #5A2E14 running horizontally across its width, symmetrical, on a flat solid uniform pure green #00FF00 background, with generous empty margin around the sausage
```

### 3.4 `sausage_raw.png` — 256×512 — img2img z `sausage_cooked` (patrz §4)
```
top-down view of a single perfectly straight raw hot dog sausage lying vertically, same exact shape and size as the reference, smooth pale pink uncooked skin #F2B5A8 with soft shading #D98E80, slightly matte with a light moist sheen, no grill marks, no browning, on a flat solid uniform pure green #00FF00 background
```

### 3.5 `sausage_burnt.png` — 256×512 — img2img z `sausage_cooked` (patrz §4)
```
top-down view of a single perfectly straight burnt hot dog sausage lying vertically, same exact shape and size as the reference, charred blackened skin #2B1A12 and #3E2418, cracked split skin with dry reddish-brown cracks #7A3A1C, small ash flecks, no flames, no smoke, on a flat solid uniform pure green #00FF00 background
```

### 3.6 `hotdog_bun_open.png` — 512×512, transparent
- **Kompozycja:** otwarta bułka do hot-doga widziana z góry, **szczelina pionowa** (zgodna z pionową parówką, która w nią wlatuje), **pusta** w środku; ~84% wysokości kadru, wycentrowana.
- **Prompt:**
```
top-down view of an empty open hot dog bun split lengthwise, oriented vertically, two soft fluffy halves opened apart showing the pale soft crumb #FFF1D6 inside, golden-baked crust #E0A45C and #F1C27D, empty vertical slot in the middle ready for a sausage, no sausage, no sauce, no toppings, on a flat solid uniform pure blue #0047FF background, with generous empty margin around the bun
```

### 3.7 `flame_glow.png` — 256×256, transparent, **biała / skala szarości**
- **Kompozycja:** miękka radialna poświata, najjaśniejsza w centrum, zanikająca do zera **przed** krawędzią kadru (brak twardej krawędzi i brak ucięcia).
- **Prompt:**
```
soft radial glow of fire light, pure white bright center smoothly fading to complete black, slightly irregular organic flame-like edge with gentle wisps, monochrome white and grey only, no color, no hard edge, fully faded out well before the image border, centered, on a pure black #000000 background
```
- **Uwaga:** kolor (pomarańcz telegrafu, żółć Flare-Upa) nadaje kod — asset musi być **bezbarwny**. Alternatywa bez AI: gradient radialny w Photopea/GIMP + lekki szum „Turbulent displace” — często lepszy i w pełni kontrolowany.

### 3.8 `smoke_puff.png` — 128×128, transparent, **biała**
- **Kompozycja:** pojedyncza puszysta chmurka (3–5 zaokrąglonych kłębów), cartoonowa, wycentrowana, ~80% kadru.
- **Prompt:**
```
single cartoon puff of smoke made of 3 to 5 round fluffy lobes, pure white with soft light-grey shading for volume, stylized cel-shaded, soft edges, monochrome white and grey only, no color, centered, on a pure black #000000 background, with generous empty margin around the puff
```
- **Uwaga:** tint w kodzie (biała para / złoty błysk / czarny dym) — asset musi być biały; czarny dym powstaje przez tint, nie przez osobny plik.
- **Wyjątek postprocessingu:** `smoke_puff` **nie** dostaje alfy z jasności — RGB = skala szarości (zachowuje cieniowanie kłębów), alfa = maska z wycięcia; tint przez `BlendMode.modulate` (mnożenie).

---

## 4. Procedura identycznej sylwetki — 3 stany parówki

Cross-fade opacity `sausage_raw` ↔ `sausage_cooked` ↔ `sausage_burnt` wymaga **pikselowo tej samej sylwetki**, inaczej przy przejściu widać „podwójny kontur”.

1. Wygeneruj `sausage_cooked` (§3.3), wybierz najlepszy wariant: prosta, symetryczna, wycentrowana.
2. Wytnij tło, przytnij do 256×512 (§5) → to jest **master**.
3. `sausage_raw` i `sausage_burnt` rób **z tego samego obrazu** (img2img / inpaint), nie od zera:
   - **Inpaint (zalecane):** maska = wnętrze sylwetki mastera (alfa zmniejszona o 2–3 px), tło nieruszane; denoise ~0.55–0.7 (raw), ~0.6–0.75 (burnt).
   - **img2img (gdy brak inpaintu):** denoise ~0.35–0.5; wyższy zmienia kształt. Opcjonalnie ControlNet (canny / lineart) z mastera dla pewności konturu.
   - Midjourney: użyj mastera jako image prompt + `--iw 2` oraz Vary (Region) na obszarze parówki.
4. **Ujednolicenie alfy (obowiązkowe):** po wycięciu skopiuj kanał alfa mastera do `sausage_raw` i `sausage_burnt` (Photopea: zaznacz alfę mastera → maska warstwy na pozostałych). Gwarantuje identyczną sylwetkę nawet przy drobnych odchyłkach generatora.
5. Kontrola: nałóż trzy warstwy, przełączaj widoczność — kontur nie może „skakać”.

---

## 5. Checklist postprocessingu (dla każdego pliku)

- [ ] **Usunięcie tła:** chroma key (zielony/niebieski) lub rembg; brak obwódki w kolorze tła (defringe / „Decontaminate colors”, ew. erozja 1 px).
- [ ] **`flame_glow` / `spark_sheet` / `burst_star`:** konwersja do skali szarości → alfa = jasność (luminance to alpha), RGB = biały `#FFFFFF`. `flame_glow` może zostać na czarnym tle (BlendMode.plus ignoruje czerń), ale wersja z alfą jest bezpieczniejsza. `smoke_puff`: tylko desaturacja RGB, alfa z wycięcia (patrz §3.8).
- [ ] **Przycięcie / skalowanie do docelowego rozmiaru** (tabela niżej) — skaluj z wyższej rozdzielczości w dół (Lanczos/bicubic), nigdy w górę.
- [ ] **Margines ≥ 8%** zachowany po przycięciu (poza `grill_bg_coals`).
- [ ] **Pivot w centrum:** środek masy obiektu = środek kadru (wyrównaj Align Center H+V przed eksportem); parówki — oś pionowa dokładnie w `x = 128`.
- [ ] **Brak cienia rzucanego** i półprzezroczystych „brudów” na alfie poza obiektem.
- [ ] **Eksport:** PNG-32 (RGBA), sRGB; `grill_bg_coals` PNG-24 bez alfy.
- [ ] **Kompresja:** `oxipng -o 4` lub TinyPNG (bezstratnie / lekko stratnie dla bg).
- [ ] **Nazwa pliku** dokładnie jak w tabeli; zapis do `assets/images/`.
- [ ] **Test w kontekście:** podgląd złożenia `grill_bg_coals` + `grill_grate` + parówka + `flame_glow` w kolorze pomarańczowym — czytelność parówki na ruszcie.

| Plik | Rozmiar | Alfa | Tło generacji |
| :-- | :-- | :-- | :-- |
| `grill_bg_coals.png` | 1024×1024 | nie | — (pełny kadr) |
| `grill_grate.png` | 1024×1024 | tak | `#00FF00` |
| `sausage_raw.png` | 256×512 | tak | `#00FF00` (alfa z mastera) |
| `sausage_cooked.png` | 256×512 | tak | `#00FF00` (master) |
| `sausage_burnt.png` | 256×512 | tak | `#00FF00` (alfa z mastera) |
| `hotdog_bun_open.png` | 512×512 | tak | `#0047FF` |
| `flame_glow.png` | 256×256 | tak (z jasności) | `#000000` |
| `smoke_puff.png` | 128×128 | tak (z wycięcia, RGB szary) | `#000000` |
| `spark_sheet.png` | 384×64 (6 × 64×64) | tak (z jasności) | `#000000` |
| `burst_star.png` | 128×128 | tak (z jasności) | `#000000` |

---

## 6. Efekty: iskry (sprite sheet) i rozbłysk

Oba assety są **białe / monochromatyczne** (kolor nadaje tint w kodzie) i przechodzą ten sam postprocessing co `flame_glow` (alfa = jasność, RGB = biały).

### 6.1 `spark_sheet.png` — 384×64, transparent, **6 klatek 64×64 w jednym rzędzie**
- **Użycie:** iskry przy Flare-Upie (§2.2 „płomień + iskry”). Pojedyncza iskra jest animowanym spritem (`SpriteAnimation` z `SpriteAnimationData.sequenced(amount: 6, textureSize: 64×64)`), a wiele iskier emituje `ParticleSystemComponent`. `stepTime` i liczba iskier trafiają do `GameConfig` (sekcja `juice`), nie do kodu.
- **Cykl animacji (lewa → prawa):** 1 mały jasny punkt → 2 rozbłysk z krótkim „ogonem” → 3 najdłuższa smuga (maks. jasność) → 4 smuga się skraca i ciemnieje → 5 mały gasnący punkt → 6 ledwo widoczny pył (prawie czarny).
- **Prompt (generuj cały pasek naraz, proporcja 6:1 lub 3:1 przy 2 rzędach):**
```
sprite sheet of a single tiny fire spark animation, exactly 6 frames in one horizontal row, each frame in its own equal square cell, evenly spaced, spark centered in every cell, frames progress left to right: small bright dot, flaring spark with a short tail, longest bright streak, shrinking dimmer streak, small fading dot, almost invisible ember dust, pure white hot core with soft grey glow, monochrome white and grey only, no color, same orientation in every frame (streak pointing up), on a pure black #000000 background, no grid lines, no numbers
```
- **Procedura klatek (AI rzadko trzyma równą siatkę):**
  1. Wygeneruj pasek; jeśli generator daje 3–5 dobrych klatek zamiast 6, wygeneruj ponownie albo dorób brakujące w edytorze (skalowanie/rozmycie sąsiedniej klatki) — **liczba klatek musi zostać 6**, bo tak opisuje ją `assets.txt`. (Zmiana liczby = aktualizacja `assets.txt`.)
  2. Wytnij każdą klatkę osobno, przeskaluj do 64×64 z **marginesem ≥ 8%**, wycentruj (pivot = gorący rdzeń iskry w środku komórki).
  3. Ujednolić skalę: najjaśniejsza klatka (3) wyznacza maksymalny rozmiar — żadna klatka nie może dotykać krawędzi komórki.
  4. Złóż pasek 384×64 (komórki stykają się, bez odstępów i linii siatki): Photopea → nowy dokument 384×64, klatki w `x = 0, 64, 128, …`.
  5. Kontrola: podgląd animacji (np. Photopea „Animation” albo ezgif.com przy ~60 ms/klatkę) — brak „skakania” pozycji między klatkami.
- **Alternatywa bez AI:** jedna smuga + 6 klatek wygenerowanych transformacją (skala długości 0.3→1.0→0.2, jasność 100%→10%) — w pełni spójne, często lepsze od AI.

### 6.2 `burst_star.png` — 128×128, transparent, pojedynczy sprite
- **Użycie:** rozbłysk przy udanym `Push` do bułki w złotym oknie. Animacja w kodzie (skala 0→1.2→1, obrót, fade-out, tint złoty), parametry w `GameConfig.juice` — dlatego wystarczy jedna klatka.
- **Prompt:**
```
cartoon starburst sparkle, one bold 4-pointed star with 4 smaller thin rays between the points, symmetrical, crisp clean shape, pure white center with soft light-grey shading toward the tips and a faint soft glow halo, monochrome white and grey only, no color, centered, on a pure black #000000 background, with generous empty margin around the star
```
- **Uwaga:** symetria i środek gwiazdki dokładnie w `(64, 64)` — przy obrocie w kodzie przesunięty środek daje „chybotanie”.
