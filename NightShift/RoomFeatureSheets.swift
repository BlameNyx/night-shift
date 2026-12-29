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
    @Bindable var weatherController: RoomWeatherController
    let onWatchMoon: () -> Void
    let onStepOutToBalcony: () -> Void
    @Environment(\.dismiss) private var dismiss

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)
    private let cardSurface = Color(red: 0.133, green: 0.110, blue: 0.239)
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)
    private let violetPill = Color(red: 0.294, green: 0.235, blue: 0.502)
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color(red: 0.122, green: 0.137, blue: 0.278))
                        RealMoonPhaseView(phase: phase, diameter: 108)
                            .padding(24)
                    }
                    .frame(height: 176)

                    VStack(spacing: 6) {
                        Text(phase.phaseName)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                        Text("\(phase.illuminationPercent)% illuminated • Day \(String(format: "%.1f", phase.ageDays)) of 29.5")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                        Text("Moon phase is calculated on-device — no internet or location needed.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.55))
                    }
                    .multilineTextAlignment(.center)
                    .padding(14)
                    .frame(maxWidth: .infinity)
                    .background(cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    // Real Weather via WeatherKit (opt-in, rough location only, required Apple attribution)
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("Real Weather in Window", isOn: $weatherController.isEnabled)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .tint(goldPill)

                        Text("Uses approximate city-level location only while enabled. Coordinates are never saved or logged.")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.62))

                        HStack(spacing: 8) {
                            if let snap = weatherController.snapshot {
                                Image(systemName: snap.symbolName)
                                    .foregroundStyle(goldPill)
                                Text("\(snap.conditionDescription) • \(snap.tempText)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                            } else {
                                Text(weatherController.statusMessage)
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.78))
                            }
                            Spacer()
                            if weatherController.isLoading {
                                ProgressView().tint(goldPill)
                            }
                        }

                        if let legal = weatherController.snapshot?.legalPageURL {
                            Link(destination: legal) {
                                HStack(spacing: 4) {
                                    Image(systemName: "applelogo")
                                    Text("Weather")
                                    Text("• Legal Attribution")
                                        .foregroundStyle(.white.opacity(0.58))
                                }
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.82))
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    HStack(spacing: 10) {
                        Button {
                            onWatchMoon()
                            dismiss()
                        } label: {
                            Label("Watch Window", systemImage: "moon.stars.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(violetPill)
                                .clipShape(Capsule())
                        }
                        .accessibilityLabel("Walk Nyx to the window to watch the moon")

                        Button {
                            dismiss()
                            onStepOutToBalcony()
                        } label: {
                            Label("Balcony", systemImage: "sparkles")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(darkInk)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(goldPill)
                                .clipShape(Capsule())
                        }
                        .accessibilityLabel("Step out onto the starlit balcony")
                    }
                }
                .padding(20)
            }
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle("Window & Sky")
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
