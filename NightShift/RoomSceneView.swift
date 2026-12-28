import SwiftUI

struct RoomSceneView: View {
    @Bindable var controller: RoomBehaviorController
    let hoodieColor: NyxHoodieColor

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false

    private let imageAspect: CGFloat = 756.0 / 1344.0 // 9:16 RoomBackground

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let imgRect = aspectFillRect(container: CGSize(width: w, height: h), mediaAspect: imageAspect)
            let baseHeight = imgRect.height * 0.245

            ZStack(alignment: .topLeading) {
                // High-craft illustrated twilight room background (zero overlaps, empty floor)
                Image("RoomBackground")
                    .resizable()
                    .scaledToFill()
                    .frame(width: w, height: h)
                    .clipped()
                    .accessibilityHidden(true)

                // Deterministic frame-driven layer: fixed layout size + GPU-only depth scale + instant flip
                TimelineView(.animation(paused: !controller.isWalking || reduceMotion)) { timeline in
                    let sample = controller.resolvedMovement(at: timeline.date)
                    let pos = sample.position
                    let depthScale = max(0.86, min(1.10, 0.84 + (pos.y - 0.62) * 0.95))
                    let nyxScreenX = imgRect.minX + pos.x * imgRect.width
                    let nyxScreenY = imgRect.minY + pos.y * imgRect.height
                    let idleBob: CGFloat = (breathe && !controller.isWalking && controller.pose != .walking) ? -1.6 : 1.6

                    NyxView(
                        expression: controller.expression,
                        accessory: controller.accessory,
                        hoodieColor: hoodieColor,
                        detailLevel: .fullBody,
                        pose: controller.pose,
                        walkPhase: sample.walkPhase,
                        isBlinking: controller.isBlinking
                    )
                    .frame(height: baseHeight)
                    .scaleEffect(x: controller.facingLeft ? -1 : 1, y: 1, anchor: .center)
                    .transaction { txn in
                        txn.animation = nil
                    }
                    .scaleEffect(depthScale, anchor: .bottom)
                    .offset(y: idleBob)
                    .position(
                        x: nyxScreenX,
                        y: nyxScreenY - baseHeight * 0.44
                    )
                    .shadow(color: Color.black.opacity(0.28), radius: 10, y: 7)
                    .allowsHitTesting(false)
                }
            }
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
            .frame(width: w, height: h)
            .clipped()
        }
        .onAppear {
            controller.start(reduceMotion: reduceMotion)
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 3.8).repeatForever(autoreverses: true)) {
                    breathe = true
                }
            }
        }
        .onDisappear {
            controller.stop()
        }
        .onChange(of: reduceMotion) { _, reduced in
            controller.updateReduceMotion(reduced)
            if reduced {
                breathe = false
            } else {
                withAnimation(.easeInOut(duration: 3.8).repeatForever(autoreverses: true)) {
                    breathe = true
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Nyx's room. \(controller.activityCaption). Nyx is \(controller.pose.displayName.lowercased()) and \(controller.expression.displayName.lowercased()).")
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
