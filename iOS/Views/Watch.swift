import SwiftUI
import AVKit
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

/// Plays a game inline at the top of its page:
/// - a direct HLS stream in AVPlayer (AirPlay and Picture in Picture built in);
/// - a YouTube broadcast in YouTube's official embedded player, which also
///   AirPlays;
/// - anything else (a channel page with no single video) opens in YouTube.
struct WatchView: View {
    let game: Game
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let hls = game.hlsURL {
            InlinePlayer(url: hls)
        } else if let id = YouTubeEmbed.videoID(from: game.videoURL) {
            YouTubeEmbed(videoID: id)
        } else {
            handoff
        }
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

/// YouTube's official embedded player in a web view, with inline playback
/// and AirPlay allowed.
struct YouTubeEmbed: UIViewRepresentable {
    let videoID: String

    func makeUIView(context: Context) -> WKWebView {
        PhoneAudio.useForVideo()
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.isScrollEnabled = false
        // An https origin gives the embed the referrer YouTube requires.
        web.loadHTMLString(Self.page(videoID), baseURL: URL(string: "https://homestandlive.com"))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    static func dismantleUIView(_ web: WKWebView, coordinator: ()) {
        web.loadHTMLString("", baseURL: nil)   // stop playback when leaving
    }

    static func page(_ id: String) -> String {
        """
        <!doctype html><html><head>
        <meta name="viewport" content="width=device-width,initial-scale=1">
        <style>html,body{margin:0;height:100%;background:#000}
        iframe{position:absolute;inset:0;width:100%;height:100%;border:0}</style>
        </head><body>
        <iframe src="https://www.youtube.com/embed/\(id)?playsinline=1&autoplay=1&rel=0"
          allow="autoplay; encrypted-media; picture-in-picture; fullscreen"
          referrerpolicy="strict-origin-when-cross-origin" allowfullscreen></iframe>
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
