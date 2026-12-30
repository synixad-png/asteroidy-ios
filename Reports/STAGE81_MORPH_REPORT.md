# NP1160 iOS – build 81, oddzielny kandydat testowy
30.12.2026. Nie zmieniono PC/SteamOS ani gałęzi main.

Build 80: iPhone/iPad symulator — sześć planet i sześć scen z realnymi
przedmiotami, natywne zakończenie bossa 04, dotyk podsumowania i TUNEL,
Metal status 4 bez błędu. Zwykła misja 1 osiągnęła podsumowanie, same
XCTest nie udowodniły jednak przejścia po dotknięciu (brak native ADVANCED).
Nie zmieniono reguł zakończenia. Button podsumowania jest aktywny zgodnie
z oryginalnym stanem SummaryFireArmed166, test oczekuje rzeczywistego
przycisku i logu native request/advance; nie wstawia bezpośrednio stanu.

MORPH: pomijamy kosztowne PrepareGroundRay1160 w ReadBurrowFrame, gdy
nie ma odświeżenia łaty. Tylko temat 4, obliczenie tej samej siatki następuje
przed rzeczywistym użyciem. Inne rodziny bez zmian. GroundRay oraz
istniejący generator, bez powielania mechaniki. Raport wyników A/B po
odtworzeniu dokładnych zasobów poniżej.

Przed pakowaniem zrekonstruowano dokładny core i sim stage70 z SHA-256
ustalonym w build80 CI; wykryto dwa rozbieżne zasoby z odtwarzania PC
(Boreas463 i FerrofluidRocks871), mimo tej samej geometrii binarnej
starszy GLB ma poprawne tablice JSON min/max zamiast skalarów.
Odzyskano oba dokładne gzip z autentycznego archiwum stage70:
Boreas 420c882b99ba53e9140f4e9caa0cf3725a6fce0564ef47d8e5124dba4ac798a7
Ferrofluid 2affa4e502daa2635fd78d982c50c6209f17a38b795d3d38f9a189b2acf2f98a
Wszystkie 188 zasobów, 165663899 B dokładnie obecne w autentycznym
archiwum stage70 i identyczne pomiędzy odbudowaną bazą i kandydatem.
Zachowano wszystkie 138 eksportów istniejącego ABI (w tym 3 DEV).
Wstępny test z odmiennymi 2 plikami nie jest podstawą wydania; pełna
powtórka po przywróceniu tych zasobów. Linux .NET 10.0.100 + ILC 10.0.16,
własny Dot, bez Work/Codex. Nie potwierdzono fizycznego Apple ani FPS.

Powtórka po przywróceniu wszystkich 188 poprawnych zasobów:
46 par, 26 220 klatek na wariant, 479 099 816 wartości float na wariant,
tożsame pakiety, realne wejścia i stan misji; 10 misji, w tym 17–20
z trzema ziarnami, odwrotną kolejnością i drugim rzeczywistym zdarzeniem.
W późniejszym przebiegu obecne są także roboty, odłamki i przedmioty.
Uśrednienie siedmiu par na misję MORPH (CPU wspólnych efektów):
M17 4.4352 -> 4.1930 ms (-5.46%); p99 +11.33%.
M18 4.9960 -> 4.5345 ms (-9.24%); p99 -6.79%.
M19 4.7351 -> 4.4474 ms (-6.08%); p99 +9.32%.
M20 4.5210 -> 4.4545 ms (-1.47%); p99 +2.08%.
Wahania także w niezmienionych sektorach, nie wykazano stabilnego zysku
p99 ani FPS. Nie wydawać jako poprawy płynności przed rzeczywistym
porównaniem na tym samym runnerze Metal. Test porównawczy tego samego
renderera i bazowego archiwum stage70, 4 MORPH, rzeczywiste aktywne
pakiety węża i łup, plus pozostałe sześć rodzin i OS touch regresje.
Wariant testowy nie oznacza zatwierdzenia produkcyjnego.

AOT 10.0.16 ARM64/X64 sim, 138 eksportów zgodnych dokładnie z build80;
identyczne archiwa wsparcia, zstd delta roundtrip cmp PASS.
Core e7633ac812499486c106bb9105a9b0f5f91c644c0c1ace5e56f85a337c0c3e1b
Sim 9be0ea93de7edec776f5df19f84ea6ba101fd98c63c3e2d1f9622719ef460ed1
Powtórka 24/24 misji DEV z poprawnymi zasobami: ten sam z góry ustalony
RunId61 w diagnostyce, oryginalny pilot i wejścia; wszystkie wyniki
mechaniki, punktacji, żyć, żetonów, strzałów i kroki identyczne.
3224 kontrole na wariant. Test używa istniejącego wyposażenia i
nieśmiertelności DEV, nie jest zwykłą kampanią. Audit code quality
critical_count=0; test skanera PASS; YAML i bash -n PASS.
