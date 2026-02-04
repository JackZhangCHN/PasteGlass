import SwiftUI

struct GlassBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.state = .active
        view.material = .hudWindow
        return view
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

extension View {
    func glassBackground() -> some View {
        self
            .background(
                ZStack {
                    GlassBackground()
                    liquidDepthGradient
                    surfaceGlossGradient
                }
            )
            .overlay(liquidEdgeBorder)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: Color.black.opacity(0.3), radius: 20, x: 0, y: 10)
    }

    private var liquidDepthGradient: some View {
        LinearGradient(
            gradient: Gradient(colors: [
                Color.white.opacity(0.08),
                Color.clear,
                Color.black.opacity(0.2)
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var surfaceGlossGradient: some View {
        LinearGradient(
            gradient: Gradient(stops: [
                .init(color: .white.opacity(0.2), location: 0),
                .init(color: .white.opacity(0.05), location: 0.3),
                .init(color: .clear, location: 0.5)
            ]),
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var liquidEdgeBorder: some View {
        RoundedRectangle(cornerRadius: 16)
            .strokeBorder(
                LinearGradient(
                    gradient: Gradient(stops: [
                        .init(color: .white.opacity(0.5), location: 0),
                        .init(color: .white.opacity(0.15), location: 0.4),
                        .init(color: .white.opacity(0.05), location: 1)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 1
            )
    }
}
