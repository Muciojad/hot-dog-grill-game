# Firmware M5Stack Atom Matrix — „Triki-mimic”

Atom Matrix przedstawia się po BLE jak kontroler Żabka Triki i nadaje tym samym protokołem. Gra traktuje go jak oryginał (D-039). Protokół pochodzi z analizy [zabka-triki-hardware](https://github.com/Piwencjusz/zabka-triki-hardware) i nie był weryfikowany na prawdziwym Triki.

## Build i wgrywanie
Wymagane PlatformIO (CLI albo rozszerzenie VS Code). Platforma `espressif32@6.7.0`, biblioteki `NimBLE-Arduino@1.4.2`, `FastLED@3.6.0`, `M5Unified@0.2.29` i `M5GFX@0.2.36`.

Matrycą LED steruje FastLED (`WS2812`, `GRB`, GPIO27). M5Unified rozpoznaje Atom Matrix v1.1 jako inną płytkę (id 130), bo odróżnia modele heurystyką pojemności pinu G27, a jego sterownik LED się wtedy nie inicjalizuje. Dlatego `M5.Led` nie jest używane.

IMU i przycisk obsługuje M5Unified. Biblioteka sama wykrywa chip: Atom Matrix v1.1 ma **BMI270**, starsze egzemplarze MPU6886. M5Unified oddaje wartości w °/s i g, a firmware przelicza je na skalę Triki z nasyceniem na zakresie `int16`. Żyroskop obcina się przy ±250 °/s, czyli na granicy zakresu Triki.

```sh
cd firmware
pio run                     # build
pio run -t upload           # wgranie przez USB-C
pio device monitor          # log Serial, 115200
```

## Protokół BLE
| Element | Wartość |
| :-- | :-- |
| Nazwa | `Triki-M5`. W pakiecie advertisingu razem z flagami i UUID usługi (dokładnie 31 B), dodatkowo w scan response |
| Usługa (NUS) | `6e400001-b5a3-f393-e0a9-e50e24dcca9e` |
| RX (Write / Write Without Response) | `6e400002-b5a3-f393-e0a9-e50e24dcca9e` |
| TX (Notify) | `6e400003-b5a3-f393-e0a9-e50e24dcca9e` |
| Start streamingu | zapis na RX dokładnie `20 10 00 D0 07 68 00 03`. Wcześniej urządzenie nic nie wysyła. Ponowny start niczego nie zmienia |
| Ramka TX (14 B) | `22 00` + `int16` LE: gyroX, gyroY, gyroZ, accelX, accelY, accelZ |
| Skala | 131 LSB/(°/s), czyli nasycenie przy ±250 °/s, oraz 2048 LSB/g (±16 g). Przeliczane z wartości fizycznych z M5Unified |
| Częstotliwość | 100 Hz, jedna ramka na notyfikację. Przy interwale połączenia 7.5–15 ms w jednym oknie mogą przyjść 1–2 ramki. Gdy stos BLE jest zapchany, ramka przepada |
| Rozłączenie | streaming staje, urządzenie wraca do advertisingu. Po ponownym połączeniu trzeba znów wysłać komendę startową |

### Rozszerzenie LED (spoza protokołu Triki)
Zapis na RX `F0 <stan>`, gdzie stan to `00` niebieski (idle), `01` pomarańczowy (cooking), `02` zielony (sweet spot) albo `03` czerwony (danger). Inne zapisy, w tym stan > 3 i złą długość, firmware ignoruje. Bez połączenia matryca oddycha przygaszonym niebieskim. Połączenie ustawia stan `00`.

### Komendy tekstowe (debug)
Część narzędzi BLE wysyła wpisany tekst jako ASCII. Dlatego RX przyjmuje też komendę zapisaną jako tekst hex, np. `201000D007680003`, `20 10 00 D0 07 68 00 03` albo `F002` (separatory: spacja, `:`, `-`). Komendy binarne zawierają bajty spoza ASCII, więc obu formatów nie da się pomylić. Gra wysyła wyłącznie bajty.

## Mapowanie osi
Na razie **tożsamościowe**: osie z M5Unified idą do ramki bez zmian. Orientacja osi oryginalnego Triki jest nieznana. Tabele `kGyroAxisMap` i `kAccelAxisMap` w `include/triki_protocol.h` mają dla każdej osi wyjściowej indeks osi czujnika i znak. Po kalibracji (R-034) zmienia się je tylko tam.

Pomiary z 2026-12-02 (Atom Matrix v1.1, BMI270, średnia z 20 próbek):

| Pozycja | accel X / Y / Z [g] |
| :-- | :-- |
| Na stole, LED do góry | 0.00 / −0.02 / −1.01 |
| Pionowo, kabel USB w dół, LED w stronę użytkownika | −0.02 / +0.98 / −0.07 |
| Na lewym boku (LED w lewo, kabel w stronę użytkownika) | −1.00 / −0.04 / −0.01 |

Wnioski: **+Z** wychodzi z tyłu płytki (przeciwnie do LED), **+Y** wskazuje koniec przeciwny do gniazda USB, a oś **X** leży w poprzek płytki. Mapowanie na osie Triki zostanie dobrane w R-034.

## Przycisk (lokalny test)
Wciśnięcie matrycy (GPIO39) wypisuje na Serial nazwę chipu IMU i próbkę w °/s i g. Bez połączenia dodatkowo przełącza kolory LED 0→1→2→3. Ramki BLE się nie zmieniają.

## Test ręczny
1. nRF Connect (Android) albo Chrome `about:bluetooth-internals`: skan powinien pokazać `Triki-M5` z usługą `6e400001-…`.
2. Połącz się, włącz notyfikacje na TX `6e400003-…`. Dopóki nie wyślesz komendy startowej, nic nie przychodzi.
3. Zapisz na RX `2010 00D0 0768 0003`. Powinny zacząć przychodzić ramki `22 00 …` z częstotliwością ok. 100 Hz. Dla leżącego Atoma accelZ ≈ `00 08` (2048).
4. Zapisz na RX `F002`. Matryca powinna zrobić się zielona.
5. Rozłącz się. Urządzenie powinno wrócić do oddychania na niebiesko i znów być widoczne w skanie.
