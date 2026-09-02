import SwiftUI

struct MediaControlView: View {
    @StateObject private var mediaManager = MediaManager.shared
    @StateObject private var themeManager = ThemeManager.shared

    var body: some View {
        ZStack {
            GlassTheme.backgroundGradient(isDark: themeManager.isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    headerSection

                    if mediaManager.authorizationStatus != .authorized {
                        permissionSection
                    } else if mediaManager.isMediaAvailable, let track = mediaManager.currentTrack {
                        nowPlayingSection(track: track)
                    } else {
                        noMediaSection
                    }

                    // Information Section
                    informationSection

                    Spacer(minLength: 40)
                }
                .padding()
            }
        }
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "music.note")
                .font(.system(size: 60))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.purple, .pink],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text("Now Playing")
                .font(.title.bold())
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

            Text("Sync Apple Music status and controls to your watch")
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 20)
    }

    // MARK: - Now Playing Section

    private func nowPlayingSection(track: MediaManager.MediaTrack) -> some View {
        VStack(spacing: 20) {
            // Album Art
            if let artData = track.albumArt, let uiImage = UIImage(data: artData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 250, height: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(.ultraThinMaterial)
                        .frame(width: 250, height: 250)

                    Image(systemName: "music.note")
                        .font(.system(size: 80))
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                }
                .shadow(color: .black.opacity(0.2), radius: 15, x: 0, y: 8)
            }

            // Track Info
            VStack(spacing: 8) {
                Text(track.title)
                    .font(.title2.bold())
                    .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)

                Text(track.displayArtist)
                    .font(.headline)
                    .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    .lineLimit(1)

                if let album = track.album {
                    Text(album)
                        .font(.subheadline)
                        .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal)

            // Progress Bar
            if let duration = track.duration, duration > 0 {
                let elapsed = track.elapsedTime
                VStack(spacing: 8) {
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            // Background
                            RoundedRectangle(cornerRadius: 4)
                                .fill(.ultraThinMaterial)
                                .frame(height: 6)

                            // Progress
                            RoundedRectangle(cornerRadius: 4)
                                .fill(
                                    LinearGradient(
                                        colors: [.purple, .pink],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geometry.size.width * min(1, max(0, CGFloat(elapsed / duration))), height: 6)
                        }
                    }
                    .frame(height: 6)

                    HStack {
                        Text(formatTime(elapsed))
                            .font(.caption)
                            .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

                        Spacer()

                        Text(formatTime(duration))
                            .font(.caption)
                            .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                    }
                }
                .padding(.horizontal)
            }

            HStack(spacing: 28) {
                Button { mediaManager.handlePlaybackCommandFromWatch(command: "previous") } label: {
                    Image(systemName: "backward.fill")
                }
                Button {
                    mediaManager.handlePlaybackCommandFromWatch(command: track.isPlaying ? "pause" : "play")
                } label: {
                    Image(systemName: track.isPlaying ? "pause.fill" : "play.fill")
                }
                Button { mediaManager.handlePlaybackCommandFromWatch(command: "next") } label: {
                    Image(systemName: "forward.fill")
                }
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(8)
    }

    private var permissionSection: some View {
        VStack(spacing: 16) {
            Image(systemName: "music.note.list")
                .font(.system(size: 46))
                .foregroundColor(.pink)
            Text("Apple Music Access")
                .font(.headline)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
            Text("Allow access to show the current Apple Music track and control it from the watch.")
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                .multilineTextAlignment(.center)
            Button("Allow Apple Music") {
                Task { await mediaManager.requestAuthorization() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
        .background(.ultraThinMaterial)
        .cornerRadius(8)
    }

    // MARK: - No Media Section

    private var noMediaSection: some View {
        VStack(spacing: 16) {
            Image(systemName: "music.note.list")
                .font(.system(size: 50))
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))

            Text("No Media Playing")
                .font(.headline)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

            Text("Start a song in Apple Music to sync it to your watch")
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .padding(40)
        .background(.ultraThinMaterial)
        .cornerRadius(8)
    }

    // MARK: - Information Section

    private var informationSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Status")
                .font(.headline)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 12) {
                statusRow(
                    icon: "music.note.list",
                    title: "Apple Music",
                    value: mediaManager.authorizationStatus == .authorized ? "Allowed" : "Permission Needed",
                    color: mediaManager.authorizationStatus == .authorized ? .green : .orange
                )

                statusRow(
                    icon: "waveform",
                    title: "Media Status",
                    value: mediaManager.isMediaAvailable ? "Available" : "Not Available",
                    color: mediaManager.isMediaAvailable ? .green : .gray
                )

                statusRow(
                    icon: mediaManager.isPlaying ? "play.circle.fill" : "pause.circle.fill",
                    title: "Playback",
                    value: mediaManager.isPlaying ? "Playing" : "Paused",
                    color: mediaManager.isPlaying ? .green : .orange
                )

                statusRow(
                    icon: "applewatch",
                    title: "Watch Sync",
                    value: BluetoothManager.shared.hasActiveConnection ? "Available" : "Not Connected",
                    color: BluetoothManager.shared.hasActiveConnection ? .blue : .gray
                )
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(8)
    }

    private func statusRow(icon: String, title: String, value: String, color: Color) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
                .frame(width: 32)

            Text(title)
                .font(.body)
                .foregroundColor(GlassTheme.textPrimary(isDark: themeManager.isDarkMode))

            Spacer()

            Text(value)
                .font(.subheadline)
                .foregroundColor(GlassTheme.textSecondary(isDark: themeManager.isDarkMode))
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Helper Methods

    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

#Preview {
    MediaControlView()
}
