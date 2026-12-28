import SwiftUI

struct NASControlSheetView: View {
    @Bindable var manager: LiveActivityPushManager
    @Environment(\.dismiss) private var dismiss

    @State private var urlDraft = NASBridgeConfigStore.shared.baseURLString
    @State private var secretDraft = ""
    @State private var hasSecret = NASKeychainStore.hasSecret
    @State private var actionFeedback: String?
    @State private var isBusy = false

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)   // #16122a
    private let cardSurface = Color(red: 0.133, green: 0.110, blue: 0.239) // #221c3d
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let violetPill = Color(red: 0.294, green: 0.235, blue: 0.502)  // #4b3c80
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    private var status: NASStatusSnapshot? { manager.nasStatus }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    connectionCard
                    roomMirrorCard
                    containersCard
                    printerCard
                }
                .padding(18)
            }
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle("NAS & Home Bridge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .toolbarBackground(panelNavy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .onAppear {
                urlDraft = NASBridgeConfigStore.shared.baseURLString
                hasSecret = NASKeychainStore.hasSecret
            }
        }
    }

    // MARK: - Connection

    private var connectionCard: some View {
        let isConnected = status?.isConnected == true
        let isConfigured = NASBridgeClient.shared.isConfigured

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Bridge Connection")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text(isConnected ? "Connected" : (isConfigured ? "Unreachable" : "Not configured"))
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(isConnected ? darkInk : .white.opacity(0.85))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(isConnected ? Color(red: 0.58, green: 0.92, blue: 0.72) : Color.white.opacity(0.14))
                    .clipShape(Capsule())
            }

            Text("HTTPS reverse-proxy URL and device secret stay only on this iPhone (secret in Keychain). The rest of Night Shift keeps working if the NAS is off.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.68))

            TextField("https://your-bridge-domain", text: $urlDraft)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .padding(11)
                .background(Color.black.opacity(0.28))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .accessibilityLabel("NAS bridge HTTPS URL")

            SecureField(hasSecret ? "Secret saved (paste to replace)" : "Paste BRIDGE_DEVICE_SECRET", text: $secretDraft)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(11)
                .background(Color.black.opacity(0.28))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .accessibilityLabel("NAS device secret")

            HStack(spacing: 8) {
                Button {
                    NASBridgeConfigStore.shared.baseURLString = urlDraft
                    if !secretDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        NASKeychainStore.saveSecret(secretDraft)
                        secretDraft = ""
                        hasSecret = NASKeychainStore.hasSecret
                    }
                    actionFeedback = "Saved locally."
                } label: {
                    Text("Save")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(violetPill)
                        .clipShape(Capsule())
                }

                Button {
                    Task { await testAndSync() }
                } label: {
                    Text(isBusy ? "Checking…" : "Test & Sync")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(goldPill)
                        .clipShape(Capsule())
                }
                .disabled(isBusy)

                if hasSecret {
                    Button {
                        NASKeychainStore.deleteSecret()
                        hasSecret = NASKeychainStore.hasSecret
                        actionFeedback = "Device secret removed from Keychain."
                    } label: {
                        Text("Clear Key")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white.opacity(0.8))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }
            }

            if let err = status?.lastErrorMessage, !isConnected {
                Text(err)
                    .font(.caption2)
                    .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.72))
            }
            if let actionFeedback {
                Text(actionFeedback)
                    .font(.caption2)
                    .foregroundStyle(goldPill)
            }
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Room Mirror (Lights, A/C, Spotify)

    private var roomMirrorCard: some View {
        let connected = status?.isConnected == true
        return VStack(alignment: .leading, spacing: 12) {
            Text("Room Mirror & Controls")
                .font(.headline)
                .foregroundStyle(.white)

            Text("Her lights, music, and A/C mirror your real room when Home Assistant is connected.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))

            // Lights
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Lights")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(lightsSummary(connected: connected))
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.66))
                }
                Spacer()
                Button("Toggle") {
                    Task { await runAction(.toggleLights) }
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(connected ? darkInk : .white.opacity(0.4))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(connected ? goldPill : Color.white.opacity(0.1))
                .clipShape(Capsule())
                .disabled(!connected || isBusy)
            }

            Divider().overlay(Color.white.opacity(0.1))

            // A/C
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("A/C")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(acSummary(connected: connected))
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.66))
                }
                Spacer()
                Button("Toggle") {
                    Task { await runAction(.toggleAC) }
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(connected ? darkInk : .white.opacity(0.4))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(connected ? goldPill : Color.white.opacity(0.1))
                .clipShape(Capsule())
                .disabled(!connected || isBusy)
            }

            Divider().overlay(Color.white.opacity(0.1))

            // Spotify
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Spotify")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(musicSummary(connected: connected))
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.66))
                        .lineLimit(2)
                }
                Spacer()
                Button("Next song") {
                    Task { await runAction(.nextSong) }
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(connected ? darkInk : .white.opacity(0.4))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(connected ? goldPill : Color.white.opacity(0.1))
                .clipShape(Capsule())
                .disabled(!connected || isBusy)
            }
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Containers

    private var containersCard: some View {
        let containers = status?.containers ?? []
        return VStack(alignment: .leading, spacing: 10) {
            Text("NAS Containers")
                .font(.headline)
                .foregroundStyle(.white)

            if status?.isConnected != true {
                Text("NAS not connected.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            } else if containers.isEmpty {
                Text("No containers listed in ALLOWED_CONTAINERS.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            } else {
                ForEach(containers) { item in
                    HStack {
                        Circle()
                            .fill(item.isHealthy ? Color(red: 0.58, green: 0.92, blue: 0.72) : Color(red: 1.0, green: 0.45, blue: 0.45))
                            .frame(width: 8, height: 8)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text(item.detail)
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.65))
                        }
                        Spacer()
                        Button("Restart") {
                            Task { await runAction(.restartContainer(item.name)) }
                        }
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(violetPill)
                        .clipShape(Capsule())
                        .disabled(isBusy)
                    }
                }
            }
        }
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Printer (honest disconnected state until H3C arrives)

    private var printerCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("3D Printer")
                .font(.headline)
                .foregroundStyle(.white)
            Text("No printer connected")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.82))
            Text("Ready to connect when your H3C arrives.")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Helpers

    private func lightsSummary(connected: Bool) -> String {
        guard connected else { return "NAS not connected" }
        guard let lights = status?.lights, lights.configured else { return "Lights not configured" }
        if !lights.isOn { return "Off" }
        if let pct = lights.brightnessPercent { return "On • \(pct)%" }
        return "On"
    }

    private func acSummary(connected: Bool) -> String {
        guard connected else { return "NAS not connected" }
        guard let ac = status?.ac else { return "A/C not configured" }
        if let current = ac.currentTemp, ac.configured {
            return "\(ac.shortLabel) • Room \(Int(current.rounded()))°"
        }
        return ac.shortLabel
    }

    private func musicSummary(connected: Bool) -> String {
        guard connected else { return "NAS not connected" }
        if status?.isPlayingMusic == true {
            let title = status?.nowPlayingTitle ?? "Playing"
            if let artist = status?.nowPlayingArtist, !artist.isEmpty {
                return "\(title) — \(artist)"
            }
            return title
        }
        return "Nothing playing"
    }

    private func testAndSync() async {
        isBusy = true
        defer { isBusy = false }
        NASBridgeConfigStore.shared.baseURLString = urlDraft
        if !secretDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            NASKeychainStore.saveSecret(secretDraft)
            secretDraft = ""
            hasSecret = NASKeychainStore.hasSecret
        }
        await manager.syncTokensToNASIfConfigured()
        let fresh = await manager.refreshNASStatus()
        if fresh?.isConnected == true {
            actionFeedback = "Connected and tokens synced."
        } else {
            actionFeedback = fresh?.lastErrorMessage ?? "Could not reach NAS bridge."
        }
    }

    private func runAction(_ action: NyxNASAction) async {
        isBusy = true
        defer { isBusy = false }
        do {
            let msg = try await NASBridgeClient.shared.performAction(action)
            actionFeedback = msg
            try? await Task.sleep(for: .milliseconds(450))
            _ = await manager.refreshNASStatus()
        } catch {
            actionFeedback = error.localizedDescription
        }
    }
}
