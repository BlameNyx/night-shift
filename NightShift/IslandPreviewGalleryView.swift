import SwiftUI

struct IslandPreviewGalleryView: View {
    let hoodieColor: NyxHoodieColor
    let onSendToIsland: (NyxIslandState) -> Void
    @Environment(\.dismiss) private var dismiss

    private let bgColor = Color(red: 0.118, green: 0.094, blue: 0.220)   // #1e1838
    private let cardBlack = Color.black
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)  // #ffe37d
    private let darkPill = Color(red: 0.149, green: 0.133, blue: 0.227)  // #26223a

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    compactSection
                    expandedSection
                    lockScreenSection
                }
                .padding(20)
            }
            .background(bgColor.ignoresSafeArea())
            .navigationTitle("Island Look Gallery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .accessibilityLabel("Close island look gallery")
                }
            }
            .toolbarBackground(bgColor, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    // MARK: - Compact & Minimal (~24pt head-only)

    private var compactSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Compact & Minimal (~24 pt)")
                .font(.headline)
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)

            Text("Fine details (choker, eyebrows, drawstrings) drop at this size so her face stays crisp.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.68))

            HStack(spacing: 14) {
                // Compact Dynamic Island pill
                HStack(spacing: 10) {
                    NyxView(
                        expression: .vibing,
                        accessory: .headphones,
                        hoodieColor: hoodieColor,
                        detailLevel: .compact
                    )
                    .frame(width: 24, height: 24)
                    .clipShape(Circle())

                    Spacer(minLength: 36)

                    Text("03:12")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(goldPill)
                }
                .padding(.horizontal, 12)
                .frame(width: 170, height: 37)
                .background(cardBlack)
                .clipShape(Capsule())

                // Minimal Dynamic Island circle
                ZStack {
                    Circle()
                        .fill(cardBlack)
                        .frame(width: 37, height: 37)
                    NyxView(
                        expression: .sleepy,
                        accessory: .none,
                        hoodieColor: hoodieColor,
                        detailLevel: .compact
                    )
                    .frame(width: 22, height: 22)
                    .clipShape(Circle())
                }

                Spacer()
            }

            // Compact head row across all 6 states
            HStack(spacing: 10) {
                ForEach(NyxIslandState.allCases) { state in
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(cardBlack)
                                .frame(width: 34, height: 34)
                            NyxView(
                                expression: state.expression,
                                accessory: state.accessory,
                                hoodieColor: hoodieColor,
                                detailLevel: .compact
                            )
                            .frame(width: 24, height: 24)
                            .clipShape(Circle())
                        }
                        Text(state.displayName)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.white.opacity(0.65))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    // MARK: - Expanded Dynamic Island Cards

    private var expandedSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Expanded Island (look previews)")
                .font(.headline)
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)

            Text("Tap \"Show live\" on any card to put it on your real iPhone Dynamic Island & Lock Screen.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.68))

            ForEach(NyxIslandState.allCases) { state in
                expandedCard(for: state)
            }
        }
    }

    private func expandedCard(for state: NyxIslandState) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                NyxView(
                    expression: state.expression,
                    accessory: state.accessory,
                    hoodieColor: hoodieColor,
                    detailLevel: .medium
                )
                .frame(width: 58, height: 58)
                .background(Color(red: 0.16, green: 0.13, blue: 0.25))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(state.previewTitle)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                    Text(state.previewLine)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(2)
                }

                Spacer()

                Text(state.previewTrailing)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(goldPill)
            }

            // Look-preview buttons (matching mockup pills; actions arrive in Steps 3 & 7)
            HStack(spacing: 8) {
                ForEach(Array(state.previewButtonLabels.enumerated()), id: \.offset) { idx, label in
                    Text(label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(idx == 0 ? Color(red: 0.09, green: 0.07, blue: 0.14) : .white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(idx == 0 ? goldPill : darkPill)
                        .clipShape(Capsule())
                }
            }
            .accessibilityHidden(true)

            Button {
                onSendToIsland(state)
            } label: {
                Label("Show live in Dynamic Island", systemImage: "iphone.radiowaves.left.and.right")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(Color(red: 0.65, green: 0.56, blue: 0.95))
            .accessibilityLabel("Show \(state.displayName) preview live in Dynamic Island")
        }
        .padding(16)
        .background(cardBlack)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    // MARK: - Lock Screen Card (<= 160pt Apple limit)

    private var lockScreenSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Lock Screen Card (under 160 pt)")
                .font(.headline)
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: 14) {
                NyxView(
                    expression: .sleepy,
                    accessory: .none,
                    hoodieColor: hoodieColor,
                    detailLevel: .medium
                )
                .frame(width: 58, height: 58)
                .background(Color(red: 0.16, green: 0.13, blue: 0.25))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Night Shift")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                    Text("Sleepy and content")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                }

                Spacer()

                Text("··")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(goldPill)
            }
            .padding(16)
            .frame(maxHeight: 150)
            .background(Color(red: 0.075, green: 0.059, blue: 0.125))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }
}
