DENI MUSIC 6.1 — iOS LAB (PWA + source native opsional)
=====================================================
Fokus iPhone, tanpa Android APK, PowerShell, Apple Developer atau Mac untuk jalur web.
Basis: v6.0 Native Lab, dengan katalog v5.1. Bukan fork Brave dan bukan pemutar
YouTube audio-only. Tidak ada stream YouTube yang dipisahkan dari video.

UPDATE REPO EKSPERIMEN (jangan gunakan repo stabil denimusic)
1. Ekstrak ZIP, buka folder ekstrak dan pilih seluruh isi, bukan folder induknya.
2. GitHub -> denimusic-native-lab -> Code -> Add file -> Upload files.
3. Drag & drop isi folder, Commit langsung ke main. File lama yang namanya berbeda
   tidak otomatis dihapus oleh upload GitHub; tidak dipakai oleh index/sw baru.
4. Jika workflow Android lama masih ada, boleh Disable workflow melalui Actions
   atau hapus .github/workflows/android-lab.yml dari tab Code. Tidak perlu run.
5. Jika repo ini sudah terhubung ke Vercel, deployment otomatis. Jika belum,
   Vercel -> Add New -> Project -> Import denimusic-native-lab (bukan denimusic).
   Framework Other, root ./, Output public. Build dan Install override OFF;
   vercel.json telah mengatur build/install tanpa langkah npm untuk PWA.
   Environment Variables: YOUTUBE_API_KEY (masukkan key lama dari dashboard untuk
   project eksperimen, Production). Jangan taruh key di GitHub. Kuota dibagi bila
   kedua deployment memakai key yang sama. Analytics perlu aktif di project baru.
6. Tunggu status Ready di dashboard, buka URL project eksperimen di Safari iPhone.
   Jika masih versi 6.0, tutup dan buka kembali halaman, refresh; service worker
   baru punya cache versi 6.1. Jika tetap stale, uji URL baru di Safari private dulu.
   Jangan hapus data situs tanpa backup library. Domain stabil tidak berubah.

INSTALASI IPHONE (PWA)
Safari -> Share -> Add to Home Screen / Tambahkan ke Layar Utama -> Add.
Buka icon Deni iOS Lab. Home menampilkan 6.1 iOS LAB.
Library bersifat per-domain; koleksi dari domain stabil tidak otomatis pindah.

TES AUDIO IOS
Home -> iOS Background Lab. Putar demo orisinal 3:30, repeat OFF, posisi awal.
Kunci layar 60 detik. Dengarkan langsung, coba Lock Screen / Dynamic Island.
Buka kembali, periksa log waktu background dan perubahan posisi. Posisi saja
bukan bukti pemutaran berkelanjutan. Uji ulang Safari vs Home Screen.
Pilih audio pribadi dari Files jika ingin uji lagu yang memang kamu miliki;
file hanya diputar lokal (tidak diunggah). Dukungan codec tergantung iOS.
Audio Session type playback diaktifkan bila didukung untuk audio langsung;
Media Session membantu kontrol OS. Audius engine tetap tersedia.
Tidak memaksa pemutaran saat OS menjeda, tidak membuat silent keepalive.

KATALOG YOUTUBE
Search, import, simpan link playlist, shuffle, repeat dan autoplay foreground
masih tersedia. Tombol Buka lagu/playlist di YouTube Music membuka layanan resmi;
OS dapat memilih browser atau aplikasi. Background melalui YouTube Music sesuai
kelayakan akun (umumnya Premium), bukan melalui Deni Music. Video IFrame Deni Music
masih harus terlihat dan akan berhenti saat halaman disembunyikan.
API key dan Audio Session tidak memberi akses streaming audio YouTube langsung.

SOURCE NATIVE IOS (opsional, folder native/)
Expo SDK 55 / expo-audio dengan background audio mode, demo dan file lokal.
Belum berupa IPA. Tidak diperlukan untuk instalasi PWA. Vercel tidak membangun IPA.
Jika nanti memilih native: Xcode di Mac + signing atau EAS build perangkat iOS
(Apple Developer Program diperlukan untuk jalur EAS). Expo Go tidak menggantikan
pengujian config plugin aplikasi sendiri. Jangan membeli signing hanya untuk
membuka background YouTube. Native membuka katalog sebagai web eksternal.

PENGUJIAN / BATASAN
Lihat TESTS.txt. Tidak ada build IPA aktual, pengujian iPhone, atau API live.
Tidak ada perubahan pada endpoint pencarian / playlist server dari v6.0.
