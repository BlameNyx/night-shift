import SwiftUI

struct RoomDecorSheetView: View {
    @Binding var decor: RoomDecorState
    let onEditLayout: () -> Void
    let onResetLayout: () -> Void
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)
    private let cardSurface = Color(red: 0.133, green: 0.110, blue: 0.239)
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)
    private let violetPill = Color(red: 0.294, green: 0.235, blue: 0.502)
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Move furniture & shelf finds CTA
                    VStack(alignment: .leading, spacing: 10) {
                        Button {
                            dismiss()
                            onEditLayout()
                        } label: {
                            Label("Move Furniture & Shelf Finds", systemImage: "arrow.up.and.down.and.arrow.left.and.right")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(darkInk)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(goldPill)
                                .clipShape(Capsule())
                        }
                        Text("Drag furniture and any shelf finds placed in Her Room. Layout saves automatically on your iPhone.")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.65))
                    }
                    .padding(14)
                    .background(cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    // Wall Color
                    sectionCard("Wall Color") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(RoomWallTint.allCases) { tint in
                                    let selected = decor.wallTint == tint
                                    Button {
                                        decor.wallTint = tint
                                        onSave()
                                    } label: {
                                        VStack(spacing: 5) {
                                            Circle()
                                                .fill(tint.swatchColor)
                                                .frame(width: 34, height: 34)
                                                .overlay(Circle().stroke(selected ? goldPill : .white.opacity(0.25), lineWidth: selected ? 2.5 : 1))
                                            Text(tint.displayName)
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(.white.opacity(selected ? 1.0 : 0.72))
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Rug Style
                    chipSection("Rug", items: RoomRugStyle.allCases, selected: decor.rugStyle, label: \.displayName) {
                        decor.rugStyle = $0
                        onSave()
                    }

                    // Room Lights
                    chipSection("Lights & Garland", items: RoomLightStyle.allCases, selected: decor.lightStyle, label: \.displayName) {
                        decor.lightStyle = $0
                        onSave()
                    }

                    // Poster
                    chipSection("Wall Poster", items: RoomPosterStyle.allCases, selected: decor.posterStyle, label: \.displayName) {
                        decor.posterStyle = $0
                        if $0 != .none { decor.setFurnitureVisible(.posterFrame, isVisible: true) }
                        onSave()
                    }

                    // Furniture & Black Cat toggles
                    sectionCard("Furniture & Cat") {
                        VStack(spacing: 10) {
                            Toggle("Black Cat (sleeps everywhere, ignores you)", isOn: Binding(
                                get: { decor.isBlackCatEnabled },
                                set: { decor.isBlackCatEnabled = $0; onSave() }
                            ))
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .tint(goldPill)

                            Divider().overlay(Color.white.opacity(0.10))

                            ForEach(RoomFurnitureKind.allCases) { kind in
                                let isOn = decor.furniture.first(where: { $0.kind == kind })?.isVisible ?? true
                                Toggle(kind.displayName, isOn: Binding(
                                    get: { isOn },
                                    set: { decor.setFurnitureVisible(kind, isVisible: $0); onSave() }
                                ))
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.9))
                                .tint(Color(red: 0.65, green: 0.56, blue: 0.95))
                            }
                        }
                    }

                    Button {
                        onResetLayout()
                    } label: {
                        Text("Reset Furniture & Placed Finds")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white.opacity(0.82))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(violetPill.opacity(0.55))
                            .clipShape(Capsule())
                    }
                }
                .padding(18)
            }
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle("Decorate Room")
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

    private func sectionCard<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func chipSection<T: Identifiable & Equatable>(
        _ title: String,
        items: [T],
        selected: T,
        label: KeyPath<T, String>,
        onPick: @escaping (T) -> Void
    ) -> some View {
        sectionCard(title) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(items) { item in
                        let isSel = item == selected
                        Button { onPick(item) } label: {
                            Text(item[keyPath: label])
                                .font(.caption.weight(.bold))
                                .foregroundStyle(isSel ? darkInk : .white.opacity(0.88))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(isSel ? goldPill : Color.white.opacity(0.10))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
