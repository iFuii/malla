import SwiftUI

extension View {
    /// Creation and deletion show brief feedback without blocking navigation.
    func luggageSuccessAlert(
        isPresented: Binding<Bool>, message: String, automatic: Bool = true,
        onDismiss: @escaping () -> Void = {}
    ) -> some View {
        overlay {
            if automatic && isPresented.wrappedValue {
                TimedSuccessAlert(message: message)
                    .allowsHitTesting(false)
                    .task(id: message) {
                        AccessibilityNotification.Announcement(message).post()
                        do {
                            try await Task.sleep(for: .seconds(2))
                        } catch {
                            return
                        }
                        guard isPresented.wrappedValue else { return }
                        isPresented.wrappedValue = false
                        onDismiss()
                    }
            }
        }
        .alert("Tudo certo", isPresented: Binding(
            get: { !automatic && isPresented.wrappedValue },
            set: { if !automatic { isPresented.wrappedValue = $0 } }
        )) {
            Button("OK", action: onDismiss)
        } message: {
            Text(message)
        }
    }
}

/// Keep the card square as Dynamic Type and the available space change.
private struct TimedSuccessAlert: View {
    let message: String
    @ScaledMetric private var preferredSide: CGFloat = 192

    var body: some View {
        GeometryReader { proxy in
            let side = min(preferredSide, proxy.size.width, proxy.size.height)
            ViewThatFits(in: .vertical) {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(MallaTheme.secondary)
                        .accessibilityHidden(true)
                    Text("Tudo certo").font(.headline)
                    Text(message).font(.subheadline)
                }
                .fixedSize(horizontal: false, vertical: true)
                Text(message).font(.headline).minimumScaleFactor(0.6)
            }
            .multilineTextAlignment(.center)
            .padding(16)
            .frame(width: side, height: side)
            .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
            .shadow(color: .black.opacity(0.15), radius: 18, y: 6)
            .accessibilityElement(children: .combine)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(16)
    }
}
