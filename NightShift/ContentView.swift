import SwiftUI

struct ContentView: View {
    @State private var manager = LiveActivityPushManager()
    @State private var roomController = RoomBehaviorController()
    @State private var selectedHoodie: NyxHoodieColor = .gothicBlack
    @State private var showControlsSheet = false
    @State private var showIslandSheet = false
    @State private var showIslandGallery = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)   // #16122a
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let violetPill = Color(red: 0.294, green: 0.235, blue: 0.502)  // #4b3c80
    private let chipIdle = Color.white.opacity(0.09)
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    var body: some View {
        ZStack {
            // 100% full-screen illustrated room with autonomous chibi Nyx
            RoomSceneView(
                controller: roomController,
                hoodieColor: selectedHoodie
            )
            .ignoresSafeArea()

            // Minimal non-overlapping floating HUD
            VStack {
                topStatusBar
                Spacer()
                bottomActionBar
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .sheet(isPresented: $showControlsSheet) {
            lookControlsSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showIslandSheet) {
            IslandControlSheetView(manager: manager) {
                showIslandGallery = true
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showIslandGallery) {
            IslandPreviewGalleryView(hoodieColor: selectedHoodie) { state in
                roomController.applyManualSelection(
                    pose: state == .charging ? .sleeping : roomController.pose,
                    expression: state.expression,
                    accessory: state.accessory,
                    reduceMotion: reduceMotion
                )
                manager.startOrUpdatePreview(state: state, hoodieColor: selectedHoodie)
            }
        }
        .task {
            manager.startObserving()
            selectedHoodie = manager.snapshot.hoodieColor
            if let activeState = manager.activeIslandState {
                roomController.syncFromIslandState(activeState, reduceMotion: reduceMotion)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                manager.handleAppBecameActive()
            }
        }
        .onChange(of: manager.activeIslandState) { _, newState in
            if let newState {
                roomController.syncFromIslandState(newState, reduceMotion: reduceMotion)
            }
        }
    }

    private var topStatusBar: some View {
        HStack {
            HStack(spacing: 6) {
                Circle()
                    .fill(roomController.isIndependentMode ? Color(red: 0.58, green: 0.92, blue: 0.72) : goldPill)
                    .frame(width: 7, height: 7)
                Text(roomController.activityCaption)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color.black.opacity(0.46))
            .clipShape(Capsule())
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Nyx status: \(roomController.activityCaption)")

            Spacer()

            if manager.isTimerActive,
               let start = manager.snapshot.timerStartDate,
               let end = manager.snapshot.timerEndDate {
                Button {
                    showIslandSheet = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "timer")
                            .font(.caption2.weight(.bold))
                        Text(timerInterval: start...end, countsDown: true)
                            .font(.caption.weight(.bold).monospacedDigit())
                    }
                    .foregroundStyle(darkInk)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(goldPill)
                    .clipShape(Capsule())
                }
                .accessibilityLabel("Active timer. Open Island Controls")
            }
        }
    }

    private var bottomActionBar: some View {
        HStack(spacing: 10) {
            Button {
                roomController.toggleIndependentMode(reduceMotion: reduceMotion)
            } label: {
                Label(
                    roomController.isIndependentMode ? "Auto" : "Paused",
                    systemImage: roomController.isIndependentMode ? "sparkles" : "pause.fill"
                )
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 13)
                .padding(.vertical, 12)
                .background(Color.black.opacity(0.56))
                .clipShape(Capsule())
            }
            .accessibilityLabel(
                roomController.isIndependentMode
                    ? "Pause Nyx's independent wandering"
                    : "Resume Nyx's independent wandering"
            )

            Button {
                showIslandSheet = true
            } label: {
                Text(manager.activeActivityID == nil ? "Island" : "Island • Live")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(darkInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(goldPill)
                    .clipShape(Capsule())
            }
            .accessibilityLabel("Open Dynamic Island controls")

            Button {
                showControlsSheet = true
            } label: {
                Label("Look", systemImage: "slider.horizontal.3")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 12)
                    .background(violetPill.opacity(0.95))
                    .clipShape(Capsule())
            }
            .accessibilityLabel("Open Nyx look controls and island gallery")
        }
        .shadow(color: .black.opacity(0.32), radius: 10, y: 4)
    }

    private var lookControlsSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Pose")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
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
                                            .background(isSelected ? Color(red: 0.725, green: 0.659, blue: 1.0) : chipIdle)
                                            .clipShape(Capsule())
                                    }
                                    .accessibilityLabel("Pose: \(pose.displayName)")
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Expression")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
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
                                            .background(isSelected ? goldPill : chipIdle)
                                            .clipShape(Capsule())
                                    }
                                    .accessibilityLabel("Expression: \(expr.displayName)")
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Accessory")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                        HStack(spacing: 8) {
                            ForEach(NyxAccessory.allCases) { acc in
                                let isSelected = roomController.accessory == acc
                                Button {
                                    roomController.applyManualSelection(
                                        pose: roomController.pose,
                                        expression: roomController.expression,
                                        accessory: acc,
                                        reduceMotion: reduceMotion
                                    )
                                } label: {
                                    Text(acc.displayName)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(isSelected ? .white : .white.opacity(0.8))
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 8)
                                        .background(isSelected ? violetPill : chipIdle)
                                        .clipShape(Capsule())
                                }
                                .accessibilityLabel("Accessory: \(acc.displayName)")
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Hoodie Color")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                        HStack(spacing: 12) {
                            ForEach(NyxHoodieColor.allCases) { color in
                                let isSelected = selectedHoodie == color
                                Button {
                                    selectedHoodie = color
                                    manager.setHoodieColor(color)
                                } label: {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(color.hoodColor)
                                            .frame(width: 18, height: 18)
                                            .overlay(
                                                Circle().stroke(isSelected ? goldPill : .white.opacity(0.3), lineWidth: isSelected ? 2 : 1)
                                            )
                                        Text(color.displayName)
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(.white.opacity(0.9))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(isSelected ? chipIdle.opacity(2.2) : chipIdle)
                                    .clipShape(Capsule())
                                }
                                .accessibilityLabel("Hoodie color: \(color.displayName)")
                            }
                        }
                    }

                    Button {
                        showControlsSheet = false
                        showIslandGallery = true
                    } label: {
                        Label("Open Island Look Gallery (all 6 states)", systemImage: "rectangle.stack")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(darkInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(goldPill)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                    .accessibilityLabel("Open Dynamic Island look preview gallery")
                }
                .padding(20)
            }
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle("Nyx Look")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showControlsSheet = false }
                }
            }
            .toolbarBackground(panelNavy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}

#Preview {
    ContentView()
}
