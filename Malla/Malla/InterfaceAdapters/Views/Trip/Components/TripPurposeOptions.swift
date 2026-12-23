import SwiftUI

/// Shows the selected purpose with the same outline in both reading and editing modes.
struct TripPurposeOptions: View {
    let selection: TripType?
    var onSelect: ((TripType) -> Void)?

    var body: some View {
        AdaptiveStack(spacing: MallaTheme.margin) {
            ForEach(TripType.allCases) { reason in
                if let onSelect {
                    Button { onSelect(reason) } label: { option(reason) }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selection == reason ? .isSelected : [])
                } else {
                    option(reason)
                        .accessibilityAddTraits(selection == reason ? .isSelected : [])
                }
            }
        }
    }

    private func option(_ reason: TripType) -> some View {
        let isOn = selection == reason
        return Text(reason.rawValue).font(.jakarta(14, weight: isOn ? .bold : .medium))
            .foregroundStyle(isOn ? Color.white : MallaTheme.primary)
            .frame(maxWidth: .infinity).frame(minHeight: 44)
            .background(Capsule().fill(isOn ? MallaTheme.primary : MallaTheme.tertiary))
            .overlay {
                if isOn {
                    Capsule()
                        .stroke(MallaTheme.secondary, lineWidth: 1.5)
                        .padding(-3)
                        .allowsHitTesting(false)
                }
            }
    }
}
