# DapurBeku WhatsApp Bot (Node.js + Pairing Code + Gemini)

## Setup di Pterodactyl (Egg Node.js)
1. Upload & extract zip ini ke File Manager Pterodactyl.
2. Di menu **Startup / Environment Variables**, tambahkan:
   - `GEMINI_API_KEY` = API key Gemini kamu
   - `WA_PHONE_NUMBER` = nomor WA kamu (format `628xxxxxxxxxx`, tanpa `+` atau spasi)
3. Jalankan server (`npm start` atau `node index.js`).
4. **Kode Pairing 8 digit** akan muncul di console Pterodactyl.
5. Buka WhatsApp di HP -> **Perangkat Tertaut** -> **Tautkan dengan nomor telepon** -> masukkan kode tersebut.
