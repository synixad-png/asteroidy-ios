# NP1160 iOS – Stage70 / Build72 
30.12.2026 01:59 CET. Oddzielny port testowy, bez zmian PC i main.

## Rzeczywista obserwacja
Build70 iPad simulator (Metal, GitHub Actions run 52644000688/job162912546161) PASS: menu, nowa gra, orbita, sześć planet NEW HOME/BOREAS/MIRROR/ECLIPSE/MORPH/AETHER (misje 1/5/9/13/17/21), GPU completion status=4 error=nil i natywne ticki, dotykowy DEV i GPU podglądu przerywnika. Autentyczne klatki z symulatora, nie obrazy generowane. Każda scena została uruchomiona, nie oznacza pełnej kampanii Metal ani fizycznego testu iPad.
Na klatkach dostrzeżono 3 brakujące frazy angielskiego HUD: STATEK W TLE, TRANSPORT W TLE oraz WIR. W oryginalnym słowniku PC brakuje dokładnych fraz. Dodano do istniejącego słownika w adaptacji tylko iOS, bez nowego systemu tekstów. Uzupełniono również BRYLY, HP GRUP i KOOP z HUD bossów/kooperacji. Polski i nazwy planet bez zmian; EN pozostaje domyślny. Nie zmieniono grafiki i mechanik.
- 81 kontroli: sześć fraz samodzielnych i z liczbowym sufiksem, cztery języki (EN/PL/DE/RU), niezmienione nazwy sześciu planet, faktyczne HUD misji 5/21 w czterech językach. Wszystko PASS.
- Regresja DEV: 391 kontroli, 24/24 misje, 3196 kontroli, zachowany zapis. 19/19 podglądów muzyki z cache, wszystkie pełne SHA identyczne, 77 kontroli, zero niedopełnień, 20,93s. AOT obu architektur 138 eksportów.

## Nocny test Build71 – niezależna weryfikacja normalnej kampanii
Easy / Normal: 24/24 zwycięstwo bez DEV, 6/6 realnych tuneli, 11 zakupów talentu przez oryginalny ekran i 11 wznowień kampanii w każdym przebiegu. Easy: 307470 punktów, 4 życia, 23 zakupy, 1678 zużytej amunicji LANCE, 278097 ticków. Normal: 341050 punktów, 3 życia, 33 zakupy, 1726 LANCE, 313383 ticków. Hard: pilot Vanguard przegrał przy pierwszym bossie (3/24), Bastion przy misji2 (1/24). Nie ingerowano w balans ani zapis użytkownika. Są to rzeczywiste kroki natywnego C# w Linuksie (nie Apple GPU).
Trzy próby audio równocześnie z ruchem i strzelaniem w czasie rzeczywistym: MIRROR10 LANCE, AETHER21 LANCE, MIRROR10 primary; 35s na każdą, 4199 ticków/3015 pobrań audio, 0 niedopełnień, poprawne dwie akcje pauza/wznowienie w każdej, wszystkie 12597 weryfikacji czyszczenia zdarzeń audio po pojedynczym kroku PASS. Primary 240 strzałów, LANCE po 241 zużytej amunicji. Testy izolowane DEV na Linux, nie odsłuch na fizycznym iPhonie. Wnioski i pełne logi w repozytorium i checkpoint.

## Integralność źródła
Oryginalny plik Localization1104.cs SHA256 624b964da958eabdefbec0a9555114d3574fde69ea3bd54d2ebc864d990b6c83. iOS generowany wynik a051e671d0748d1b4bd56c3d1e18048c00a00ed40245c77bf539ecbc9f46ebc9. Jedna delta w istniejącej ścieżce generowania źródła, bez duplikacji implementacji. Xcode i fizyczne urządzenia do osobnej weryfikacji.
AOT archives SHA: ARM64 a1263fd50e342c147cd5cc68db792a38ec8e9598eb8d050362bf827186e1d929, sim e71a507da497019e607e3aaa61245087e09b1a899ea34d69d4cc9b03cd4dd079. Delty roundtrip cmp PASS: ccbf82dd63c7de41d2d1987c69bb8ac42dd15d9c60644f3f41a249ade6739a81, e2788bb9c07c767dd7e5582f53386f56876901d1657491fc02b54f42f923e0d2.
