//
//  MusicAppApp.swift
//  MusicApp
//
//  Created by Nguyen Quang Vinh on 13/4/26.
//

import SwiftUI

@main
struct MusicAppApp: App {
    @Environment(\.scenePhase) private var scenePhase
    var body: some Scene {
        WindowGroup {
            ZStack {
                RootTabView()
                FloatingMiniPlayerView()
            }
            .onChange(of: scenePhase) { phase in
                switch phase {
                case .active:
                    // app active
                    break
                case .background:
                    // keep floating mini visible — nothing to do; audio should continue in background if capabilities enabled
                    break
                case .inactive:
                    break
                @unknown default:
                    break
                }
            }
        }
    }
}
