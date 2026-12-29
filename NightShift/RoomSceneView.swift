import SwiftUI

struct RoomSceneView: View {
    @Bindable var controller: RoomBehaviorController
    let outfit: NyxOutfit
    let hoodieColor: NyxHoodieColor
    let moonPhase: MoonPhaseInfo
    let liveRoomState: NASStatusSnapshot?
    let cyanVisit: CyanVisitSnapshot
    let cyanExpression: CyanExpression
    let decor: RoomDecorState
    let isEditingLayout: Bool
    let weather: LiveWeatherSnapshot?
    let season: NyxSeason
    let activeHoliday: NyxHoliday?
    @Bindable var catController: BlackCatController
    let showRoomHints: Bool
    let onSelectHotspot: (RoomHotspot) -> Void
    let onTapCyan: () -> Void
    let onMoveFurniture: (RoomFurnitureKind, CGPoint) -> Void
    let onMoveShelfFind: (String, CGPoint) -> Void
    let onTapPlacedFind: (ShelfFind) -> Void
    let onTapCat: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false
    @State private var musicSway = false
    @State private var sleepFloat = false
    @State private var strokeDistance: CGFloat = 0

    private let imageAspect: CGFloat = 756.0 / 1344.0 // 9:16 RoomBackground

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let imgRect = aspectFillRect(container: CGSize(width: w, height: h), mediaAspect: imageAspect)
            let baseHeight = imgRect.height * 0.285
            let overlayScale = imgRect.width / 393.0

            ZStack(alignment: .topLeading) {
                // 1. High-craft illustrated twilight room background + wall tint
                Image("RoomBackground")
                    .resizable()
                    .scaledToFill()
                    .frame(width: w, height: h)
                    .clipped()
                    .accessibilityHidden(true)

                RoomWallTintOverlay(tint: decor.wallTint, imgRect: imgRect)

                // 2. Real astronomical moon phase + real weather inside the window glass
                RealMoonPhaseView(phase: moonPhase, diameter: imgRect.width * 0.088)
                    .position(
                        x: imgRect.minX + 0.340 * imgRect.width,
                        y: imgRect.minY + 0.228 * imgRect.height
                    )
                    .allowsHitTesting(false)

                WindowWeatherOverlay(weather: weather, imgRect: imgRect, reduceMotion: reduceMotion)

                // 3. Calm candle & desk lamp warmth (mirrors real Home Assistant lights when connected)
                RoomAmbientWarmthOverlay(
                    imgRect: imgRect,
                    liveLights: liveRoomState?.isConnected == true ? liveRoomState?.lights : nil,
                    reduceMotion: reduceMotion
                )

                RoomLightsDecorOverlay(style: decor.lightStyle, imgRect: imgRect, reduceMotion: reduceMotion)

                SeasonalDecorOverlay(
                    season: season,
                    holiday: activeHoliday,
                    imgRect: imgRect,
                    overlayScale: overlayScale
                )

                // 3b. Gentle A/C air wisps mirroring real Home Assistant climate state
                if let ac = liveRoomState?.ac, liveRoomState?.isConnected == true, ac.configured, ac.isOn {
                    RoomACOverlay(ac: ac, imgRect: imgRect, reduceMotion: reduceMotion)
                }

                // 3c. Custom floor rug beneath characters & movable furniture
                RoomRugOverlay(style: decor.rugStyle, imgRect: imgRect)

                // 4. Interactive room props + movable furniture
                MovableFurnitureOverlay(
                    decor: decor,
                    isEditing: isEditingLayout,
                    imgRect: imgRect,
                    overlayScale: overlayScale,
                    onMove: onMoveFurniture
                )

                WallOutfitHangerView(scale: overlayScale)
                    .position(
                        x: imgRect.minX + RoomHotspot.outfits.centerUV.x * imgRect.width,
                        y: imgRect.minY + RoomHotspot.outfits.centerUV.y * imgRect.height
                    )
                    .allowsHitTesting(false)

                DeskPhoneView(scale: overlayScale)
                    .position(
                        x: imgRect.minX + RoomHotspot.phone.centerUV.x * imgRect.width,
                        y: imgRect.minY + RoomHotspot.phone.centerUV.y * imgRect.height
                    )
                    .allowsHitTesting(false)

                // 5. Floor tap layer (outside hotspots & Nyx) to walk smoothly
                if !isEditingLayout {
                    Color.clear
                        .frame(width: w, height: h)
                        .contentShape(Rectangle())
                        .gesture(
                            SpatialTapGesture()
                                .onEnded { value in
                                    let u = (value.location.x - imgRect.minX) / max(imgRect.width, 1)
                                    let v = (value.location.y - imgRect.minY) / max(imgRect.height, 1)
                                    guard v >= 0.57 else { return }
                                    controller.walkToUserTap(CGPoint(x: u, y: v), reduceMotion: reduceMotion)
                                }
                        )

                    // 6. Tappable room object hotspots (no tab bar — open everything from the room)
                    ForEach(RoomHotspot.allCases) { hotspot in
                        hotspotButton(hotspot, imgRect: imgRect)
                    }
                }

                // 6a. Collected shelf finds placed anywhere in the room
                PlacedShelfFindsOverlay(
                    placedFinds: decor.placedShelfFinds,
                    isEditing: isEditingLayout,
                    imgRect: imgRect,
                    overlayScale: overlayScale,
                    onTapFind: onTapPlacedFind,
                    onMoveFind: onMoveShelfFind
                )

                // 6ab. Unbothered Black Cat sleeping on everything
                if decor.isBlackCatEnabled && !isEditingLayout {
                    BlackCatRoomView(
                        controller: catController,
                        imgRect: imgRect,
                        overlayScale: overlayScale,
                        reduceMotion: reduceMotion,
                        onTapCat: onTapCat
                    )
                }

                // 6b. Weekly pretend Cyan visitor on the left-center rug
                if cyanVisit.isVisiting {
                    let cyanX = imgRect.minX + 0.24 * imgRect.width
                    let cyanY = imgRect.minY + 0.76 * imgRect.height
                    let cyanDepth = max(0.86, min(1.06, 0.84 + (0.76 - 0.62) * 0.95))
                    let cyanHeight = baseHeight * 0.96
                    let cyanCenterY = cyanY - cyanHeight * 0.44
                    let cyanBob: CGFloat = (breathe && !reduceMotion) ? -1.4 : 1.4

                    ZStack {
                        Button(action: onTapCyan) {
                            CyanCharacterView(
                                pose: cyanVisit.giftClaimed ? .waving : .standingWithGift,
                                expression: cyanExpression,
                                showGift: !cyanVisit.giftClaimed
                            )
                            .frame(height: cyanHeight)
                            .scaleEffect(cyanDepth, anchor: .bottom)
                            .offset(y: cyanBob)
                            .shadow(color: Color.black.opacity(0.26), radius: 9, y: 6)
                        }
                        .buttonStyle(.plain)
                        .position(x: cyanX, y: cyanCenterY)
                        .accessibilityLabel(cyanVisit.giftClaimed ? "Cyan, visiting Nyx" : "Cyan, holding a wrapped gift for the shelf")
                        .accessibilityHint(cyanVisit.giftClaimed ? "Tap to hear Nyx chat about Cyan." : "Tap to unwrap Cyan's gift.")

                        if !cyanVisit.giftClaimed {
                            Text("Gift!")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Color(red: 0.04, green: 0.14, blue: 0.20))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color(red: 0.45, green: 0.95, blue: 1.0).opacity(0.95))
                                .clipShape(Capsule())
                                .shadow(color: .black.opacity(0.32), radius: 4, y: 2)
                                .position(x: cyanX + 26 * overlayScale, y: cyanCenterY - baseHeight * 0.14 * cyanDepth)
                                .allowsHitTesting(false)
                        }
                    }
                }

                // 7. Full-body ink-outlined cel-shaded Nyx with smooth movement + reactions
                TimelineView(.animation(paused: !controller.isWalking || reduceMotion)) { timeline in
                    let sample = controller.resolvedMovement(at: timeline.date)
                    let pos = sample.position
                    let depthScale = max(0.86, min(1.10, 0.84 + (pos.y - 0.62) * 0.95))
                    let nyxScreenX = imgRect.minX + pos.x * imgRect.width
                    let nyxScreenY = imgRect.minY + pos.y * imgRect.height
                    let idleBob: CGFloat = (breathe && !controller.isWalking && controller.pose != .walking) ? -1.6 : 1.6
                    let swayDegrees: CGFloat = (!reduceMotion && controller.accessory == .headphones && !controller.isWalking && controller.pose != .sleeping)
                        ? (musicSway ? 2.2 : -2.2)
                        : 0
                    let hitWidth = baseHeight * 0.62 * depthScale
                    let hitHeight = baseHeight * 1.02 * depthScale
                    let nyxCenterY = nyxScreenY - baseHeight * 0.44
                    let isGroundedPose = (controller.pose == .sitting || controller.pose == .reading || controller.pose == .sleeping)
                    let poseHeightScale: CGFloat = isGroundedPose ? 0.78 : 1.0

                    ZStack {
                        NyxView(
                            expression: controller.expression,
                            accessory: controller.accessory,
                            outfit: outfit,
                            hoodieColor: hoodieColor,
                            detailLevel: .fullBody,
                            pose: controller.pose,
                            walkPhase: sample.walkPhase,
                            isBlinking: controller.isBlinking,
                            moodSway: swayDegrees
                        )
                        .frame(height: baseHeight * poseHeightScale)
                        .scaleEffect(x: controller.facingLeft ? -1 : 1, y: 1, anchor: .center)
                        .transaction { txn in
                            txn.animation = nil
                        }
                        .scaleEffect(depthScale, anchor: .bottom)
                        .offset(y: idleBob + controller.jumpOffset)
                        .position(x: nyxScreenX, y: nyxCenterY)
                        .shadow(color: Color.black.opacity(0.28), radius: 10, y: 7)
                        .allowsHitTesting(false)

                        // Blush sparkles when stroked
                        if controller.showBlushSparkles {
                            blushSparklesLayer(x: nyxScreenX, y: nyxCenterY - baseHeight * 0.34 * depthScale, scale: overlayScale)
                        }

                        // Soft sleeping z motes when asleep
                        if controller.pose == .sleeping || controller.expression == .asleep {
                            sleepingZLayer(x: nyxScreenX + 24 * overlayScale, y: nyxCenterY - baseHeight * 0.36 * depthScale, scale: overlayScale)
                        }

                        // Subtle music note motes when mirroring live Spotify playback
                        if controller.isMirroringLiveMusic && controller.pose != .sleeping && !reduceMotion {
                            musicNotesLayer(x: nyxScreenX - 24 * overlayScale, y: nyxCenterY - baseHeight * 0.38 * depthScale, scale: overlayScale)
                        }

                        // 8. Dedicated poke / stroke hit target tracking Nyx smoothly
                        Color.clear
                            .frame(width: hitWidth, height: hitHeight)
                            .contentShape(Rectangle())
                            .position(x: nyxScreenX, y: nyxCenterY)
                            .onTapGesture {
                                controller.poke(reduceMotion: reduceMotion)
                            }
                            .gesture(
                                DragGesture(minimumDistance: 14)
                                    .onChanged { value in
                                        let dist = hypot(value.translation.width, value.translation.height)
                                        if dist - strokeDistance >= 24 {
                                            strokeDistance = dist
                                            controller.stroke(reduceMotion: reduceMotion)
                                        }
                                    }
                                    .onEnded { _ in
                                        strokeDistance = 0
                                    }
                            )
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Nyx. \(controller.activityCaption). Wearing \(outfit.displayName.lowercased()).")
                            .accessibilityHint("Tap to poke her, or stroke gently to make her blush.")
                            .accessibilityAction(named: "Poke Nyx") {
                                controller.poke(reduceMotion: reduceMotion)
                            }
                            .accessibilityAction(named: "Stroke Nyx") {
                                controller.stroke(reduceMotion: reduceMotion)
                            }

                        // 9. Speech bubble above Nyx's head (clamped safely on-screen, auto RTL/LTR)
                        if let text = controller.speechBubbleText {
                            speechBubbleView(
                                text: text,
                                anchorX: nyxScreenX,
                                anchorY: nyxCenterY - baseHeight * 0.56 * depthScale + controller.jumpOffset,
                                containerWidth: w
                            )
                        }
                    }
                }
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .onAppear {
            controller.start(reduceMotion: reduceMotion)
            startAmbientAnimations(reduceMotion: reduceMotion)
        }
        .onDisappear {
            controller.stop()
        }
        .onChange(of: reduceMotion) { _, reduced in
            controller.updateReduceMotion(reduced)
            startAmbientAnimations(reduceMotion: reduced)
        }
    }

    private func speechBubbleView(
        text: String,
        anchorX: CGFloat,
        anchorY: CGFloat,
        containerWidth: CGFloat
    ) -> some View {
        let maxBubbleWidth = min(240.0, max(160.0, containerWidth - 36.0))
        let halfW = maxBubbleWidth * 0.5
        let clampedX = min(max(anchorX, halfW + 14.0), containerWidth - halfW - 14.0)
        let clampedY = max(92.0, anchorY - 22.0)
        let tailOffsetX = min(max(anchorX - clampedX, -halfW + 22.0), halfW - 22.0)
        let isRTL = BidirectionalTextHelper.isRightToLeft(text)
        let ink = Color(red: 0.078, green: 0.055, blue: 0.122)

        return Button {
            controller.clearSpeech(reduceMotion: reduceMotion)
        } label: {
            VStack(spacing: -1) {
                Text(text)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.95))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .environment(\.layoutDirection, isRTL ? .rightToLeft : .leftToRight)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .frame(maxWidth: maxBubbleWidth)
                    .background(Color(red: 0.133, green: 0.106, blue: 0.235).opacity(0.96))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color(red: 0.725, green: 0.659, blue: 1.0).opacity(0.55), lineWidth: 1.4)
                    )

                SpeechBubbleTail()
                    .fill(Color(red: 0.133, green: 0.106, blue: 0.235).opacity(0.96))
                    .overlay(
                        SpeechBubbleTail()
                            .stroke(ink.opacity(0.35), lineWidth: 0.8)
                    )
                    .frame(width: 14, height: 8)
                    .offset(x: tailOffsetX)
            }
            .shadow(color: .black.opacity(0.38), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
        .position(x: clampedX, y: clampedY)
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.92, anchor: .bottom)))
        .accessibilityLabel("Nyx says: \(text)")
        .accessibilityHint("Tap to dismiss")
    }

    private func startAmbientAnimations(reduceMotion: Bool) {
        if reduceMotion {
            breathe = false
            musicSway = false
            sleepFloat = false
            return
        }
        withAnimation(.easeInOut(duration: 3.8).repeatForever(autoreverses: true)) {
            breathe = true
        }
        withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) {
            musicSway = true
        }
        withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
            sleepFloat = true
        }
    }

    private func hotspotButton(_ hotspot: RoomHotspot, imgRect: CGRect) -> some View {
        let cx = imgRect.minX + hotspot.centerUV.x * imgRect.width
        let cy = imgRect.minY + hotspot.centerUV.y * imgRect.height
        let bw = hotspot.sizeUV.width * imgRect.width
        let bh = hotspot.sizeUV.height * imgRect.height

        return ZStack {
            Button {
                onSelectHotspot(hotspot)
            } label: {
                Color.clear
                    .frame(width: bw, height: bh)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(hotspot.accessibilityLabel(moonPhaseName: moonPhase.phaseName))
            .accessibilityHint(hotspot.accessibilityHint)

            if showRoomHints {
                Text(hotspot.hintLabel)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color(red: 0.09, green: 0.07, blue: 0.145))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color(red: 1.00, green: 0.89, blue: 0.49).opacity(0.92))
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.32), radius: 5, y: 2)
                    .offset(y: hotspot.hintOffsetY)
                    .allowsHitTesting(false)
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }
        }
        .position(x: cx, y: cy)
    }

    private func blushSparklesLayer(x: CGFloat, y: CGFloat, scale: CGFloat) -> some View {
        ZStack {
            Image(systemName: "sparkle")
                .font(.system(size: 13 * scale, weight: .bold))
                .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.80))
                .offset(x: -26 * scale, y: -6 * scale)
            Image(systemName: "heart.fill")
                .font(.system(size: 9 * scale))
                .foregroundStyle(Color(red: 0.99, green: 0.62, blue: 0.74).opacity(0.92))
                .offset(x: 24 * scale, y: -14 * scale)
            Image(systemName: "sparkle")
                .font(.system(size: 10 * scale, weight: .semibold))
                .foregroundStyle(Color(red: 1.0, green: 0.89, blue: 0.56))
                .offset(x: 18 * scale, y: 6 * scale)
        }
        .position(x: x, y: y)
        .allowsHitTesting(false)
        .transition(.opacity)
    }

    private func sleepingZLayer(x: CGFloat, y: CGFloat, scale: CGFloat) -> some View {
        let lift: CGFloat = sleepFloat ? -9 * scale : 0
        return ZStack {
            Text("z")
                .font(.system(size: 11 * scale, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.80, green: 0.74, blue: 1.0).opacity(0.85))
                .offset(x: 0, y: lift)
            Text("z")
                .font(.system(size: 14 * scale, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.80, green: 0.74, blue: 1.0).opacity(0.60))
                .offset(x: 10 * scale, y: -12 * scale + lift * 1.2)
        }
        .position(x: x, y: y)
        .allowsHitTesting(false)
    }

    private func musicNotesLayer(x: CGFloat, y: CGFloat, scale: CGFloat) -> some View {
        let lift: CGFloat = sleepFloat ? -10 * scale : 0
        return ZStack {
            Text("♪")
                .font(.system(size: 13 * scale, weight: .bold))
                .foregroundStyle(Color(red: 0.56, green: 0.94, blue: 0.88).opacity(0.88))
                .offset(x: -4 * scale, y: lift)
            Text("♫")
                .font(.system(size: 11 * scale, weight: .bold))
                .foregroundStyle(Color(red: 0.78, green: 0.70, blue: 1.0).opacity(0.75))
                .offset(x: 9 * scale, y: -11 * scale + lift * 1.15)
        }
        .position(x: x, y: y)
        .allowsHitTesting(false)
    }

    private func aspectFillRect(container: CGSize, mediaAspect: CGFloat) -> CGRect {
        let containerAspect = container.width / max(container.height, 1)
        if containerAspect > mediaAspect {
            let height = container.width / mediaAspect
            return CGRect(
                x: 0,
                y: (container.height - height) * 0.5,
                width: container.width,
                height: height
            )
        } else {
            let width = container.height * mediaAspect
            return CGRect(
                x: (container.width - width) * 0.5,
                y: 0,
                width: width,
                height: container.height
            )
        }
    }
}

private struct SpeechBubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
