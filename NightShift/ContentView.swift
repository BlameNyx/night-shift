import SwiftUI

struct ContentView: View {
    @State private var manager = LiveActivityPushManager()
    @State private var roomController = RoomBehaviorController()
    @State private var selectedOutfit: NyxOutfit = .hoodie
    @State private var selectedHoodie: NyxHoodieColor = .gothicBlack
    @State private var moonPhase: MoonPhaseInfo = MoonPhaseCalculator.phase(for: .now)
    @State private var showRoomHints = true
    @State private var hintsFadeTask: Task<Void, Never>?

    @State private var showOutfitsSheet = false
    @State private var showMoonSheet = false
    @State private var activePlaceholder: RoomPlaceholderFeature?
    @State private var showIslandSheet = false
    @State private var showIslandGallery = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490) // #ffe37d
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    var body: some View {
        ZStack {
            // 100% edge-to-edge room — NO tab bar, NO bottom bar. Everything opens from objects in the room.
            RoomSceneView(
                controller: roomController,
                outfit: selectedOutfit,
                hoodieColor: selectedHoodie,
                moonPhase: moonPhase,
                showRoomHints: showRoomHints,
                onSelectHotspot: handleHotspotTap
            )
            .ignoresSafeArea()

            VStack {
                topFloatingBar
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .sheet(isPresented: $showOutfitsSheet) {
            OutfitsSheetView(
                selectedOutfit: $selectedOutfit,
                selectedHoodie: $selectedHoodie,
                roomController: roomController,
                onSelectOutfit: { outfit in
                    manager.setOutfit(outfit)
                },
                onSelectHoodie: { color in
                    manager.setHoodieColor(color)
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showMoonSheet) {
            MoonPhaseSheetView(phase: moonPhase) {
                roomController.walkToWindow(reduceMotion: reduceMotion)
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $activePlaceholder) { feature in
            RoomPlaceholderSheetView(feature: feature)
                .presentationDetents([.medium])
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
            selectedOutfit = manager.snapshot.outfit
            selectedHoodie = manager.snapshot.hoodieColor
            moonPhase = MoonPhaseCalculator.phase(for: .now)
            if selectedOutfit == .bandShirt {
                roomController.accessory = .headphones
            }
            if let activeState = manager.activeIslandState {
                roomController.syncFromIslandState(activeState, reduceMotion: reduceMotion)
            }
            scheduleRoomHintsFade()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                moonPhase = MoonPhaseCalculator.phase(for: .now)
                manager.handleAppBecameActive()
            }
        }
        .onChange(of: manager.activeIslandState) { _, newState in
            if let newState {
                roomController.syncFromIslandState(newState, reduceMotion: reduceMotion)
            }
        }
    }

    private var topFloatingBar: some View {
        HStack(spacing: 8) {
            // Status caption pill (tap toggles Auto / Paused wandering)
            Button {
                roomController.toggleIndependentMode(reduceMotion: reduceMotion)
            } label: {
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
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Nyx status: \(roomController.activityCaption). \(roomController.isIndependentMode ? "Auto wandering on" : "Paused")")
            .accessibilityHint("Tap to toggle independent wandering")

            Spacer(minLength: 4)

            // Tiny ? toggle for interactive room object labels
            Button {
                hintsFadeTask?.cancel()
                withAnimation(.easeInOut(duration: 0.25)) {
                    showRoomHints.toggle()
                }
            } label: {
                Image(systemName: showRoomHints ? "questionmark.circle.fill" : "questionmark.circle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(showRoomHints ? goldPill : .white.opacity(0.86))
                    .frame(width: 30, height: 30)
                    .background(Color.black.opacity(0.46))
                    .clipShape(Circle())
            }
            .accessibilityLabel(showRoomHints ? "Hide room object labels" : "Show room object labels")

            // Compact Island pill (shows live countdown when a timer is active)
            Button {
                showIslandSheet = true
            } label: {
                if manager.isTimerActive,
                   let start = manager.snapshot.timerStartDate,
                   let end = manager.snapshot.timerEndDate {
                    HStack(spacing: 5) {
                        Image(systemName: "timer")
                            .font(.caption2.weight(.bold))
                        Text(timerInterval: start...end, countsDown: true)
                            .font(.caption.weight(.bold).monospacedDigit())
                    }
                    .foregroundStyle(darkInk)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(goldPill)
                    .clipShape(Capsule())
                } else {
                    Text(manager.activeActivityID == nil ? "Island" : "Island • Live")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(darkInk)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(goldPill)
                        .clipShape(Capsule())
                }
            }
            .accessibilityLabel("Open Dynamic Island controls")
        }
    }

    private func handleHotspotTap(_ hotspot: RoomHotspot) {
        hintsFadeTask?.cancel()
        if showRoomHints {
            withAnimation(.easeOut(duration: 0.2)) {
                showRoomHints = false
            }
        }
        switch hotspot {
        case .window:
            moonPhase = MoonPhaseCalculator.phase(for: .now)
            showMoonSheet = true
        case .outfits:
            showOutfitsSheet = true
        case .shelves:
            activePlaceholder = .shelves
        case .diary:
            activePlaceholder = .diary
        case .phone:
            activePlaceholder = .chat
        }
    }

    private func scheduleRoomHintsFade() {
        hintsFadeTask?.cancel()
        hintsFadeTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.45)) {
                showRoomHints = false
            }
        }
    }
}

#Preview {
    ContentView()
}
