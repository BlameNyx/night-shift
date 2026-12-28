import SwiftUI

enum RoomPlaceholderFeature: String, Identifiable {
    case shelves
    case diary
    case chat

    var id: String { rawValue }

    var title: String {
        switch self {
        case .shelves: "Her Shelf"
        case .diary: "Nightly Diary"
        case .chat: "Talk to Nyx"
        }
    }

    var systemImage: String {
        switch self {
        case .shelves: "books.vertical.fill"
        case .diary: "book.closed.fill"
        case .chat: "bubble.left.and.text.bubble.right.fill"
        }
    }

    var headline: String {
        switch self {
        case .shelves: "Shelf finds arrive in Step 5"
        case .diary: "Nightly diary arrives in Step 5"
        case .chat: "Chat with Nyx arrives in Step 6"
        }
    }

    var detail: String {
        switch self {
        case .shelves:
            "She'll leave one find each night — 24 finds to start, matched to real things like music, prints, or late hours, plus rare surprises."
        case .diary:
            "Written privately on your iPhone from real events between 20:00 and 08:00. No AI service, and you can delete any page."
        case .chat:
            "Streaming conversation using your own API key stored only in this iPhone's Keychain, with editable \"Her notes\" and cost tracking."
        }
    }
}

struct MoonPhaseSheetView: View {
    let phase: MoonPhaseInfo
    let onWatchMoon: () -> Void
    @Environment(\.dismiss) private var dismiss

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)
    private let cardSurface = Color(red: 0.133, green: 0.110, blue: 0.239)
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color(red: 0.122, green: 0.137, blue: 0.278))
                    RealMoonPhaseView(phase: phase, diameter: 112)
                        .padding(28)
                }
                .frame(height: 190)

                VStack(spacing: 6) {
                    Text(phase.phaseName)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                    Text("\(phase.illuminationPercent)% illuminated • Day \(String(format: "%.1f", phase.ageDays)) of 29.5")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                    Text("Calculated on-device — no internet or location needed.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
                .multilineTextAlignment(.center)
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                Button {
                    onWatchMoon()
                    dismiss()
                } label: {
                    Label("Watch from the window", systemImage: "moon.stars.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(goldPill)
                        .clipShape(Capsule())
                }
                .accessibilityLabel("Walk Nyx to the window to watch the moon")

                Spacer()
            }
            .padding(20)
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle("Tonight's Moon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .toolbarBackground(panelNavy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}

struct RoomPlaceholderSheetView: View {
    let feature: RoomPlaceholderFeature
    @Environment(\.dismiss) private var dismiss

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)
    private let cardSurface = Color(red: 0.133, green: 0.110, blue: 0.239)
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Image(systemName: feature.systemImage)
                    .font(.system(size: 40))
                    .foregroundStyle(goldPill)
                    .padding(.top, 12)

                VStack(spacing: 8) {
                    Text(feature.headline)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                    Text(feature.detail)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                }
                .padding(18)
                .frame(maxWidth: .infinity)
                .background(cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                Text("Nothing is faked here — this opens for real once that step is built.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
                    .multilineTextAlignment(.center)

                Spacer()
            }
            .padding(20)
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle(feature.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .toolbarBackground(panelNavy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}
