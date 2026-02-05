import SwiftUI

extension View {
    func glassBackground() -> some View {
        self
            .background(Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: Color.black.opacity(0.25), radius: 30, x: 0, y: 15)
    }
}
