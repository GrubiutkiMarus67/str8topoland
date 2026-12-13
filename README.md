# Str8 To Poland — starter project

Ciemny marketplace w czarno-pomarańczowym stylu.

## Co zawiera paczka
- Responsywny frontend HTML/CSS/JS.
- Katalog produktów, wyszukiwanie, sortowanie i kategorie.
- Koszyk z kosztem InPost: 13 zł za każdego sprzedawcę.
- Formularz zgłoszeń.
- Panel sprzedawcy i panel administratora (wersja demonstracyjna).
- Przykładowy schemat bazy Supabase (`supabase.sql`).

## Uruchomienie demonstracji
1. Rozpakuj ZIP.
2. Otwórz `index.html` w przeglądarce albo uruchom prosty lokalny serwer.
3. Zaloguj się dowolnym testowym adresem e-mail i hasłem (minimum 6 znaków).
4. Aby wejść do demonstracyjnego panelu admina, użyj adresu `minecraftdezment@gmail.com`.

**Uwaga:** to jest lokalna demonstracja. Dane zapisują się w localStorage tej przeglądarki. Nie jest to bezpieczne logowanie i nie wolno używać go do prawdziwych transakcji. Każdy może w trybie demo podszyć się pod adres administratora. Nie wpisuj prawdziwych haseł ani danych osobowych.

## Co trzeba zrobić przed publicznym uruchomieniem
1. Utworzyć projekt Supabase.
2. Uruchomić `supabase.sql` w SQL Editorze i przejrzeć polityki RLS z osobą techniczną.
3. Włączyć Email/Password i Google OAuth w Supabase Auth.
4. Dodać bezpieczne logowanie Supabase do aplikacji (zamiast demonstracyjnego logowania w `app.js`).
5. Ustawić administratora przez UUID w tabeli `profiles` zgodnie z komentarzem w SQL. Nie nadawać admina po samym e-mailu w kodzie przeglądarki.
6. Dodać bezpieczny backend do tworzenia zamówień, naliczania prowizji, obsługi czatu i statusów.
7. Podłączyć oficjalne API InPost po uzyskaniu dostępu do konta nadawcy; samo wpisanie „InPost” nie tworzy etykiet ani śledzenia.
8. Dodać płatności w osobnym etapie, zgodnie z ustaleniami.

## Ważne ograniczenia obecnej wersji
- Płatności są wyłączone.
- Google OAuth jest tylko przyciskiem informacyjnym — wymaga konfiguracji Supabase.
- Przesyłki i numery paczek nie są realnie nadawane.
- Chat, zwroty, weryfikacja zakupów i opinie wymagają backendu.
- Przycisk administracyjny i dane demonstracyjne nie stanowią zabezpieczenia produkcyjnego.

Nie publikuj tej wersji jako działającego sklepu i nie przyjmuj prawdziwych zamówień, dopóki nie zostanie podłączony backend i zabezpieczenia.
