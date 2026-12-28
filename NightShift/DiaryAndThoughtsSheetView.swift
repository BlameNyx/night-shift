import SwiftUI
import UserNotifications

enum JournalSheetTab: String, CaseIterable, Identifiable {
    case diary = "Nightly Diary"
    case thoughts = "4 AM Thoughts"

    var id: String { rawValue }
}

struct DiaryAndThoughtsSheetView: View {
    @State var activeTab: JournalSheetTab
    let onThoughtsChanged: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var diaryPages: [DiaryPage] = NightJournalStore.shared.diaryPages
    @State private var thoughtDraft = ""
    @State private var returnedThoughts: [FourAMThought] = FourAMThoughtsStore.shared.returnedThoughts()
    @State private var pendingThoughts: [FourAMThought] = FourAMThoughtsStore.shared.pendingThoughts()
    @State private var selectedDeliveryTime: Date = Self.initialDeliveryDate()
    @State private var statusBanner: String?

    private let panelNavy = Color(red: 0.086, green: 0.071, blue: 0.165)   // #16122a
    private let cardSurface = Color(red: 0.133, green: 0.110, blue: 0.239) // #221c3d
    private let goldPill = Color(red: 1.000, green: 0.890, blue: 0.490)    // #ffe37d
    private let darkInk = Color(red: 0.090, green: 0.071, blue: 0.145)

    init(initialTab: JournalSheetTab = .diary, onThoughtsChanged: @escaping () -> Void = {}) {
        _activeTab = State(initialValue: initialTab)
        self.onThoughtsChanged = onThoughtsChanged
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Section", selection: $activeTab) {
                    ForEach(JournalSheetTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 18)
                .padding(.top, 8)

                if activeTab == .diary {
                    diaryContent
                } else {
                    thoughtsContent
                }
            }
            .background(panelNavy.ignoresSafeArea())
            .navigationTitle(activeTab == .diary ? "Nightly Diary" : "4 AM Thoughts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .toolbarBackground(panelNavy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .onAppear(perform: reloadAll)
        }
    }

    // MARK: - Nightly Diary

    private var diaryContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Nights run 20:00–08:00 • Written on your iPhone from real events • No AI")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
                    .padding(.horizontal, 2)

                if diaryPages.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "book.closed")
                            .font(.system(size: 30))
                            .foregroundStyle(goldPill.opacity(0.75))
                        Text("No diary pages yet")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text("Open the app, run a timer, poke Nyx, or plug in between 20:00 and 08:00 and she'll write the first real page tonight.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.66))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .background(cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                } else {
                    ForEach(diaryPages) { page in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(NightJournalStore.formatNightLabel(nightKey: page.nightKey))
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(goldPill)
                                Spacer()
                                Button {
                                    NightJournalStore.shared.deleteDiaryPage(nightKey: page.nightKey)
                                    reloadAll()
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.55))
                                        .padding(6)
                                }
                                .accessibilityLabel("Delete diary page for \(NightJournalStore.formatNightLabel(nightKey: page.nightKey))")
                            }

                            ForEach(Array(page.lines.enumerated()), id: \.offset) { _, line in
                                Text(line)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.92))
                            }
                        }
                        .padding(14)
                        .background(cardSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
            .padding(18)
        }
    }

    // MARK: - 4 AM Thoughts

    private var thoughtsContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Tell her a thought")
                        .font(.headline)
                        .foregroundStyle(.white)

                    let draftRTL = BidirectionalTextHelper.isRightToLeft(thoughtDraft)
                    TextField("Write it here (Hebrew or English)…", text: $thoughtDraft, axis: .vertical)
                        .lineLimit(2...5)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(Color.black.opacity(0.28))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .environment(\.layoutDirection, draftRTL ? .rightToLeft : .leftToRight)
                        .accessibilityLabel("4 AM thought text")

                    DatePicker(
                        "Return time",
                        selection: $selectedDeliveryTime,
                        displayedComponents: .hourAndMinute
                    )
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.88))
                    .tint(goldPill)
                    .onChange(of: selectedDeliveryTime) { _, newValue in
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                        FourAMThoughtsStore.shared.updateDeliveryTime(
                            hour: comps.hour ?? 14,
                            minute: comps.minute ?? 0
                        )
                    }

                    Button {
                        saveThought()
                    } label: {
                        Text("Leave with Nyx")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(darkInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(thoughtDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? goldPill.opacity(0.45) : goldPill)
                            .clipShape(Capsule())
                    }
                    .disabled(thoughtDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Save thought with Nyx")

                    if let statusBanner {
                        Text(statusBanner)
                            .font(.caption2)
                            .foregroundStyle(goldPill.opacity(0.92))
                    }

                    Text("Also available anytime via Shortcuts: \"Tell Nyx a 4 AM Thought\".")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.54))
                }
                .padding(14)
                .background(cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                if !returnedThoughts.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Returned")
                            .font(.headline)
                            .foregroundStyle(.white)
                        ForEach(returnedThoughts) { thought in
                            thoughtCard(thought, isReturned: true)
                        }
                    }
                }

                if !pendingThoughts.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Waiting for \(FourAMThoughtsStore.shared.formattedDeliveryTime)")
                            .font(.headline)
                            .foregroundStyle(.white)
                        ForEach(pendingThoughts) { thought in
                            thoughtCard(thought, isReturned: false)
                        }
                    }
                }
            }
            .padding(18)
        }
    }

    private func thoughtCard(_ thought: FourAMThought, isReturned: Bool) -> some View {
        let isRTL = BidirectionalTextHelper.isRightToLeft(thought.text)
        return VStack(alignment: .leading, spacing: 8) {
            Text(thought.text)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.94))
                .frame(maxWidth: .infinity, alignment: isRTL ? .trailing : .leading)
                .environment(\.layoutDirection, isRTL ? .rightToLeft : .leftToRight)

            HStack {
                Text(isReturned
                     ? (thought.isDismissed ? "Seen" : "Returned \(thought.deliverAt.formatted(date: .abbreviated, time: .shortened))")
                     : "Returns \(thought.deliverAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption2)
                    .foregroundStyle(isReturned && !thought.isDismissed ? goldPill : .white.opacity(0.55))

                Spacer()

                if isReturned && !thought.isDismissed {
                    Button("Got it") {
                        FourAMThoughtsStore.shared.dismissThought(thought.id)
                        Task {
                            await NightShiftIslandCoordinator.shared.dismissDueThought(source: "App")
                        }
                        reloadAll()
                        onThoughtsChanged()
                    }
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(goldPill)
                }

                Button {
                    FourAMThoughtsStore.shared.deleteThought(thought.id)
                    UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [thought.id.uuidString])
                    reloadAll()
                    onThoughtsChanged()
                } label: {
                    Image(systemName: "trash")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.5))
                }
                .accessibilityLabel("Delete thought")
            }
        }
        .padding(13)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
    }

    private func saveThought() {
        guard let saved = FourAMThoughtsStore.shared.addThought(thoughtDraft) else { return }
        NightJournalStore.shared.recordThoughtSaved(now: saved.createdAt)
        _ = NightJournalStore.shared.ensureNightlyShelfFindAndDiary(now: saved.createdAt)
        thoughtDraft = ""
        statusBanner = "Saved. She'll bring it back \(saved.deliverAt.formatted(date: .abbreviated, time: .shortened))."
        scheduleLocalNotificationIfAllowed(for: saved)
        reloadAll()
        onThoughtsChanged()
    }

    private func scheduleLocalNotificationIfAllowed(for thought: FourAMThought) {
        let thoughtID = thought.id.uuidString
        let bodyText = thought.text
        let deliverAt = thought.deliverAt
        Task {
            let center = UNUserNotificationCenter.current()
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "Your 4 AM thought"
            content.body = bodyText
            content.sound = .default

            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: deliverAt)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(identifier: thoughtID, content: content, trigger: trigger)
            try? await center.add(request)
        }
    }

    private func reloadAll() {
        diaryPages = NightJournalStore.shared.diaryPages
        returnedThoughts = FourAMThoughtsStore.shared.returnedThoughts()
        pendingThoughts = FourAMThoughtsStore.shared.pendingThoughts()
    }

    private static func initialDeliveryDate() -> Date {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        comps.hour = FourAMThoughtsStore.shared.deliveryHour
        comps.minute = FourAMThoughtsStore.shared.deliveryMinute
        return Calendar.current.date(from: comps) ?? .now
    }
}
