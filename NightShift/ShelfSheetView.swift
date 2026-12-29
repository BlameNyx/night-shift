import SwiftUI

struct ShelfSheetView: View {
    let collectedFinds: [CollectedShelfFind]
    let cyanVisit: CyanVisitSnapshot
    let placedFindIDs: Set<String>
    let onPlaceFindInRoom: (String) -> Void
    let onRemoveFindFromRoom: (String) -> Void
    let onInviteCyan: () -> Void
    let onEndCyanVisit: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var selectedEntry: (find: ShelfFind, collected: CollectedShelfFind)?

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)   // #16122a
    private let cardSurface = Color(red: 0.133, green: 0.110, blue: 0.239) // #221c3d
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    private var collectedByID: [String: CollectedShelfFind] {
        var dict: [String: CollectedShelfFind] = [:]
        for item in collectedFinds {
            dict[item.findID] = item
        }
        return dict
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("\(collectedFinds.count) / \(ShelfFindsCatalog.allFinds.count) finds")
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "sparkles")
                                .foregroundStyle(goldPill)
                        }
                        Text("One find a night, shaped by what really happened between 20:00 and 08:00 — plus rare surprises and Cyan's weekly gifts.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.68))
                    }
                    .padding(14)
                    .background(cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    // Cyan weekly pretend visit card (100% local, zero network)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Cyan Visits")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white)
                            Spacer()
                            Text(cyanVisit.isVisiting ? "In the room" : "Away")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(cyanVisit.isVisiting ? Color(red: 0.04, green: 0.14, blue: 0.20) : .white.opacity(0.8))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(cyanVisit.isVisiting ? Color(red: 0.45, green: 0.95, blue: 1.0) : Color.white.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        Text("100% local pretend visit — nothing leaves your iPhone. Tap Cyan on the rug when she visits to unwrap a gift.")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.66))
                        HStack(spacing: 8) {
                            if cyanVisit.isVisiting {
                                Button(action: onEndCyanVisit) {
                                    Text("Wave Goodbye")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .background(Color.white.opacity(0.14))
                                        .clipShape(Capsule())
                                }
                            } else {
                                Button(action: onInviteCyan) {
                                    Text("Invite Cyan Over")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(Color(red: 0.04, green: 0.14, blue: 0.20))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .background(Color(red: 0.45, green: 0.95, blue: 1.0))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(ShelfFindsCatalog.allFinds) { find in
                            if let collected = collectedByID[find.id] {
                                Button {
                                    selectedEntry = (find, collected)
                                } label: {
                                    VStack(spacing: 8) {
                                        ZStack {
                                            Circle()
                                                .fill(find.accentColor.opacity(0.20))
                                                .frame(width: 44, height: 44)
                                            Image(systemName: find.symbolName)
                                                .font(.system(size: 20, weight: .semibold))
                                                .foregroundStyle(find.accentColor)
                                        }
                                        Text(find.name)
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(.white)
                                            .multilineTextAlignment(.center)
                                            .lineLimit(2)
                                        Text(shortDate(collected.nightKey))
                                            .font(.system(size: 9))
                                            .foregroundStyle(goldPill.opacity(0.88))
                                        if placedFindIDs.contains(find.id) {
                                            Text("In room")
                                                .font(.system(size: 8, weight: .bold))
                                                .foregroundStyle(Color(red: 0.04, green: 0.14, blue: 0.20))
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1.5)
                                                .background(Color(red: 0.45, green: 0.95, blue: 1.0))
                                                .clipShape(Capsule())
                                        }
                                    }
                                    .padding(.vertical, 12)
                                    .padding(.horizontal, 6)
                                    .frame(maxWidth: .infinity, minHeight: 112)
                                    .background(cardSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(find.accentColor.opacity(0.45), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("\(find.name), found on \(NightJournalStore.formatNightLabel(nightKey: collected.nightKey))")
                            } else {
                                VStack(spacing: 8) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.white.opacity(0.05))
                                            .frame(width: 44, height: 44)
                                        Text("?")
                                            .font(.title3.weight(.bold))
                                            .foregroundStyle(.white.opacity(0.24))
                                    }
                                    Text("Undiscovered")
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.32))
                                    Text(find.category.displayName)
                                        .font(.system(size: 8.5))
                                        .foregroundStyle(.white.opacity(0.22))
                                }
                                .padding(.vertical, 12)
                                .padding(.horizontal, 6)
                                .frame(maxWidth: .infinity, minHeight: 112)
                                .background(Color.white.opacity(0.04))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .accessibilityLabel("Undiscovered \(find.category.displayName) find")
                            }
                        }
                    }
                }
                .padding(18)
            }
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle("Her Shelf")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .toolbarBackground(panelNavy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .sheet(isPresented: Binding(
                get: { selectedEntry != nil },
                set: { if !$0 { selectedEntry = nil } }
            )) {
                if let entry = selectedEntry {
                    findDetailSheet(find: entry.find, collected: entry.collected)
                        .presentationDetents([.medium])
                        .presentationDragIndicator(.visible)
                }
            }
        }
    }

    private func findDetailSheet(find: ShelfFind, collected: CollectedShelfFind) -> some View {
        NavigationStack {
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(find.accentColor.opacity(0.22))
                        .frame(width: 84, height: 84)
                    Image(systemName: find.symbolName)
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(find.accentColor)
                }
                .padding(.top, 10)

                VStack(spacing: 6) {
                    Text(find.name)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                    Text(find.category.displayName)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color(red: 0.09, green: 0.07, blue: 0.145))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(find.accentColor)
                        .clipShape(Capsule())
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("\"\(find.story)\"")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.92))
                    Divider().overlay(Color.white.opacity(0.12))
                    Text(NightJournalStore.formatNightLabel(nightKey: collected.nightKey))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(goldPill)
                    Text(collected.reasonSummary)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.68))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                Button {
                    if placedFindIDs.contains(find.id) {
                        onRemoveFindFromRoom(find.id)
                    } else {
                        onPlaceFindInRoom(find.id)
                    }
                    selectedEntry = nil
                } label: {
                    Label(
                        placedFindIDs.contains(find.id) ? "Remove from Room" : "Place in Room",
                        systemImage: placedFindIDs.contains(find.id) ? "minus.circle.fill" : "plus.circle.fill"
                    )
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color(red: 0.09, green: 0.07, blue: 0.145))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(placedFindIDs.contains(find.id) ? Color.white.opacity(0.75) : goldPill)
                    .clipShape(Capsule())
                }

                Spacer()
            }
            .padding(20)
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle("Shelf Find")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { selectedEntry = nil }
                }
            }
            .toolbarBackground(panelNavy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private func shortDate(_ nightKey: String) -> String {
        let parts = nightKey.split(separator: "-")
        guard parts.count == 3 else { return nightKey }
        return "\(parts[1])/\(parts[2])"
    }
}
