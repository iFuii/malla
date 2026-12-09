//
//  Banner.swift
//  Malla
//

import SwiftUI

/// Informative banner card displaying an illustration alongside a title and subtitle.
///
/// Adapts between horizontal and vertical layouts via ``AdaptiveStack`` for Dynamic Type support.
struct Banner: View {
    let title: String
    let subtitle: String
    let imageName: String
    let color: Color

    var body: some View {
        AdaptiveStack(spacing: 20) {
            Image(imageName).resizable().scaledToFit().frame(width: 90, height: 90)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.serif(24)).foregroundStyle(MallaTheme.secondaryText)
                Text(subtitle).font(.jakarta(14)).foregroundStyle(MallaTheme.secondaryText)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(MallaTheme.margin)
        .frame(maxWidth: .infinity, minHeight: 128, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(color))
    }
}
