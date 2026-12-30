# NEBULANCE PRIME NP1160 — port iOS (osobna gałąź testowa)

**Stan 30.12.2026 00:20 CET.** Referencja PC NP1160 Windows/SteamOS pozostaje nietknięta; nie jest to promocja main. Port bazuje na istniejącym Swift/Metal i oryginalnym natywnym rdzeniu C#. Build 67 z poprawkami HUD, dotyku, nawigacji, dźwięków i NIGHT TRACE skompilowano w Xcode i zweryfikowano IPA dla ARM64 i rodzin 1/2. Plik został wydany do testów użytkownika. Nie potwierdzono jeszcze fizycznego iPhone/iPad po tej zmianie.

## Build 68: kontrola pamięci audio
- Wykryto OOM tykający Gravity Ascent I/II po kolejnych odsłuchach na ograniczonej stercie. Zachowano oryginalne miksy, kolejność obliczeń i precyzję PCM. Oddzielono etapy syntezy, użyto współdzielonego blokowego pliku tymczasowego z dokładnymi float i kompaktowania LOH między syntezami. Brak nowych plików muzycznych w IPA. Pliki robocze samoczynnie zamykane/usuwane. Night Trace naprawiono w build 67.
- Dwa niezależne pełne testy oryginalnej biblioteki muzycznej w natywnym C# Linux: 19/19 podglądów, wszystkie 19 sum PCM SHA-256 zgodne z build 67. Zimny test (pusta pamięć podręczna): 4:52, 77 kontroli, limit sterty 512 MiB, szczyt GC 520 968 184 B, RSS 579 780 608 B; zero wykrytych niedopełnień audio, największe uzupełnienie 6 ms. Odsłuch każdego utworu potwierdzono faktycznym postępem odtwarzania i niezerowymi próbkami; pełną długość PCM wygenerowano i zahashowano. Nie deklaruję przesłuchania każdego utworu od początku do końca na fizycznym iPhonie.
- Normalna kampania Linux: 11 kolejnych misji i dwa tunele bossów, bez DEV; porażka na bossie 12 to wynik pilota testowego. Osobno 24/24 misje (wszystkie sześć planet i bossowie) dotarły do podsumowania przy istniejących uprawnieniach DEV, z rzeczywistymi wejściami gracza; 3154 kontrole HUD/stanu. Nie jest to pełne zwycięstwo zwykłej kampanii ani test graficzny Apple.
- iPad simulator build 67: menu, wybór statku, nawigacja orbit i misja 1 z realnym GPU/tickami PASS. Test iPhone simulator nadal wymaga potwierdzenia podglądu audio. Test build 68 obejmuje wszystkie 19 podglądów rzeczywistym interfejsem na symulatorze (tylko ścieżka diagnostyczna simulator, bez zmian realnego sterowania).
- AOT ARM64 device i x64 simulator: 135 eksportów, archiwa zrekonstruowane 1:1 z delta patch. Xcode build68 i test symulatora oczekują wyników CI. Żadna wersja nie jest zatwierdzana produkcyjnie automatycznie.



## Stage67 / build 69 — 30.12.2026 00:47 CET
- Build68: rzeczywisty Xcode PASS, IPA ARM64 rodziny 1/2, CRC i zgodne SHA/UUID, wydany. Symulatory build68 nadal weryfikują.
- Znaleziono i odtworzono dodatkowy błąd: aktualizacja ogólnej rewizji HUD w iOS restartowała niezmieniony utwór misji (po rzeczywistej zmianie broni frame 45056 spadał do 1024). Źródło PC przekazuje rewizję biblioteki muzycznej, nie HUD. Minimalna poprawka iOS używa 0 dla preview==-1 (zwykłe granie); rewizja biblioteki pozostaje oryginalna.
- Natywny test Linux: zmiana broni 45056→45056, brak resetu; 24/24 audio tras z pauzą/wznowieniem, 146 kontroli, 19/19 podglądów z cache. AOT device i simulator zbudowane i delty zweryfikowane 1:1, bez zmian PC/main. Nie potwierdzono fizycznego Apple.

## Stage68 / build70 — dotykowy DEV, 30.12.2026 01:04 CET
Kandydat lokalny: DEV dostępny przez przycisk w menu głównym i pauzie, z oryginalnymi PC DevClick/DevInput, czterema scenami, przełącznikami, suwakami i podglądem przerywników. 391 kontroli, 75 kombinacji podglądu, 6 prawdziwych światów tuneli; normalny zapis niezmieniony SHA. 24/24 misje zakończone przez nowe rzeczywiste wejście DEV (uprawnienia DEV aktywne); 3122 kontroli. Zimny test audio 512MiB GC: 19/19, 77 kontroli, wszystkie SHA PCM identyczne z build68, 0 niedopełnień, 4:21.61. Oba AOT archiwa i 138 eksportów zweryfikowane; Xcode i Apple simulator przed deklaracją działania. Wersja produkcyjna PC/main niezmieniona. Szczegóły Reports/STAGE68_DEV_REPORT.md.

## Stage69 / build71 — 30.12.2026 01:38 CET
Build70 Xcode PASS i dostarczony zweryfikowany IPA dla iPhone/iPad. Build71 kandydat wyłącznie w izolowanym porcie: synteza 19/19 przy limicie sterty 448 MiB (77 kontroli, wszystkie SHA PCM bit-identyczne; RSS 529833984 B, sterta 451848688 B, 4:18.09, zero niedopełnień). W skrajnym teście 384 MiB 18/19, Event Horizon nadal nie przechodzi; NIGHT TRACE przechodzi. 391 kontroli DEV oraz 24/24 realnych misji DEV z wejściami i 3198 kontrolami; normalny zapis DEV niezmieniony. AOT obu architektur 138 eksportów i delty zweryfikowane. Nie deklarujemy fizycznych testów Apple. Szczegóły Reports/STAGE69_MEMORY_REPORT.md.

## Stage70 / build72 – 30.12.2026 01:59 CET
Kandydat: sześć brakujących fraz HUD w istniejącym słowniku iOS, 81 kontroli i 4 języki PASS. Build70 iPad simulator 6/6 planet Metal, menu/orbit i dotyk DEV PASS, autentyczne klatki. Build71 rdzeń Linux: Easy i Normal 24/24 zwycięstwo bez DEV, wszystkie 6 tuneli, kupowanie i 11 wznowień; Hard nieukończony przez pilota. Trzy próby audio z ruchem/strzałem/pauzą 35s każda, 0 niedopełnień. Build72 391 DEV i 24/24 DEV, 19/19 PCM z cache, oba AOT 138 eksportów. Brak zmian PC/main. Raport Reports/STAGE70_LOCALIZATION_REPORT.md.
