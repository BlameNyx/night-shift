import SwiftUI

struct OutfitsSheetView: View {
    @Binding var selectedOutfit: NyxOutfit
    @Binding var selectedHoodie: NyxHoodieColor
    @Bindable var roomController: RoomBehaviorController
    let onSelectOutfit: (NyxOutfit) -> Void
    let onSelectHoodie: (NyxHoodieColor) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showLookPreview = false

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)   // #16122a
    private let cardSurface = Color(red: 0.133, green: 0.110, blue: 0.239) // #221c3d
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let violetPill = Color(red: 0.294, green: 0.235, blue: 0.502)  // #4b3c80
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Live full-body preview stage
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.20, green: 0.16, blue: 0.36), Color(red: 0.10, green: 0.08, blue: 0.20)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        NyxView(
                            expression: roomController.expression,
                            accessory: roomController.accessory,
                            outfit: selectedOutfit,
                            hoodieColor: selectedHoodie,
                            detailLevel: .fullBody,
                            pose: roomController.pose == .walking ? .standing : roomController.pose,
                            isBlinking: roomController.isBlinking
                        )
                        .frame(height: 210)
                        .padding(.vertical, 12)
                    }
                    .frame(maxWidth: .infinity)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )

                    // 4 Outfits
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Outfits")
                            .font(.headline)
                            .foregroundStyle(.white)

                        ForEach(NyxOutfit.allCases) { outfit in
                            let isSelected = selectedOutfit == outfit
                            Button {
                                let previous = selectedOutfit
                                selectedOutfit = outfit
                                onSelectOutfit(outfit)
                                if outfit == .bandShirt {
                                    roomController.accessory = .headphones
                                } else if previous == .bandShirt && roomController.accessory == .headphones {
                                    roomController.accessory = .none
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(outfit.displayName)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(.white)
                                        Text(outfit.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.white.opacity(0.68))
                                    }
                                    Spacer()
                                    if isSelected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(goldPill)
                                            .font(.title3)
                                    }
                                }
                                .padding(14)
                                .background(isSelected ? violetPill : cardSurface)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(isSelected ? goldPill.opacity(0.7) : Color.clear, lineWidth: 1.5)
                                )
                            }
                            .accessibilityLabel("Outfit: \(outfit.displayName)")
                        }
                    }

                    // Hoodie color swatches
                    if selectedOutfit == .hoodie {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Hoodie Color")
                                .font(.headline)
                                .foregroundStyle(.white)

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                ForEach(NyxHoodieColor.allCases) { color in
                                    let isSelected = selectedHoodie == color
                                    Button {
                                        selectedHoodie = color
                                        onSelectHoodie(color)
                                    } label: {
                                        HStack(spacing: 8) {
                                            Circle()
                                                .fill(color.hoodColor)
                                                .frame(width: 22, height: 22)
                                                .overlay(
                                                    Circle().stroke(isSelected ? goldPill : .white.opacity(0.28), lineWidth: isSelected ? 2 : 1)
                                                )
                                            Text(color.displayName)
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(.white)
                                            Spacer()
                                        }
                                        .padding(11)
                                        .background(isSelected ? violetPill : cardSurface)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    }
                                    .accessibilityLabel("Hoodie color: \(color.displayName)")
                                }
                            }
                        }
                    }

                    // Collapsible pose & expression preview (keeps room clean without a tab bar)
                    DisclosureGroup(isExpanded: $showLookPreview) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Pose")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.75))
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(NyxPose.allCases) { pose in
                                        let isSelected = roomController.pose == pose
                                        Button {
                                            roomController.applyManualSelection(
                                                pose: pose,
                                                expression: pose == .sleeping ? .asleep : (pose == .reading ? .focused : roomController.expression),
                                                accessory: roomController.accessory,
                                                reduceMotion: reduceMotion
                                            )
                                        } label: {
                                            Text(pose.displayName)
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(isSelected ? darkInk : .white.opacity(0.9))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 8)
                                                .background(isSelected ? Color(red: 0.725, green: 0.659, blue: 1.0) : Color.white.opacity(0.09))
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                            }

                            Text("Expression")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.75))
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(NyxExpression.allCases) { expr in
                                        let isSelected = roomController.expression == expr
                                        Button {
                                            roomController.applyManualSelection(
                                                pose: roomController.pose,
                                                expression: expr,
                                                accessory: roomController.accessory,
                                                reduceMotion: reduceMotion
                                            )
                                        } label: {
                                            Text(expr.displayName)
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(isSelected ? darkInk : .white.opacity(0.9))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 8)
                                                .background(isSelected ? goldPill : Color.white.opacity(0.09))
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.top, 10)
                    } label: {
                        Text("Pose & Expression Preview")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .tint(goldPill)
                    .padding(14)
                    .background(cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .padding(18)
            }
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle("Outfits")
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
