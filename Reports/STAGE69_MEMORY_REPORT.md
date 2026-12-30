# NP1160 iOS – Stage 69 / build 71: pamięć syntezy audio

## Wynik testów (30.12.2026 01:37 CET)
- Wyłącznie izolowany port iOS. Wersja PC NP1160 i gałąź main bez zmian.
- Przed zmianami: build 70 przechodzi 19/19 przy limicie sterty GC 512 MiB. Przy 384 MiB zatrzymał się na 16. utworze (Gravity Ascent).
- Przyczynę potwierdzono tracebackiem, nie tylko statusami interfejsu. Długie, równocześnie żyjące tablice float/double i wynik FFT obciążały stertę.
- Gravity Ascent: blokowy, rzadki zapis double tylko wiolonczeli, bez zmiany kolejności dodawania; bezpośrednia konwersja do mono w tej samej kolejności zaokrągleń; konwersja smyczków kanałami. FFT overlap-add do istniejącego zapisu blokowego F32; opóźnienie i pogłos wiolonczeli spooling przed syntezą basu.
- Gravity Ascent II: transformacja stereo wejścia Hall dokładnie w momencie ładowania FFT zamiast drugiej pełnej tablicy; ponowne użycie istniejącego bufora echa dla wejścia pogłosu, z zachowaniem kolejności działań.
- Event Horizon: kolejno uwalniane stem perkusji, zakończenie życia dwóch dużych tablic części utworu za granicami funkcji noinline, istniejący zapis F32 dla miksu odniesienia duetu. Żadnej zmiany szybkości, barwy, długości, sample rate czy partytury. Brak plików muzycznych dodanych do IPA.

| Test zimny (pusta pamięć PCM) | Build 70 / 512 MiB | Build 71 / 448 MiB |
| --- | ---: | ---: |
| Pełna synteza i odsłuch | 19/19 | 19/19 |
| Kontrole | 77 | 77 |
| Szczyt sterty GC, B | 520580240 | 451848688 |
| Szczyt RSS procesu, B | 579383296 | 529833984 |
| Czas | 4:21.6096 | 4:18.0865 |
| Wykryte niedopełnienia | 0 | 0 |
| Największy refill | 14 ms | 11 ms |

Wszystkie 19 sum SHA-256 pełnych PCM identyczne bitowo, potwierdzono rzeczywiste odtwarzanie każdej próbki przez AudioWorker i niezerowe próbki. Szczyt sterty GC −13,20%, RSS −8,55%, w różnych limitach sterty; nie jest to pomiar iPhone'a. Przy sztucznym limicie 384 MiB 18/19 (w tym Gravity I/II i NIGHT TRACE) przechodzi, ale Event Horizon nadal OOM przy drugiej kontygualnej tablicy 64,7 MB mimo redukcji live heap przed łączeniem z 155,7 MB do 25,15 MB. Nie deklarujemy PASS przy 384 MiB.

Regresje natywne Linux: 391 kontroli dotykowego DEV, 75 przerywników, sześć tuneli, normalny zapis niezmieniony przez DEV. 24/24 misje zakończone z rzeczywistymi wejściami i istniejącymi DEV uprawnieniami, 3198 kontroli. Nie jest to zwycięstwo zwykłej kampanii ani test fizycznej karty Apple. Wcześniejszy Build68 simulator iPhone/iPad rzeczywiste menu/orbita/M1 PASS; testy aktualnego Build70 na obu symulatorach są osobnymi zadaniami CI.

## Reprodukcja
- Reports/Stage69AudioPatches/: trzy delty tekstowe od dokładnego Stage66, zweryfikowane SHA i roundtrip.
- Reports/Stage69BuildScript.py: oryginalny skrypt Stage68 z dodatkowymi weryfikowanymi poprawkami. W odtworzonym katalogu lab umieść Stage66AudioPatches jako stage66_patches i Stage69AudioPatches jako stage69_patches oraz oryginalne narzędzia z checkpointu Stage68. Źródła PC są tylko odczytywane, generowane źródła trafiają do lab/core_generated.
- AOT ARM64 i x86_64 Simulator: rzeczywiste archiwa z 138 eksportami. SHA archiwum device 2d6d0746e9a7f2c5cfc893a0c45f85bedca5cc00b2ff921d66c96951bc9f37bc, sim a800d529ff86ceffe83d8d4d2a768ff96bae99cd2f9ee7078dd9724902d06a4b.
- Delty Zstd od zweryfikowanej bazy Stage66 z pełnym roundtrip cmp: device 10311dbe391d01fdec8060c4962b5e45d501efda290ae2927c231f5eb7479058, sim 2e19ff07c783f3965e546a626f2feb2ca4ff017fb9ff155f1f3c2965c146d6ce.
