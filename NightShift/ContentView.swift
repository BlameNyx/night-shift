import Foundation
import SwiftUI

struct ContentView: View {
    private var isAppGroupConnected: Bool {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: NightShiftConstants.appGroupID
        ) != nil
    }

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.05, blue: 0.09)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Color(red: 1.0, green: 0.91, blue: 0.69))
                    .accessibilityHidden(true)

                Text("Night Shift")
                    .font(.largeTitle.weight(.semibold))
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)

                Text("Step 0 setup build — Live Activity and room coming next.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Label(
                    isAppGroupConnected
                        ? "App Group: connected"
                        : "App Group: not provisioned in this build",
                    systemImage: isAppGroupConnected ? "checkmark.circle.fill" : "exclamationmark.circle"
                )
                .font(.footnote.monospaced())
                .foregroundStyle(
                    isAppGroupConnected
                        ? Color(red: 0.56, green: 0.93, blue: 0.66)
                        : Color(red: 0.98, green: 0.78, blue: 0.48)
                )
                .padding(.top, 8)
                .accessibilityLabel(
                    isAppGroupConnected
                        ? "App Group is connected"
                        : "App Group is not provisioned in this build"
                )
            }
            .padding()
        }
    }
}

#Preview {
    ContentView()
}
