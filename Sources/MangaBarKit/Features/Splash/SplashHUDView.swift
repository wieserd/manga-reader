import SwiftUI
import AppKit

public struct SplashHUDView: View {
    public let onDismiss: () -> Void

    @State private var isVisible: Bool = false
    @State private var progress: Double = 1.0
    @State private var pulse: Bool = false

    public init(onDismiss: @escaping () -> Void) {
        self.onDismiss = onDismiss
    }

    public var body: some View {
        VStack(spacing: 16) {
            // Header: Icon + Titles + Live Status
            HStack(spacing: 14) {
                // Violet Glowing Badge
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.60, green: 0.22, blue: 0.95),
                                    Color(red: 0.32, green: 0.12, blue: 0.65)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 50, height: 50)
                        .shadow(color: Color.purple.opacity(pulse ? 0.9 : 0.5), radius: pulse ? 16 : 8)

                    Image(systemName: "book.pages.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text("MangaBar")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(.white)

                        // Active status pill
                        HStack(spacing: 5) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 6, height: 6)
                                .shadow(color: .green, radius: 4)
                            Text("Ready")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.green)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(Color.green.opacity(0.12))
                        .cornerRadius(10)
                    }

                    Text("System initialized & running in background")
                        .font(.system(size: 12))
                        .foregroundColor(Color.white.opacity(0.7))
                }

                Spacer()
            }

            // Information Box
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "menubar.arrow.up.rectangle")
                    .font(.system(size: 20))
                    .foregroundColor(Color.pink.opacity(0.9))
                    .frame(width: 24)
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Find MangaBar in your Menu Bar")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)

                    (Text("Look for the ")
                     + Text(Image(systemName: "book.pages"))
                        .foregroundColor(Color(red: 0.8, green: 0.4, blue: 1.0))
                        .font(.system(size: 11, weight: .bold))
                     + Text(" icon in the top-right corner, or press ")
                     + Text("⌥⇧M")
                        .foregroundColor(Color(red: 0.8, green: 0.4, blue: 1.0))
                        .font(.system(size: 11, weight: .bold))
                     + Text(" anytime to search and read."))
                        .font(.system(size: 11))
                        .foregroundColor(Color.white.opacity(0.75))
                        .lineSpacing(2)
                }
            }
            .padding(12)
            .background(Color.white.opacity(0.06))
            .cornerRadius(10)

            // Countdown Bar & Click-to-Dismiss Hint
            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.12))
                            .frame(height: 3)

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.7, green: 0.3, blue: 1.0),
                                        Color(red: 1.0, green: 0.4, blue: 0.8)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(0, geo.size.width * progress), height: 3)
                    }
                }
                .frame(height: 3)

                HStack {
                    Text("Auto-closing in 3s")
                        .font(.system(size: 10))
                        .foregroundColor(Color.white.opacity(0.45))

                    Spacer()

                    Text("Click anywhere to dismiss")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Color(red: 0.8, green: 0.5, blue: 1.0))
                }
            }
        }
        .padding(18)
        .frame(width: 400)
        .background(
            ZStack {
                // Cool dark violet acrylic background
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.12, green: 0.08, blue: 0.22),
                                Color(red: 0.07, green: 0.04, blue: 0.13)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                // Cool Violet Glowing Border
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color(red: 0.75, green: 0.35, blue: 1.0).opacity(0.9),
                                Color(red: 1.0, green: 0.45, blue: 0.85).opacity(0.8),
                                Color(red: 0.5, green: 0.2, blue: 0.8).opacity(0.3)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
            }
        )
        .shadow(color: Color(red: 0.6, green: 0.2, blue: 1.0).opacity(0.4), radius: 25, x: 0, y: 10)
        .scaleEffect(isVisible ? 1.0 : 0.92)
        .opacity(isVisible ? 1.0 : 0.0)
        .contentShape(Rectangle())
        .onTapGesture {
            dismissSelf()
        }
        .onAppear {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                isVisible = true
            }
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
            withAnimation(.linear(duration: 3.0)) {
                progress = 0.0
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                dismissSelf()
            }
        }
    }

    private func dismissSelf() {
        guard isVisible else { return }
        withAnimation(.easeOut(duration: 0.2)) {
            isVisible = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            onDismiss()
        }
    }
}
