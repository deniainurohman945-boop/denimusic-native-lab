DENI MUSIC 6.0 NATIVE LAB — ALPHA
================================
Paket eksperimen terpisah; jangan upload ke repository lama.
Basis web: source ZIP v5.1 Playlist Edition, bukan v5.2 Audius Matching yang kurang cocok.
Tidak mengambil kode Brave langsung, tidak mengambil stream YouTube tersembunyi.
Katalog dan fitur web v5.1 tetap ada. Native Lab adalah aplikasi uji terpisah,
bukan port seluruh aplikasi. YouTube tetap memakai pemutar resmi yang terlihat.

A. DEPLOY WEB (iPhone/Android/PC, tanpa terminal)
1. Ekstrak ZIP. Di GitHub buat repo private denimusic-native-lab.
2. Upload semua isi folder termasuk api, public, native, package.json, vercel.json,
   README dan .github/workflows/android-lab.yml. Jangan upload folder induknya.
3. Commit ke main. Biarkan repo lama tetap utuh.
4. Vercel -> Add New -> Project -> Import repo denimusic-native-lab.
   Framework Other, Root ./, output public (sudah di vercel.json).
   Environment Variables: YOUTUBE_API_KEY = kunci yang telah ada pada proyek lama,
   masukkan lewat dashboard saja; jangan commit kunci. Aktifkan untuk Production.
   Kedua deployment akan berbagi kuota jika memakai satu kunci Google yang sama.
5. Deploy. Buka URL baru, lalu tombol Background Lab di Home (atau /lab.html).
   Ini uji media HTML native browser, bukan YouTube. Library tersimpan per domain,
   sehingga data domain lama tidak otomatis pindah. Import playlist kembali bila perlu.
   Katalog, Audius, playlist, analytics client tetap dari v5.1. Analytics proyek baru
   perlu diaktifkan terpisah jika ingin dashboard analitik.

B. BUILD ANDROID APK (GitHub, tanpa Expo account atau PowerShell)
1. Pastikan file .github/workflows/android-lab.yml benar-benar ada di repo.
   Jika folder bertitik tidak ikut upload: GitHub Add file -> Create new file,
   masukkan nama lengkap .github/workflows/android-lab.yml, salin seluruh isi
   WORKFLOW-ANDROID.txt ke editor, lalu Commit changes.
2. Tab Actions -> Build Android Lab APK -> Run workflow -> main -> Run workflow.
   Jika Actions dinonaktifkan, aktifkan untuk repo ini. Workflow manual saja.
3. Jika build hijau, buka hasil run, bagian Artifacts -> DeniMusic-Native-Lab-APK.
   Ekstrak unduhan, kirim APK ke Android ARM64 (kebanyakan HP modern).
4. Izinkan instalasi dari sumber file tersebut jika Android meminta. APK ini
   menggunakan signing pengujian bawaan template Expo; bukan untuk Play Store.
   Update berikutnya mungkin memerlukan uninstall bila tanda tangan debug berbeda.
5. Buka Deni Music Lab. Putar demo 3:30, kunci layar 2 menit, coba lock screen
   dan Bluetooth. Repeat tersedia. Kamu dapat memilih audio lokal yang kamu miliki.
   Tombol katalog membuka alamat Vercel di browser eksternal (default domain lama,
   bisa diubah di aplikasi). Mesin native tidak memutar YouTube. Tidak ada API key APK.

C. IPHONE NATIVE
Source Expo iOS dan config background audio tersedia di native/. Belum ada IPA.
Vercel tidak bisa build iOS. Build perangkat EAS resmi membutuhkan akun Expo,
Apple Developer Program aktif dan signing; Mac/Xcode personal signing adalah jalur lain.
Untuk sekarang iPhone dapat langsung menguji versi web dari langkah A.
Jangan bayar untuk build iOS hanya demi berharap YouTube background menjadi aktif.

D. STATUS
Paket source dan workflow, bukan APK/IPA yang sudah dibangun. Pemeriksaan lokal:
struktur, sintaks JavaScript web, konfigurasi JSON dan audio demo. Unduhan npm
terblokir di lingkungan pembuatan sehingga Expo/Gradle belum dapat diuji.
Build Actions pertama adalah validasi build nyata; jika gagal lihat log merah.
Perangkat, Google API asli, dan playback belum diuji. Audio demo dibuat dari
sintesis nada orisinal, bukan musik pihak lain. Web dan native sengaja terpisah.
