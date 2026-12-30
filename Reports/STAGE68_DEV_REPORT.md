# Stage68 / build70 — źródłowy DEV dostępny dotykiem (kandydat)

Cel: iPhone/iPad bez klawiatury F2. Przycisk DEV w menu głównym i pauzie. Nie zmieniono normalnej mechaniki, PC/SteamOS, głównej gałęzi ani zapisu. Projekt korzysta z istniejących PC `Game.OpenDev`, `DevInput`, `DevClick`, `LaunchDev`, `DevArrival1060` i oryginalnej bramki `TransitionEntry909`. SwiftUI renderuje dane prawdziwego DEV, nie oddzielną symulację ani atrapę. Menu obejmuje wybór 25 sektorów, typ sceny, istniejące opcje DEV, broń testową, suwak LANCE i samonaprowadzanie, sześć tuneli oraz aktualny podgląd przerywników dla trzech statków. Podgląd korzysta z tego samego `NP1160CampaignMetalHost`, źródłowego `Game` i zegara przerywnika, odliczanie po pierwszej klatce GPU; nie uruchamia misji/zapisu. Tunel DEV wchodzi przez istniejący renderer i bramkę gotowości zasobów. Po wyjściu od nowa obowiązuje bramka pierwszej klatki renderera.

## Zmierzone testy lokalne (Linux, nie iPhone/iPad)
- `DEV_SOURCE_UI_PASS checks=391`: 25 sektorów, 4 sceny, 6 realnych światów tuneli (69/74/67/74/130/70 chunki), 75 kombinacji podglądu sektor/statki, suwaki, przełączniki, 4 języki, oryginalny zapis normalnej kampanii identyczny SHA-256 po uruchomieniu DEV. Zapis z DEV prawidłowo odrzucony. 
- `24/24` pełnych misji diagnostycznych przez NOWE wejście dotykowe DEV, 3122 kontrole HUD/stanu. Wbudowane opcje DEV (życia, wyposażenie, żetony) aktywne; to nie jest normalna kampania. Normalny test z poprzednich etapów: 11 misji, dwa tunele, porażka na bossie 12 bez DEV.
- .NET NativeAOT device ARM64 oraz simulator x64 zbudowane, 138 eksportów (trzy nowe). Archiwa delta zrekonstruowane i porównane bajt w bajt. 
- C# test zimnego audio na wcześniejszym build68 19/19, 512MiB GC, identyczne SHA PCM. Aktualny build70 powtórzył pełny zimny test audio, wynik PASS. W build69 potwierdzono poprawkę restartu utworu po zmianie broni i 24/24 trasy audio z pauzą/wznowieniem; zachowana.
- Xcode build70 i testy rzeczywistego symulatora są jeszcze przed wydaniem; nie deklaruje się PASS fizycznego sprzętu.
c7d46bfc990ee238b1758bd0661bd9261b7ccb1036f067163614215c26bb3bd2  stage70/core-stage68.a
13810aac3e836f7e14070b900de66ad245c61d165e277e1a28f6e0499af6628b  stage70/sim68.a
657051c3ac2f781e29bc4a80fb1ef443a8268dff7cda5a23f3a0bfa1642e7930  stage70/core-stage68-from66.zst
5f9336fb616d2d55248c868591f60a2d8d02af372c5d7e3f5177d842f383a755  stage70/sim68-from66.zst

Aktualizacja: zimny test audio build70 19/19, 77 kontroli, 4:21.61; limit sterty 512MiB; RSS 579383296 B, GC peak 520580240 B, zero niedopełnień, najdłuższe uzupełnienie 14 ms. Wszystkie ciężkie utwory (Gravity I/II, Night Trace, Event Horizon) zachowały PCM znane z build68. Dodatkowo 24/24 realnych misji diagnostycznych przez NOWY dotykowy DEV, 3122 kontrole (25.06 s przy przyspieszonej symulacji).

Porównanie pełnych 19 SHA-256 PCM wobec build68: wszystkie identyczne.
