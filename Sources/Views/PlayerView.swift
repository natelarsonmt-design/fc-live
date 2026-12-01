import SwiftUI
import AVKit
import UIKit

/// Playback: native AVPlayer for direct HLS streams; for school YouTube
/// streams (the common case on fcsports.org), hands off to the YouTube app
/// on Apple TV, with an on-screen explainer as fallback.
struct PlayerView: View {
    let game: Game
    @Environment(\.dismiss) private var dismiss
    @State private var handoffFailed = false

    var body: some View {
        Group {
            if let hls = game.hlsURL {
                NativePlayer(url: hls)
                    .ignoresSafeArea()
            } else {
                handoffScreen
            }
        }
        .background(Color.black.ignoresSafeArea())
    }

    // MARK: YouTube handoff

    private var handoffScreen: some View {
        VStack(spacing: 30) {
            HStack(spacing: 40) {
                SchoolBadge(school: game.away.school, size: 110)
                Text("@")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(.white.opacity(0.5))
                SchoolBadge(school: game.home.school, size: 110)
            }

            Text(game.longTitle)
                .font(.system(size: 40, weight: .heavy))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            if game.status == .live { LiveBadge() }

            Text(handoffFailed
                 ? "Open the YouTube app on this Apple TV and search “\(game.home.school.name) athletics” to find this stream."
                 : "This game streams on \(game.home.school.name)'s channel. We'll open it in the YouTube app.")
                .font(.system(size: 24))
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 900)

            HStack(spacing: 24) {
                if !handoffFailed, game.videoURL != nil {
                    Button {
                        openInYouTube()
                    } label: {
                        Label("Open in YouTube", systemImage: "play.rectangle.fill")
                            .font(.system(size: 26, weight: .bold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(FCTheme.live)
                }
                Button("Back") { dismiss() }
                    .font(.system(size: 24, weight: .semibold))
            }
            .focusSection()
        }
        .padding(60)
    }

    private func openInYouTube() {
        guard let url = game.videoURL else { return }
        UIApplication.shared.open(url, options: [:]) { success in
            if !success {
                handoffFailed = true
            }
        }
    }
}

/// Thin AVPlayer wrapper for direct HLS URLs.
struct NativePlayer: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        let player = AVPlayer(url: url)
        controller.player = player
        player.play()
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {}
}
