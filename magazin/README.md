# DMDSMPRO Skript Marketplace

Magazinul este disponibil la `/magazin/` și folosește proiectul Supabase DMDSMPRO (`nckyaqngzvnsbqaptvgj`) pentru autentificare, produse, comenzi, dovezi de plată, cupoane și recenzii.

## Autentificare clienți

- Google OAuth prin Supabase Auth.
- Email + parolă cu confirmare de email.
- Resetare parolă prin email.
- Comenzile sunt asociate contului autentificat.

## Configurare Google OAuth (necesară în Dashboard)

1. Deschide Supabase → Authentication → Sign In / Providers → Google.
2. Activează Google și introdu OAuth Client ID și Client Secret din Google Cloud Console.
3. În Google Cloud, Authorized redirect URI trebuie să fie:
   `https://nckyaqngzvnsbqaptvgj.supabase.co/auth/v1/callback`
4. În Supabase → Authentication → URL Configuration, setează Site URL la domeniul public DMDSMPRO și adaugă URL-ul magazinului la Redirect URLs, de exemplu `https://DOMENIUL-TAU/magazin/**`.
5. Pentru emailuri de confirmare/resetare folosește un SMTP propriu în Authentication → SMTP Settings înainte de lansarea publică.

## Activarea administratorului

Conturile noi primesc rol implicit `helper` și `active=false`. Pentru a acorda acces la panoul magazinului, autentifică-te o dată cu contul Google/email dorit, apoi în Supabase SQL Editor rulează (înlocuiește adresa cu adresa ta reală):

```sql
update public.profiles
set role='founder', active=true, updated_at=now()
where lower(email)=lower('ADRESA-TA@EXEMPLU.RO');
```

Nu transforma niciodată acest pas într-o opțiune publică în interfața magazinului. Doar un administrator existent ar trebui să poată acorda roluri.

## Magazin și plăți

- Produsele și prețurile sunt salvate în Supabase; clientul poate păstra coșul local pe dispozitiv.
- Totalurile și reducerile sunt calculate în baza de date, nu acceptate din browser.
- Dovada plății este încărcată în bucket privat `store-proofs`.
- Fișierele Skript sunt în bucket privat `store-files`; linkurile de descărcare temporare sunt emise doar pentru comenzile aprobate/livrate.
- Administratorul verifică manual tranzacția PayPal, apoi aprobă sau respinge comanda.
- HTML-ul nu declară automat plata ca reușită. Pentru confirmare automată PayPal ar fi necesar un webhook server-side separat.

## Link PayPal

După activarea administratorului, intră în Magazin → Admin → Setări și adaugă linkul tău PayPal.me. Nu introduce niciodată parole sau chei API în HTML.

## Publicare

Folderul `magazin/` este servit de backendul Express existent din rădăcina proiectului. Dacă folosești și GitHub Pages separat, verifică setările de publicare și asigură-te că URL-urile Redirect Supabase includ domeniul final.
