DENI MUSIC 6.2 — NATIVE iOS BROWSER LAB (ALPHA)
================================================
Ini paket tambahan untuk repo denimusic-native-lab, bukan pengganti website.
Versi stabil denimusic dan project Vercel lama tidak perlu disentuh.

TIGA TAB
1. Native Audio: AVPlayer, AVAudioSession playback, background audio, Now Playing,
   play/pause/next/previous/seek, queue lokal, shuffle, repeat, audio demo dan Files.
   Sumber stream HTTPS harus berizin; link YouTube bukan sumber audio native.
2. Katalog: masukkan URL Vercel project eksperimen v6.1. WebView memakai UI yang
   sudah berjalan, termasuk pencarian dan impor playlist. Video di katalog tetap
   foreground. Penyimpanan lokal WKWebView terpisah dari Safari/PWA.
3. Browser Lab: browser WebKit biasa untuk situs HTTPS langsung. Tidak memakai
   YouTube Data API, tidak menyembunyikan video, tidak mengubah skrip situs,
   tidak memblokir iklan, tidak memaksa video melanjutkan ketika layar terkunci.
   Background situs mengikuti WebKit, izin situs, akun dan iOS; belum teruji.
   Ini bukan fork Brave dan tidak menyalin kode Brave.

A. UPLOAD (WINDOWS, TANPA TERMINAL)
- Ekstrak ZIP. Di repo eksperimen pilih Code > Add file > Upload files.
- Upload folder ios-native dan file README-IOS-NATIVE.txt, WORKFLOW-IOS.txt.
- Commit ke main. Jangan menghapus public/, api/, vercel.json yang sudah ada.
- Bila .github/workflows/ios-native.yml tidak ikut upload (folder tersembunyi),
  buka WORKFLOW-IOS.txt, salin seluruh isi. Code > Add file > Create new file.
  Nama: .github/workflows/ios-native.yml. Tempel dan commit ke main.
- Workflow Android lama bisa dinonaktifkan. Workflow iOS ini manual saja.

B. BUILD UNSIGNED
- Actions > Build iOS Native Lab (unsigned) > Run workflow > main > Run workflow.
- Jika sukses, buka run > Artifacts > DeniMusicNative-UNSIGNED.
- Ekstrak ZIP artifact untuk mendapat DeniMusicNative-UNSIGNED.ipa.
- Ini IPA BELUM DITANDATANGANI. Jangan mencoba memasangnya langsung.
- macOS runner memakai kuota Actions; cek billing GitHub sebelum menjalankan.
  Tidak perlu Expo, Mac lokal atau Apple Developer berbayar untuk build unsigned.
- Vercel hanya untuk web/API yang sudah berjalan, tidak untuk build iOS.

C. SIGNING / INSTALASI (LANGKAH SETELAH BUILD LULUS)
- Opsi Windows: AltStore Classic + AltServer, dengan Apple Account sendiri.
  Ikuti panduan resmi https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows
  lalu coba impor IPA melalui My Apps > +. Free signing umumnya 7 hari dan perlu refresh.
  Aktifkan Developer Mode jika iOS meminta. Jalur ini belum diuji untuk paket ini.
  Jangan memberikan password Apple ke pihak lain atau memasukkannya ke GitHub.
- Opsi Mac: Xcode + Personal Team untuk uji sendiri; provisioning gratis terbatas.
  Generate project dengan XcodeGen (xcodegen generate dari ios-native), pilih team
  signing di Xcode, lalu Run ke iPhone. XcodeGen digunakan pada workflow CI juga.
- Opsi distribusi resmi: Apple Developer Program / TestFlight, berbayar.
  Tidak perlu membayar sebelum build berhasil dan jalur instalasi dipilih.

D. UJI DI IPHONE (SETELAH SIGNING)
- Native Audio: play demo, keluar ke Home, lock 2 menit, cek Lock Screen dan
  Dynamic Island; uji Bluetooth, next, repeat, file pribadi, gangguan telepon.
- Katalog: URL Vercel project eksperimen, cari YouTube, import playlist.
- Browser Lab: buka situs langsung, putar secara manual, tes home/lock. Jangan
  berasumsi akan sama dengan Brave. Tidak ada perubahan pada pemutar situs.
- Force quit memang menghentikan audio. Jangan gunakan itu sebagai uji background.

BATASAN / TES
- Swift parser Linux: lulus. YAML, JSON, media demo, ZIP: diperiksa lokal.
- Tidak ada Xcode / SDK Apple di lingkungan pembuatan. Build, signing, instalasi,
  API katalog live, native background, dan direct browser belum diuji.
- Kebijakan YouTube API melarang background player dan pemisahan audio/video:
  https://developers.google.com/youtube/terms/developer-policies/
- Apple audio: https://developer.apple.com/documentation/avfoundation/configuring-your-app-for-media-playback
- Tidak ada jaminan background YouTube atau akses bebas iklan. Versi ini menguji
  kemampuan native sebenarnya, bukan solusi pasti untuk katalog YouTube.
