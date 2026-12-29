import SwiftUI

struct ContentView: View {
    @State private var manager = LiveActivityPushManager()
    @State private var roomController = RoomBehaviorController()
    @State private var chatController = NyxChatController()
    @State private var selectedOutfit: NyxOutfit = .hoodie
    @State private var selectedHoodie: NyxHoodieColor = .gothicBlack
    @State private var moonPhase: MoonPhaseInfo = MoonPhaseCalculator.phase(for: .now)
    @State private var collectedFinds: [CollectedShelfFind] = NightJournalStore.shared.collectedFinds
    @State private var dueThoughtCount: Int = FourAMThoughtsStore.shared.dueThoughts().count
    @State private var cyanVisit: CyanVisitSnapshot = CyanVisitStore.shared.loadSnapshot()
    @State private var cyanExpression: CyanExpression = .smirk
    @State private var activeHoliday: NyxHoliday? = HolidayCalendar.primaryHoliday(for: .now)
    @State private var showRoomHints = true
    @State private var hintsFadeTask: Task<Void, Never>?

    @State private var showOutfitsSheet = false
    @State private var showMoonSheet = false
    @State private var showShelfSheet = false
    @State private var showDiarySheet = false
    @State private var diaryInitialTab: JournalSheetTab = .diary
    @State private var showChatSettings = false
    @State private var showNASSheet = false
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
                liveRoomState: manager.nasStatus,
                cyanVisit: cyanVisit,
                cyanExpression: cyanExpression,
                showRoomHints: showRoomHints,
                onSelectHotspot: handleHotspotTap,
                onTapCyan: handleCyanTap
            )
            .ignoresSafeArea()

            if chatController.isChatOpen {
                RoomChatOverlayView(controller: chatController) {
                    showChatSettings = true
                }
                .transition(.opacity)
            } else {
                VStack {
                    topFloatingBar
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
        }
        .sheet(isPresented: $showOutfitsSheet) {
            OutfitsSheetView(
                selectedOutfit: $selectedOutfit,
                selectedHoodie: $selectedHoodie,
                activeHoliday: activeHoliday,
                roomController: roomController,
                onSelectOutfit: { outfit in
                    manager.setOutfit(outfit)
                },
                onSelectHoodie: { color in
                    manager.setHoodieColor(color)
                },
                onBirthdayChanged: {
                    activeHoliday = HolidayCalendar.primaryHoliday(for: .now)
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
        .sheet(isPresented: $showShelfSheet) {
            ShelfSheetView(
                collectedFinds: collectedFinds,
                cyanVisit: cyanVisit,
                onInviteCyan: {
                    let ids = Set(collectedFinds.map(\.findID))
                    cyanVisit = CyanVisitStore.shared.inviteVisitNow(collectedFindIDs: ids)
                    cyanExpression = .smirk
                    roomController.say("Cyan dropped by with something wrapped in aqua.", duration: 4.8, reduceMotion: reduceMotion)
                },
                onEndCyanVisit: {
                    cyanVisit = CyanVisitStore.shared.endVisitNow()
                    cyanExpression = .smirk
                    roomController.say("Cyan waved goodbye. She'll be back next week.", duration: 4.2, reduceMotion: reduceMotion)
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showDiarySheet) {
            DiaryAndThoughtsSheetView(initialTab: diaryInitialTab) {
                refreshJournalAndThoughts(announce: false)
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showChatSettings) {
            ChatSettingsSheetView(controller: chatController)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $activePlaceholder) { feature in
            RoomPlaceholderSheetView(feature: feature)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showIslandSheet) {
            IslandControlSheetView(
                manager: manager,
                onOpenGallery: { showIslandGallery = true },
                onOpenNAS: { showNASSheet = true }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showNASSheet) {
            NASControlSheetView(manager: manager)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onOpenURL { url in
            if url.scheme == "nightshift" && url.host == "nas" {
                showNASSheet = true
            }
        }
        .sheet(isPresented: $showIslandGallery) {
            IslandPreviewGalleryView(outfit: selectedOutfit, hoodieColor: selectedHoodie) { state in
                roomController.applyManualSelection(
                    pose: state == .charging ? .sleeping : roomController.pose,
                    expression: state.expression,
                    accessory: state.accessory,
                    reduceMotion: reduceMotion
                )
                manager.startOrUpdatePreview(state: state, hoodieColor: selectedHoodie, outfit: selectedOutfit)
            }
        }
        .task {
            roomController.onPokeRecorded = { becameGrumpy in
                NightJournalStore.shared.recordPoke(becameGrumpy: becameGrumpy)
                _ = NightJournalStore.shared.ensureNightlyShelfFindAndDiary()
                collectedFinds = NightJournalStore.shared.collectedFinds
            }
            roomController.onStrokeRecorded = {
                NightJournalStore.shared.recordStroke()
                _ = NightJournalStore.shared.ensureNightlyShelfFindAndDiary()
                collectedFinds = NightJournalStore.shared.collectedFinds
            }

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

            NightJournalStore.shared.recordAppOpen()
            refreshJournalAndThoughts(announce: true)
            scheduleRoomHintsFade()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                moonPhase = MoonPhaseCalculator.phase(for: .now)
                manager.handleAppBecameActive()
                NightJournalStore.shared.recordAppOpen()
                refreshJournalAndThoughts(announce: true)
            }
        }
        .onChange(of: manager.activeIslandState) { _, newState in
            if let newState {
                roomController.syncFromIslandState(newState, reduceMotion: reduceMotion)
            }
        }
        .onChange(of: manager.nasStatus) { _, newStatus in
            guard let newStatus else { return }
            let startedNewMusic = roomController.syncFromNASStatus(newStatus, reduceMotion: reduceMotion)
            if startedNewMusic {
                NightJournalStore.shared.recordMusicSession()
                _ = NightJournalStore.shared.ensureNightlyShelfFindAndDiary()
                collectedFinds = NightJournalStore.shared.collectedFinds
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

            // Quick 4 AM thoughts note button (shows gold dot when a thought has returned)
            Button {
                diaryInitialTab = .thoughts
                showDiarySheet = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "text.bubble")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(dueThoughtCount > 0 ? goldPill : .white.opacity(0.86))
                        .frame(width: 30, height: 30)
                        .background(Color.black.opacity(0.46))
                        .clipShape(Circle())
                    if dueThoughtCount > 0 {
                        Circle()
                            .fill(goldPill)
                            .frame(width: 8, height: 8)
                            .offset(x: 1, y: 1)
                    }
                }
            }
            .accessibilityLabel(dueThoughtCount > 0 ? "4 AM thoughts, \(dueThoughtCount) returned" : "Open 4 AM thoughts")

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
            refreshJournalAndThoughts(announce: false)
            showShelfSheet = true
        case .diary:
            refreshJournalAndThoughts(announce: false)
            diaryInitialTab = .diary
            showDiarySheet = true
        case .phone:
            roomController.clearSpeech(reduceMotion: reduceMotion)
            withAnimation(.easeOut(duration: 0.2)) {
                chatController.openChat()
            }
        }
    }

    private func handleCyanTap() {
        if !cyanVisit.giftClaimed, let result = CyanVisitStore.shared.claimGift() {
            cyanVisit = CyanVisitStore.shared.loadSnapshot()
            collectedFinds = NightJournalStore.shared.collectedFinds
            cyanExpression = .wink
            roomController.say("Cyan brought \(result.find.name) for the shelf.", duration: 5.5, reduceMotion: reduceMotion)
        } else {
            cyanExpression = (cyanExpression == .smirk) ? .wink : .smirk
            let line = CyanVisitStore.banterLines.randomElement() ?? "Cyan says hi."
            roomController.say(line, duration: 4.5, reduceMotion: reduceMotion)
        }
    }

    private func refreshJournalAndThoughts(announce: Bool) {
        let outcome = NightJournalStore.shared.ensureNightlyShelfFindAndDiary()
        collectedFinds = NightJournalStore.shared.collectedFinds
        cyanVisit = CyanVisitStore.shared.refreshSchedule(collectedFindIDs: Set(collectedFinds.map(\.findID)))
        activeHoliday = HolidayCalendar.primaryHoliday(for: .now)

        let due = FourAMThoughtsStore.shared.dueThoughts()
        dueThoughtCount = due.count

        if announce {
            if let thought = due.first {
                FourAMThoughtsStore.shared.markDelivered(thought.id)
                roomController.say("You told me last night: \"\(thought.text)\"", duration: 6.5, reduceMotion: reduceMotion)
            } else if let holiday = activeHoliday {
                roomController.say(holiday.greetingLine, duration: 5.0, reduceMotion: reduceMotion)
            } else if cyanVisit.isVisiting && !cyanVisit.giftClaimed {
                roomController.say("Cyan dropped by with a gift. Tap her on the rug.", duration: 5.2, reduceMotion: reduceMotion)
            } else if outcome.newFind != nil {
                roomController.say("Left something on the shelf for tonight.", duration: 5.0, reduceMotion: reduceMotion)
            }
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
