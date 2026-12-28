import SwiftUI

struct ContentView: View {
    @State private var manager = LiveActivityPushManager()
    @State private var selectedPose: NyxPose = .standing
    @State private var selectedExpression: NyxExpression = .sleepy
    @State private var selectedAccessory: NyxAccessory = .none
    @State private var selectedHoodie: NyxHoodieColor = .gothicBlack
    @State private var selectedIslandState: NyxIslandState = .idle
    @State private var showIslandGallery = false

    private let panelNavy = Color(red: 0.114, green: 0.094, blue: 0.239)   // #1d183d
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let violetPill = Color(red: 0.294, green: 0.235, blue: 0.502)  // #4b3c80
    private let chipIdle = Color.white.opacity(0.09)
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    var body: some View {
        VStack(spacing: 0) {
            // Walkable night room with full-body Nyx
            RoomSceneView(
                expression: selectedExpression,
                accessory: selectedAccessory,
                hoodieColor: selectedHoodie,
                pose: $selectedPose
            )
            .ignoresSafeArea(edges: .top)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Compact bottom look-review panel
            controlPanel
        }
        .background(panelNavy.ignoresSafeArea())
        .sheet(isPresented: $showIslandGallery) {
            IslandPreviewGalleryView(hoodieColor: selectedHoodie) { state in
                applyIslandState(state)
                manager.startOrUpdatePreview(state: state, hoodieColor: selectedHoodie)
            }
        }
        .task {
            manager.startObserving()
        }
    }

    private var controlPanel: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text("Step 2 · Nyx Look Review")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)

                Spacer()

                if manager.activeActivityID != nil {
                    Button("Clear Island") {
                        manager.endAllActivities()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(goldPill)
                    .accessibilityLabel("End Dynamic Island preview")
                }
            }

            // Pose chips (full-body activities)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(NyxPose.allCases) { pose in
                        let isSelected = selectedPose == pose
                        Button {
                            selectedPose = pose
                            if pose == .sleeping {
                                selectedExpression = .asleep
                            } else if pose == .reading {
                                selectedExpression = .focused
                            }
                        } label: {
                            Text(pose.displayName)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(isSelected ? darkInk : .white.opacity(0.88))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(isSelected ? Color(red: 0.725, green: 0.659, blue: 1.0) : chipIdle)
                                .clipShape(Capsule())
                        }
                        .accessibilityLabel("Pose: \(pose.displayName)")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
            }

            // Expression chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(NyxExpression.allCases) { expr in
                        let isSelected = selectedExpression == expr
                        Button {
                            selectedExpression = expr
                            syncMatchingIslandState()
                        } label: {
                            Text(expr.displayName)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(isSelected ? darkInk : .white.opacity(0.88))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(isSelected ? goldPill : chipIdle)
                                .clipShape(Capsule())
                        }
                        .accessibilityLabel("Expression: \(expr.displayName)")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
            }

            // Accessory chips + hoodie color dots
            HStack(spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(NyxAccessory.allCases) { acc in
                            let isSelected = selectedAccessory == acc
                            Button {
                                selectedAccessory = acc
                                syncMatchingIslandState()
                            } label: {
                                Text(acc.displayName)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(isSelected ? .white : .white.opacity(0.75))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(isSelected ? violetPill : chipIdle)
                                    .clipShape(Capsule())
                            }
                            .accessibilityLabel("Accessory: \(acc.displayName)")
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }
                }

                HStack(spacing: 6) {
                    ForEach(NyxHoodieColor.allCases) { color in
                        let isSelected = selectedHoodie == color
                        Button {
                            selectedHoodie = color
                            if manager.activeActivityID != nil {
                                manager.startOrUpdatePreview(
                                    state: selectedIslandState,
                                    hoodieColor: color
                                )
                            }
                        } label: {
                            Circle()
                                .fill(color.hoodColor)
                                .frame(width: 21, height: 21)
                                .overlay(
                                    Circle()
                                        .stroke(isSelected ? goldPill : .white.opacity(0.28), lineWidth: isSelected ? 2.5 : 1)
                                )
                        }
                        .accessibilityLabel("Hoodie color: \(color.displayName)")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
            }

            // Primary action pills
            HStack(spacing: 12) {
                Button {
                    manager.startOrUpdatePreview(
                        state: selectedIslandState,
                        hoodieColor: selectedHoodie
                    )
                } label: {
                    Text(manager.activeActivityID == nil ? "Show in Island" : "Update Island")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(goldPill)
                        .clipShape(Capsule())
                }
                .accessibilityLabel("Show current Nyx preview in Dynamic Island")

                Button {
                    showIslandGallery = true
                } label: {
                    Text("Island Gallery")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(violetPill)
                        .clipShape(Capsule())
                }
                .accessibilityLabel("Open Dynamic Island look preview gallery")
            }

            if !manager.lastStatusMessage.isEmpty {
                Text(manager.lastStatusMessage)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.65))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background(panelNavy)
    }

    private func applyIslandState(_ state: NyxIslandState) {
        selectedIslandState = state
        selectedExpression = state.expression
        selectedAccessory = state.accessory
    }

    private func syncMatchingIslandState() {
        if let match = NyxIslandState.allCases.first(where: {
            $0.expression == selectedExpression && $0.accessory == selectedAccessory
        }) {
            selectedIslandState = match
        } else if let exprMatch = NyxIslandState.allCases.first(where: {
            $0.expression == selectedExpression
        }) {
            selectedIslandState = exprMatch
        } else {
            selectedIslandState = .idle
        }
    }
}

#Preview {
    ContentView()
}
