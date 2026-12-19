# DMDSMPRO — comunitate Minecraft

Site web în română și engleză pentru comunitatea DMDSMPRO, cu modul de promovare a serverelor Minecraft și integrare Discord.

## Ce conține
- Pagina principală responsive: `/`
- Formular de promovare: `/promovare/`
- Panou de moderare: `/promovare/admin.html`
- Discord OAuth2 cu scope minim `identify`, verificare state și sesiuni securizate.
- Verificare Java și Bedrock prin `minecraft-server-util`.
- PostgreSQL pentru utilizatori, anunțuri și jurnal de moderare.
- Bot Discord.js: creează thread-uri în Forum, pune tag-ul ediției și arhivează/redeschide thread-ul după status.
- Un singur anunț per adresă și port.

## Instalare backend
Ai nevoie de Node.js 20+ și PostgreSQL.

1. Creează o bază de date PostgreSQL.
2. Rulează `database/schema.sql` în baza de date.
3. Copiază `server/.env.example` ca `server/.env` și completează valorile.
4. În terminal: `cd server`
5. Rulează: `npm install`
6. Rulează: `npm start`

## Autentificare Google pentru administrator
1. În Google Cloud Console creează un OAuth Client ID de tip Web application.
2. La Authorized redirect URIs adaugă exact valoarea din `GOOGLE_CALLBACK_URL` (în producție folosește domeniul HTTPS al backendului).
3. Completează `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` și `GOOGLE_CALLBACK_URL` în `server/.env`.
4. În `ADMIN_GOOGLE_EMAILS` păstrează doar adresa Google autorizată. Configurația inițială din exemplu este `Andreiion1234e@gmail.com`; schimb-o dacă vrei alt cont.
5. În panoul `/promovare/admin.html` apasă „Continuă cu Google (Administrator)”. Google verifică adresa de email, iar serverul acordă acces numai adreselor din lista administratorilor.

Autentificarea Google este pentru accesul de administrator. Utilizatorii care publică servere folosesc în continuare autentificarea Discord.

## Discord Developer Portal
1. Creează o aplicație Discord și adaugă un Bot.
2. La OAuth2 > Redirects adaugă exact valoarea din `DISCORD_CALLBACK_URL`.
3. Client ID, Client Secret și Bot Token rămân doar în `.env`.
4. Invită botul pe server cu permisiuni de vizualizare canal, trimitere mesaje, creare thread-uri publice și gestionare thread-uri.
5. Creează un canal de tip Forum și două etichete: Java Edition și Bedrock Edition.
6. Copiază ID-urile forumului și ale etichetelor în `.env`.
7. Pune ID-ul tău Discord în `ADMIN_DISCORD_IDS`.

## Publicare
Frontend-ul poate fi găzduit static, dar Discord OAuth2, botul, API-ul și monitorizarea serverelor NU funcționează pe GitHub Pages singur. Rulează backendul pe un host Node.js cu HTTPS și setează `DISCORD_CALLBACK_URL` la adresa backendului. Pentru producție, servește frontend-ul și API-ul prin același origin sau configurează corect CORS și cookie-urile dacă folosești domenii diferite.

## Securitate
Nu publica niciodată `server/.env`, tokenul botului, Client Secret sau SESSION_SECRET. Nu cere parola Discord utilizatorilor. OAuth2 folosește redirecționare către Discord și cere numai identitatea contului. Activează HTTPS în producție și folosește un secret aleatoriu lung pentru sesiuni.
