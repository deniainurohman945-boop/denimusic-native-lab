import SwiftUI
import UniformTypeIdentifiers
import WebKit
import UIKit

@main
struct DeniMusicApp: App {
    @StateObject private var audio = AudioEngine()
    var body: some Scene { WindowGroup { MainView(audio: audio).preferredColorScheme(.dark).tint(Color(red: 0.12, green: 0.84, blue: 0.38)) } }
}

struct MainView: View {
    @ObservedObject var audio: AudioEngine
    @Environment(\.scenePhase) private var phase
    @State private var tab = 0
    @StateObject private var browser = BrowserModel()
    @StateObject private var direct = BrowserModel(standalone: true)
    var body: some View {
        TabView(selection: $tab) {
            AudioScreen(audio: audio).tabItem { Label("Native Audio", systemImage: "headphones") }.tag(0)
            CatalogScreen(browser: browser).tabItem { Label("Katalog", systemImage: "music.note.list") }.tag(1)
            DirectBrowserScreen(browser: direct).tabItem { Label("Browser Lab", systemImage: "globe") }.tag(2)
        }
        .onChange(of: tab) { value in
            if value != 0 { audio.stop() }
            if value != 1 { browser.pause() }
            if value != 2 { direct.pause() }
        }
        .onChange(of: phase) { value in if value != .active { browser.pause() } }
    }
}

struct AudioScreen: View {
    @ObservedObject var audio: AudioEngine
    @State private var importing = false
    @State private var adding = false
    @State private var title = ""
    @State private var address = ""
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24).fill(LinearGradient(colors: [Color(red: 0.12, green: 0.35, blue: 0.24), Color(white: 0.09)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            Image(systemName: "waveform").font(.system(size: 65, weight: .medium)).foregroundStyle(.green)
                        }.frame(height: 150)
                        Text(audio.current?.title ?? "Deni Native Lab").font(.title2.bold()).multilineTextAlignment(.center)
                        Text("AVPlayer • iOS Audio Session").font(.caption).foregroundStyle(.secondary)
                        Slider(value: Binding(get: { min(audio.elapsed, max(audio.duration, 1)) }, set: { audio.seek($0) }), in: 0...max(audio.duration, 1)).disabled(audio.duration <= 0)
                        HStack { Text(clock(audio.elapsed)); Spacer(); Text(clock(audio.duration)) }.font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        HStack(spacing: 24) {
                            Button { audio.shuffle.toggle() } label: { Image(systemName: "shuffle").foregroundStyle(audio.shuffle ? Color.green : Color.secondary) }.accessibilityLabel("Shuffle")
                            Button { audio.previous() } label: { Image(systemName: "backward.end.fill") }.accessibilityLabel("Sebelumnya")
                            Button { audio.toggle() } label: { Image(systemName: audio.playing ? "pause.circle.fill" : "play.circle.fill").font(.system(size: 58)) }.accessibilityLabel("Putar atau jeda")
                            Button { audio.next() } label: { Image(systemName: "forward.end.fill") }.accessibilityLabel("Berikutnya")
                            Button { audio.repeatAll.toggle() } label: { Image(systemName: "repeat").foregroundStyle(audio.repeatAll ? Color.green : Color.secondary) }.accessibilityLabel("Ulang antrean")
                        }.font(.title3).buttonStyle(.borderless)
                        Text(audio.message).font(.footnote).foregroundStyle(.secondary)
                        if audio.current != nil { Button("Hentikan audio") { audio.stop() }.buttonStyle(.borderless) }
                    }.padding(.vertical, 10)
                }
                Section("Antrean audio") {
                    ForEach(audio.songs) { song in
                        Button { audio.play(song) } label: {
                            HStack {
                                Image(systemName: song == audio.current ? "waveform" : "music.note").frame(width: 26)
                                VStack(alignment: .leading) { Text(song.title).foregroundStyle(.primary); Text(song.location == "demo" ? "Demo bawaan" : song.location.hasPrefix("https://") ? "Stream HTTPS" : "File lokal").font(.caption).foregroundStyle(.secondary) }
                                Spacer(); Image(systemName: "play.circle")
                            }
                        }
                    }.onDelete(perform: audio.remove)
                    Button { importing = true } label: { Label("Impor dari Files", systemImage: "folder") }
                    Button { adding = true } label: { Label("Tambah URL audio berizin", systemImage: "link") }
                    Button("Pulihkan audio demo") { audio.restoreDemo() }
                }
                Section("Uji iPhone") {
                    Text("Putar audio demo, kunci layar, lalu uji play/pause dari Lock Screen, Bluetooth dan Dynamic Island. Jangan menutup paksa aplikasi.")
                    Text("Katalog YouTube tetap memakai pemutar resmi di layar. Audio native tidak mengambil stream YouTube.").font(.footnote).foregroundStyle(.secondary)
                }
            }.navigationTitle("Deni Music 6.2")
            .fileImporter(isPresented: $importing, allowedContentTypes: [.audio], allowsMultipleSelection: true) { result in
                do { for url in try result.get() { try audio.addFile(url) }; audio.message = "File ditambahkan." } catch { audio.message = error.localizedDescription }
            }
            .alert("Tambah audio HTTPS", isPresented: $adding) {
                TextField("Judul", text: $title)
                TextField("https://…", text: $address).textInputAutocapitalization(.never).autocorrectionDisabled()
                Button("Simpan") { audio.addStream(title: title, address: address); title = ""; address = "" }
                Button("Batal", role: .cancel) { }
            } message: { Text("Gunakan URL langsung audio yang kamu miliki atau berizin, bukan halaman video.") }
        }
    }
    private func clock(_ sec: Double) -> String { let s = Int(max(0, sec.isFinite ? sec : 0)); return String(format: "%d:%02d", s / 60, s % 60) }
}

final class BrowserModel: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    let view: WKWebView
    @Published var error = ""
    private var trustedHost: String?
    private let standalone: Bool
    init(standalone: Bool = false) {
        self.standalone = standalone
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = .all
        config.allowsPictureInPictureMediaPlayback = standalone
        view = WKWebView(frame: .zero, configuration: config)
        super.init()
        view.navigationDelegate = self
        view.uiDelegate = self
        view.allowsBackForwardNavigationGestures = true
    }
    func load(_ address: String) {
        guard let url = URL(string: address.trimmingCharacters(in: .whitespacesAndNewlines)), url.scheme == "https", let host = url.host, (standalone || host.hasSuffix(".vercel.app")), url.user == nil, url.password == nil else { error = standalone ? "Gunakan alamat HTTPS yang valid." : "Gunakan alamat HTTPS Vercel project Deni Music."; return }
        trustedHost = host; error = ""; view.load(URLRequest(url: url))
    }
    func pause() { view.pauseAllMediaPlayback(completionHandler: nil) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError err: Error) { if (err as NSError).code != NSURLErrorCancelled { error = err.localizedDescription } }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError err: Error) { error = err.localizedDescription }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let u = navigationAction.request.url else { decisionHandler(.cancel); return }
        if navigationAction.targetFrame?.isMainFrame == false { decisionHandler(u.scheme == "https" || u.scheme == "about" ? .allow : .cancel); return }
        if u.scheme == "https", (standalone || u.host == trustedHost), navigationAction.targetFrame != nil { decisionHandler(.allow); return }
        // External links use the system browser/app, not hidden embedded playback.
        if u.scheme == "https", navigationAction.navigationType == .linkActivated || navigationAction.targetFrame == nil { UIApplication.shared.open(u) }
        decisionHandler(.cancel)
    }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { if let url = navigationAction.request.url, url.scheme == "https" { UIApplication.shared.open(url) }; return nil }
}

struct WebContainer: UIViewRepresentable {
    let model: BrowserModel
    func makeUIView(context: Context) -> WKWebView { model.view }
    func updateUIView(_ uiView: WKWebView, context: Context) { }
}

struct CatalogScreen: View {
    @ObservedObject var browser: BrowserModel
    @AppStorage("deni.catalog.url") private var savedURL = ""
    @State private var input = ""
    @State private var loaded = false
    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                HStack {
                    TextField("https://project-lab.vercel.app", text: $input).textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL).textFieldStyle(.roundedBorder)
                    Button("Buka") { savedURL = input; browser.load(input); loaded = true }.buttonStyle(.borderedProminent)
                }.padding(.horizontal)
                Text("Masukkan URL Vercel eksperimen v6.1. Katalog dan Library web tetap tersedia; data lokal Safari tidak otomatis berpindah.").font(.caption).foregroundStyle(.secondary).padding(.horizontal)
                if !browser.error.isEmpty { Text(browser.error).font(.caption).foregroundStyle(.orange) }
                if loaded { WebContainer(model: browser).frame(maxWidth: .infinity, maxHeight: .infinity) }
                else { Spacer(); Image(systemName: "globe").font(.system(size: 44)); Text("Hubungkan katalog Deni Music"); Spacer() }
            }.navigationTitle("Katalog Web").navigationBarTitleDisplayMode(.inline)
            .onAppear { if !loaded && !savedURL.isEmpty { input = savedURL; browser.load(savedURL); loaded = true } }
        }
    }
}

struct DirectBrowserScreen: View {
    @ObservedObject var browser: BrowserModel
    @State private var address = "https://music.youtube.com/"
    @State private var loaded = false
    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                HStack {
                    TextField("Alamat HTTPS", text: $address).textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL).textFieldStyle(.roundedBorder)
                    Button("Buka") { browser.load(address); loaded = true }.buttonStyle(.borderedProminent)
                }.padding(.horizontal)
                HStack {
                    Button { browser.view.goBack() } label: { Image(systemName: "chevron.left") }
                    Button { browser.view.goForward() } label: { Image(systemName: "chevron.right") }
                    Button { browser.view.reload() } label: { Image(systemName: "arrow.clockwise") }
                    Spacer()
                    Button("YouTube") { address = "https://www.youtube.com/"; browser.load(address); loaded = true }
                    Button("YT Music") { address = "https://music.youtube.com/"; browser.load(address); loaded = true }
                }.padding(.horizontal).buttonStyle(.borderless)
                Text("Browser WebKit biasa, terpisah dari API katalog. Pemutaran mengikuti aturan situs dan iOS; tidak ada pemaksaan background, ekstraksi audio atau pemblokiran iklan.").font(.caption).foregroundStyle(.secondary).padding(.horizontal)
                if !browser.error.isEmpty { Text(browser.error).font(.caption).foregroundStyle(.orange) }
                if loaded { WebContainer(model: browser).frame(maxWidth: .infinity, maxHeight: .infinity) }
                else { Spacer(); Image(systemName: "globe").font(.system(size: 44)); Text("Buka situs langsung untuk uji browser."); Spacer() }
            }.navigationTitle("Browser Lab").navigationBarTitleDisplayMode(.inline)
        }
    }
}
