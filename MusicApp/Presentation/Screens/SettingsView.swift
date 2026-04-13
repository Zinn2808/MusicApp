import SwiftUI

struct SettingsView: View {
    @StateObject var vm = SettingsViewModel()

    var body: some View {
        NavigationStack {
            Form {
                Toggle("Auto download on Wi-Fi only", isOn: $vm.downloadOnWiFiOnly)
                Toggle("Auto-delete played episodes", isOn: $vm.autoDelete)
                Button("Clear Cache") { vm.clearCache() }
            }
            .navigationTitle("Settings")
        }
    }
}
