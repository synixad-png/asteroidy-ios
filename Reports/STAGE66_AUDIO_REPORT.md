# NEBULANCE PRIME NP1160 — port iOS (osobna gałąź testowa)

**Stan 30.12.2026 00:20 CET.** Referencja PC NP1160 Windows/SteamOS pozostaje nietknięta; nie jest to promocja main. Port bazuje na istniejącym Swift/Metal i oryginalnym natywnym rdzeniu C#. Build 67 z poprawkami HUD, dotyku, nawigacji, dźwięków i NIGHT TRACE skompilowano w Xcode i zweryfikowano IPA dla ARM64 i rodzin 1/2. Plik został wydany do testów użytkownika. Nie potwierdzono jeszcze fizycznego iPhone/iPad po tej zmianie.

## Build 68: kontrola pamięci audio
- Wykryto OOM tykający Gravity Ascent I/II po kolejnych odsłuchach na ograniczonej stercie. Zachowano oryginalne miksy, kolejność obliczeń i precyzję PCM. Oddzielono etapy syntezy, użyto współdzielonego blokowego pliku tymczasowego z dokładnymi float i kompaktowania LOH między syntezami. Brak nowych plików muzycznych w IPA. Pliki robocze samoczynnie zamykane/usuwane. Night Trace naprawiono w build 67.
- Dwa niezależne pełne testy oryginalnej biblioteki muzycznej w natywnym C# Linux: 19/19 podglądów, wszystkie 19 sum PCM SHA-256 zgodne z build 67. Zimny test (pusta pamięć podręczna): 4:52, 77 kontroli, limit sterty 512 MiB, szczyt GC 520 968 184 B, RSS 579 780 608 B; zero wykrytych niedopełnień audio, największe uzupełnienie 6 ms. Odsłuch każdego utworu potwierdzono faktycznym postępem odtwarzania i niezerowymi próbkami; pełną długość PCM wygenerowano i zahashowano. Nie deklaruję przesłuchania każdego utworu od początku do końca na fizycznym iPhonie.
- Normalna kampania Linux: 11 kolejnych misji i dwa tunele bossów, bez DEV; porażka na bossie 12 to wynik pilota testowego. Osobno 24/24 misje (wszystkie sześć planet i bossowie) dotarły do podsumowania przy istniejących uprawnieniach DEV, z rzeczywistymi wejściami gracza; 3154 kontrole HUD/stanu. Nie jest to pełne zwycięstwo zwykłej kampanii ani test graficzny Apple.
- iPad simulator build 67: menu, wybór statku, nawigacja orbit i misja 1 z realnym GPU/tickami PASS. Test iPhone simulator nadal wymaga potwierdzenia podglądu audio. Test build 68 obejmuje wszystkie 19 podglądów rzeczywistym interfejsem na symulatorze (tylko ścieżka diagnostyczna simulator, bez zmian realnego sterowania).
- AOT ARM64 device i x64 simulator: 135 eksportów, archiwa zrekonstruowane 1:1 z delta patch. Xcode build68 i test symulatora oczekują wyników CI. Żadna wersja nie jest zatwierdzana produkcyjnie automatycznie.

## Kontrola archiwów
3feb499d7505ab9a2d4a90c517c0b76ac3c88b7eefaac13bc0154170230406ef  stage66/core-stage66.a
9f7aa9beb711d852b97475e52be439deac2e0e4f66084f05ecb26b04c4a662bb  stage66/sim66.a
db23699e6fc883641251f8bc54609bc36e0beecd334aba2b30103078051da2c4  stage66/core-stage66.patch.zst
840e02057321cc04dd9db97bc2e3d504810b0e873d3dc6963a608623606ed06a  stage66/sim66.patch.zst

## Testy
ALL_MUSIC_PASS tracks=19 checks=77 rssPeak=579780608 heapPeak=520968184 elapsed=00:04:52.3947715
Audio queue: reserve=12288 frames; detected empty=0; sampled minimum=10240; largest refill=6 ms; stopped=True
NATIVE_MISSION_RESULT complete=24/24 controls=3154 elapsed=00:00:28.6661690 test-only DEV entry with existing DEV invulnerability, max equipment, real player inputs
