import SwiftUI

struct OutfitsSheetView: View {
    @Binding var selectedOutfit: NyxOutfit
    @Binding var selectedHoodie: NyxHoodieColor
    let activeHoliday: NyxHoliday?
    @Bindable var roomController: RoomBehaviorController
    let onSelectOutfit: (NyxOutfit) -> Void
    let onSelectHoodie: (NyxHoodieColor) -> Void
    let onBirthdayChanged: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showLookPreview = false
    @State private var savedBirthday: MonthDay? = UserBirthdayStore.shared.birthday
    @State private var draftMonth: Int = UserBirthdayStore.shared.birthday?.month ?? 1
    @State private var draftDay: Int = UserBirthdayStore.shared.birthday?.day ?? 1
    @State private var birthdayFeedback: String?

    private let monthNames = Calendar.current.monthSymbols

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
                                RadialGradient(
                                    colors: [Color(red: 0.25, green: 0.19, blue: 0.44), Color(red: 0.09, green: 0.07, blue: 0.18)],
                                    center: .center,
                                    startRadius: 20,
                                    endRadius: 170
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
                        .frame(height: 230)
                        .padding(.vertical, 12)
                    }
                    .frame(maxWidth: .infinity)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )

                    // Active holiday banner
                    if let holiday = activeHoliday {
                        Button {
                            selectedOutfit = holiday.outfit
                            onSelectOutfit(holiday.outfit)
                            if roomController.accessory == .headphones {
                                roomController.accessory = .none
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "sparkles")
                                    .foregroundStyle(darkInk)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Today is \(holiday.displayName)!")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(darkInk)
                                    Text("Tap to wear \(holiday.outfit.displayName)")
                                        .font(.caption)
                                        .foregroundStyle(darkInk.opacity(0.8))
                                }
                                Spacer()
                                Image(systemName: "arrow.right.circle.fill")
                                    .foregroundStyle(darkInk)
                            }
                            .padding(13)
                            .background(goldPill)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    // 4 Everyday Outfits
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Everyday Outfits")
                            .font(.headline)
                            .foregroundStyle(.white)

                        ForEach(NyxOutfit.everydayOutfits) { outfit in
                            outfitRow(outfit, badge: nil)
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

                    // 5 Holiday Outfits
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Holiday Outfits")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text("Wearable anytime. Purim & Hanukkah use Foundation's Hebrew calendar automatically.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.65))

                        ForEach(NyxOutfit.holidayOutfits) { outfit in
                            let isToday = (activeHoliday?.outfit == outfit)
                            outfitRow(outfit, badge: isToday ? "Today" : nil)
                        }
                    }

                    // Local-only birthday picker (never hardcoded, never sent anywhere)
                    birthdayCard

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

    private func outfitRow(_ outfit: NyxOutfit, badge: String?) -> some View {
        let isSelected = selectedOutfit == outfit
        return Button {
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
                    HStack(spacing: 6) {
                        Text(outfit.displayName)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                        if let badge {
                            Text(badge)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(darkInk)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(goldPill)
                                .clipShape(Capsule())
                        }
                    }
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

    private var birthdayCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Your Birthday")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                if let savedBirthday {
                    Text(savedBirthday.formattedLabel)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(goldPill)
                }
            }

            Text("Saved only on this iPhone — never in code or GitHub.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))

            HStack(spacing: 12) {
                Picker("Month", selection: $draftMonth) {
                    ForEach(1...12, id: \.self) { m in
                        Text(monthNames[m - 1]).tag(m)
                    }
                }
                .pickerStyle(.menu)
                .tint(goldPill)
                .background(Color.black.opacity(0.24))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                Picker("Day", selection: $draftDay) {
                    ForEach(1...31, id: \.self) { d in
                        Text("\(d)").tag(d)
                    }
                }
                .pickerStyle(.menu)
                .tint(goldPill)
                .background(Color.black.opacity(0.24))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                Spacer()
            }

            HStack(spacing: 8) {
                Button {
                    if let md = MonthDay(month: draftMonth, day: draftDay) {
                        UserBirthdayStore.shared.birthday = md
                        savedBirthday = md
                        birthdayFeedback = "Saved \(md.formattedLabel) locally."
                        onBirthdayChanged()
                    } else {
                        birthdayFeedback = "That month doesn't have \(draftDay) days."
                    }
                } label: {
                    Text("Save Birthday")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(goldPill)
                        .clipShape(Capsule())
                }

                if savedBirthday != nil {
                    Button {
                        UserBirthdayStore.shared.birthday = nil
                        savedBirthday = nil
                        birthdayFeedback = "Birthday cleared."
                        onBirthdayChanged()
                    } label: {
                        Text("Clear")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }
            }

            if let birthdayFeedback {
                Text(birthdayFeedback)
                    .font(.caption2)
                    .foregroundStyle(goldPill)
            }
        }
        .padding(14)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
