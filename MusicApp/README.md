# PodcastPlayer (MVP)

Minimal SwiftUI Podcast & Audio Streaming MVP.

Features:
- Parse RSS feeds
- Stream episodes with AVPlayer
- Download episodes locally
- Background playback, lock-screen controls

Run:
Open in Xcode 15+, build and run on a device or simulator. Enable Background Modes -> Audio in Capabilities for full testing.

Limitations:
- Uses file-based JSON persistence (Application Support)
- Background downloads are simplified (foreground URLSession)
- This is an MVP scaffold; more edge cases should be hardened for production.
