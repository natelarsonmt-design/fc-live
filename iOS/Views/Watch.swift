import SwiftUI
import AVKit
import SafariServices
import WebKit

// MARK: - AirPlay
//
// AirPlay is the headline feature on iPhone and iPad: every place a game can
// play shows the system AirPlay picker, and both players allow external
// playback, so a game moves to the TV in one tap while the game page (score,
// line score, stats, plays) stays on the phone.

/// The system AirPlay button (AVRoutePickerView), gold while a TV is in use.
struct AirPlayButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.tintColor = .white
        view.activeTintColor = UIColor(FCTheme.gold)
        view.prioritizesVideoDevices = true
        return view
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

/// "Watch here or AirPlay to your TV" strip with the picker built in.
struct AirPlayHint: View {
    var text = "Watch here, or AirPlay the game to your TV. Scores and stats stay on your phone."

    var body: some View {
        HStack(spacing: 12) {
            AirPlayButton()
                .frame(width: 34, height: 34)
                .background(FCTheme.sky.opacity(0.25), in: Circle())
            Text(text)
                .font(.footnote)
                .foregroundStyle(FCTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(FCTheme.surface, in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Players

/// Plays a game inline at the top of its page, the moment Watch is tapped:
/// - a direct HLS stream in AVPlayer (AirPlay and Picture in Picture built in);
/// - a YouTube video in YouTube's official embedded player, which also
///   AirPlays;
/// - a YouTube channel link plays the game's broadcast on that channel
///   ([foundVideoID], looked up when the page opened); when none fits, or
///   the school doesn't allow embedding, the YouTube app opens on its own.
/// Streaming-network pages never get here: Watch opens them in an in-app
/// browser ([SafariView]).
struct WatchView: View {
    let game: Game
    var foundVideoID: String?
    /// False while the channel lookup is still running.
    var looked = true
    /// Seconds in to start, for a doubleheader's second game.
    var startAt: Int?
    @State private var embedFailed = false
    @Environment(\.openURL) private var openURL

    private var videoID: String? { YouTubeEmbed.videoID(from: game.videoURL) ?? foundVideoID }

    var body: some View {
        Group {
            if let hls = game.hlsURL {
                InlinePlayer(url: hls)
            } else if let id = videoID, !embedFailed, looked {
                YouTubeEmbed(videoID: id, startAt: startAt) { embedFailed = true }
            } else if !looked {
                ZStack {
                    Color.black
                    ProgressView().tint(FCTheme.gold)
                }
            } else {
                handoff
            }
        }
        // Nothing to embed: hand straight to YouTube, no extra tap.
        .task(id: "\(looked)-\(videoID ?? "")-\(embedFailed)") {
            guard game.hlsURL == nil else { return }
            if embedFailed, let id = videoID, let url = URL(string: "https://www.youtube.com/watch?v=\(id)") {
                openURL(url)
            } else if videoID == nil, looked, let url = game.videoURL {
                openURL(url)
            }
        }
    }

    /// Watch plays inside the page (stream, video or channel); other links
    /// open in the in-app browser.
    static func playsInline(_ game: Game) -> Bool {
        game.hlsURL != nil || YouTubeEmbed.videoID(from: game.videoURL) != nil
            || YouTubeLookup.channelURL(game.videoURL) != nil
    }

    private var handoff: some View {
        VStack(spacing: 12) {
            Text("This game streams on \(game.home.school.name)'s YouTube channel.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.85))
            if let url = game.videoURL {
                Button {
                    openURL(url)
                } label: {
                    Label("Open in YouTube", systemImage: "play.rectangle.fill")
                        .font(.headline)
                }
                .buttonStyle(.borderedProminent)
                .tint(FCTheme.live)
            }
            Text("The YouTube app can AirPlay it to your TV, too.")
                .font(.caption)
                .foregroundStyle(FCTheme.textSecondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

/// A web page in the in-app browser (SFSafariViewController), the way
/// social apps open links: the viewer's network logins live there.
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(FCTheme.gold)
        controller.preferredBarTintColor = .black
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

/// A page for [SafariView], as a sheet item.
struct WebPage: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

/// AVPlayerViewController for direct HLS streams.
struct InlinePlayer: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        PhoneAudio.useForVideo()
        let controller = AVPlayerViewController()
        let player = AVPlayer(url: url)
        player.allowsExternalPlayback = true
        player.usesExternalPlaybackWhileExternalScreenIsActive = true
        controller.player = player
        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        player.play()
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {}

    static func dismantleUIViewController(_ controller: AVPlayerViewController, coordinator: ()) {
        controller.player?.pause()
    }
}

/// YouTube's official embedded player in a web view, playing as it loads,
/// with inline playback and AirPlay allowed. [onFail] runs when YouTube
/// refuses the embed (embedding turned off, private or removed video).
struct YouTubeEmbed: UIViewRepresentable {
    let videoID: String
    var startAt: Int?
    var onFail: () -> Void = {}

    final class Coordinator: NSObject, WKScriptMessageHandler {
        var onFail: () -> Void
        init(onFail: @escaping () -> Void) { self.onFail = onFail }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            DispatchQueue.main.async { self.onFail() }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(onFail: onFail) }

    func makeUIView(context: Context) -> WKWebView {
        PhoneAudio.useForVideo()
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(context.coordinator, name: "hs")

        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.isScrollEnabled = false
        // An https origin gives the embed the referrer YouTube requires.
        web.loadHTMLString(Self.page(videoID, start: startAt), baseURL: URL(string: "https://homestandlive.com"))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.onFail = onFail
    }

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "hs")
        web.loadHTMLString("", baseURL: nil)   // stop playback when leaving
    }

    /// YouTube's IFrame player: starts playing when ready, and posts to the
    /// "hs" handler when it can't; [start] seconds in, for a doubleheader's
    /// second game. Same page as Android's youTubePage().
    static func page(_ id: String, start: Int? = nil) -> String {
        """
        <!doctype html><html><head>
        <meta name="viewport" content="width=device-width,initial-scale=1">
        <style>html,body{margin:0;height:100%;background:#000}
        #player{position:absolute;inset:0;width:100%;height:100%;border:0}</style>
        </head><body>
        <div id="player"></div>
        <script>
        function failed(code) {
          if (window.HS) HS.failed(code);
          else if (window.webkit && webkit.messageHandlers.hs) webkit.messageHandlers.hs.postMessage(code);
        }
        function onYouTubeIframeAPIReady() {
          new YT.Player('player', {
            videoId: '\(id)',
            width: '100%', height: '100%',
            playerVars: { playsinline: 1, autoplay: 1, rel: 0, start: \(start ?? 0) },
            events: {
              onReady: function (e) { e.target.playVideo(); },
              onError: function (e) { failed(e.data); }
            }
          });
        }
        </script>
        <script src="https://www.youtube.com/iframe_api" onerror="failed(0)"></script>
        </body></html>
        """
    }

    /// The 11-character video id from watch, youtu.be, live, embed and
    /// shorts links; nil for channel pages.
    static func videoID(from url: URL?) -> String? {
        guard let url, let host = url.host?.lowercased() else { return nil }
        var candidate: String?
        let parts = url.pathComponents.filter { $0 != "/" }
        if host.hasSuffix("youtu.be") {
            candidate = parts.first
        } else if host.hasSuffix("youtube.com") || host.hasSuffix("youtube-nocookie.com") {
            if let v = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "v" })?.value {
                candidate = v
            } else if parts.count >= 2, ["live", "embed", "shorts"].contains(parts[0]) {
                candidate = parts[1]
            }
        }
        guard let id = candidate, id.count == 11,
              id.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") })
        else { return nil }
        return id
    }
}
