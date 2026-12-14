import Foundation
import AVFoundation
import MediaPlayer
import UIKit
import Combine

struct Song: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var location: String // demo, local filename, or HTTPS URL
    var url: URL? {
        if location == "demo" { return Bundle.main.url(forResource: "demo", withExtension: "mp3") }
        if location.hasPrefix("https://") { return URL(string: location) }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent(location)
    }
}

final class AudioEngine: ObservableObject {
    @Published private(set) var songs: [Song] = []
    @Published private(set) var current: Song?
    @Published private(set) var playing = false
    @Published private(set) var elapsed = 0.0
    @Published private(set) var duration = 0.0
    @Published var repeatAll = false
    @Published var shuffle = false { didSet { playedIDs = [] } }
    private var playedIDs: Set<UUID> = []
    @Published var message = "Pilih audio untuk memulai."
    private let player = AVPlayer()
    private var timeObserver: Any?
    private var notices: [NSObjectProtocol] = []
    private var statusObserver: NSKeyValueObservation?
    private var itemObserver: NSKeyValueObservation?
    private var wasPlaying = false
    private let storageKey = "deni.native.queue.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: storageKey), let items = try? JSONDecoder().decode([Song].self, from: data) {
            songs = items
        } else { songs = [Song(title: "Deni — Audio Test", location: "demo")] }
        player.automaticallyWaitsToMinimizeStalling = true
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 600), queue: .main) { [weak self] time in
            guard let self else { return }
            self.elapsed = time.seconds.isFinite ? max(0,time.seconds) : 0
            let d = self.player.currentItem?.duration.seconds ?? 0
            self.duration = d.isFinite ? max(0,d) : 0
        }
        statusObserver = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.playing = player.timeControlStatus == .playing
                self.updateNowPlaying()
            }
        }
        let nc = NotificationCenter.default
        notices.append(nc.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: nil, queue: .main) { [weak self] n in
            guard let self, let item = n.object as? AVPlayerItem, item === self.player.currentItem else { return }
            self.next(automatic: true)
        })
        notices.append(nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] n in
            self?.interruption(n)
        })
        notices.append(nc.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] n in
            if (n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt) == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { self?.pause() }
        })
        registerRemoteCommands()
    }

    private func persist() { if let data = try? JSONEncoder().encode(songs) { UserDefaults.standard.set(data, forKey: storageKey) } }
    func addFile(_ url: URL) throws {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        let name = UUID().uuidString + "." + (url.pathExtension.isEmpty ? "audio" : url.pathExtension)
        let dest = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(name)
        try FileManager.default.copyItem(at: url, to: dest)
        songs.append(Song(title: url.deletingPathExtension().lastPathComponent, location: name)); persist()
    }
    func addStream(title: String, address: String) {
        guard let u = URL(string: address.trimmingCharacters(in: .whitespacesAndNewlines)), u.scheme == "https", let host = u.host, !host.isEmpty, u.user == nil, u.password == nil else { message = "Masukkan URL HTTPS audio yang kamu berhak putar."; return }
        let excluded = ["youtube.com", "youtu.be", "googlevideo.com", "ytimg.com"]
        guard !excluded.contains(where: { host.lowercased() == $0 || host.lowercased().hasSuffix("." + $0) }) else { message = "Link YouTube bukan URL audio native. Gunakan katalog."; return }
        guard !songs.contains(where: { $0.location == u.absoluteString }) else { message = "Audio sudah ada."; return }
        songs.append(Song(title: title.isEmpty ? u.lastPathComponent : title, location: u.absoluteString)); persist(); message = "Audio ditambahkan."
    }
    func remove(_ offsets: IndexSet) {
        for i in offsets.sorted(by: >) {
            let song = songs[i]
            if song == current { stop() }
            if song.location != "demo", !song.location.hasPrefix("https://"), let u = song.url { try? FileManager.default.removeItem(at: u) }
            songs.remove(at: i)
        }
        persist()
    }
    func restoreDemo() { if !songs.contains(where: { $0.location == "demo" }) { songs.insert(Song(title: "Deni — Audio Test", location: "demo"), at: 0); persist() } }
    private func activate() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default)
        try session.setActive(true)
    }
    func play(_ song: Song) {
        guard let url = song.url else { message = "File tidak ditemukan."; return }
        do { try activate() } catch { message = error.localizedDescription; return }
        current = song; playedIDs.insert(song.id); elapsed = 0; duration = 0; message = "Memuat audio…"
        let item = AVPlayerItem(url: url)
        itemObserver = item.observe(\.status, options: [.new, .initial]) { [weak self] item, _ in
            DispatchQueue.main.async {
                guard let self, item === self.player.currentItem else { return }
                if item.status == .failed { self.message = item.error?.localizedDescription ?? "Audio gagal."; self.pause() }
                if item.status == .readyToPlay { self.message = "Audio siap."; let d = item.duration.seconds; self.duration = d.isFinite ? max(0, d) : 0; self.updateNowPlaying() }
            }
        }
        player.replaceCurrentItem(with: item); player.play(); updateNowPlaying()
    }
    func resume() {
        if current == nil { if let first = songs.first { play(first) }; return }
        do { try activate(); if duration > 0 && elapsed >= duration - 0.2 { seek(0) }; player.play(); updateNowPlaying() } catch { message = error.localizedDescription }
    }
    func pause() { player.pause(); playing = false; updateNowPlaying() }
    func stop() { player.pause(); player.replaceCurrentItem(with: nil); current = nil; elapsed = 0; duration = 0; playing = false; MPNowPlayingInfoCenter.default().nowPlayingInfo = nil; try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
    func toggle() { if player.timeControlStatus != .paused { pause() } else { resume() } }
    func seek(_ value: Double) {
        guard current != nil, value.isFinite else { return }
        let t = max(0, duration > 0 ? min(duration,value) : value)
        player.seek(to: CMTime(seconds: t, preferredTimescale: 600)) { [weak self] _ in DispatchQueue.main.async { self?.updateNowPlaying() } }
    }
    func next(automatic: Bool = false) {
        guard !songs.isEmpty else { stop(); return }
        guard let current, let i = songs.firstIndex(of: current) else { play(songs[0]); return }
        if shuffle && songs.count > 1 {
            if let s = songs.filter({ !playedIDs.contains($0.id) }).randomElement() { play(s); return }
            if repeatAll || !automatic { playedIDs = [current.id]; if let s = songs.filter({ $0 != current }).randomElement() { play(s) } }
            else { pause(); message = "Antrean selesai."; playedIDs = [] }
            return
        }
        if i + 1 < songs.count { play(songs[i + 1]) }
        else if repeatAll || !automatic { play(songs[0]) }
        else { pause(); message = "Antrean selesai." }
    }
    func previous() { if elapsed > 3 { seek(0); return }; guard let current, let i = songs.firstIndex(of: current), !songs.isEmpty else { return }; play(songs[(i + songs.count - 1) % songs.count]) }
    private func interruption(_ n: Notification) {
        guard let raw = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt, let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        if type == .began { wasPlaying = playing; pause() }
        else if type == .ended {
            let opts = AVAudioSession.InterruptionOptions(rawValue: n.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
            if wasPlaying && opts.contains(.shouldResume) { resume() }; wasPlaying = false
        }
    }
    private func updateNowPlaying() {
        guard let song = current else { return }
        var info: [String: Any] = [MPMediaItemPropertyTitle: song.title, MPMediaItemPropertyArtist: "Deni Native Lab", MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsed, MPNowPlayingInfoPropertyPlaybackRate: player.rate]
        if duration > 0 { info[MPMediaItemPropertyPlaybackDuration] = duration }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
    private func registerRemoteCommands() {
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.resume() }; return .success }
        c.pauseCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.pause() }; return .success }
        c.togglePlayPauseCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.toggle() }; return .success }
        c.nextTrackCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.next() }; return .success }
        c.previousTrackCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.previous() }; return .success }
        c.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            DispatchQueue.main.async { self?.seek(e.positionTime) }; return .success
        }
    }
    deinit { if let timeObserver { player.removeTimeObserver(timeObserver) }; notices.forEach { NotificationCenter.default.removeObserver($0) } }
}
