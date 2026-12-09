//
//  PackingDoneView.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//
//
//  PackingDoneView.swift
//  Malla
//
//  Tela exibida ao concluir a lista de ida ("Boa Viagem!").
//

import SwiftUI
import UIKit
import ImageIO

/// Displays the completion screen shown after the outbound packing checklist is finished.
struct PackingDoneView: View {
    @Environment(Coordinator.self)
    private var coordinator

    @Environment(\.colorScheme)
    private var colorScheme

    /// The final animation asset that matches the current color scheme.
    private var finalGIFName: String {
        colorScheme == .dark
            ? "splashFinalDark"
            : "splashFinalLight"
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            Spacer()
            FinalGIFView(name: finalGIFName)
                .id(finalGIFName)
                .frame(width: 340, height: 340)
                .accessibilityHidden(true)
                .padding(.bottom, -82)
            
            
            Text("Boa Viagem!")
                .font(.serif(30))
                .foregroundStyle(MallaTheme.TitleGreen)
                .padding(.bottom, 15)

            Text("Quando chegar a hora de voltar, vamos lembrar você dos itens que precisa levar para não deixar nada para trás!")
                .font(.jakarta(14))
                .foregroundStyle(MallaTheme.TitleGreen)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.bottom, 80)
            
            Spacer()
            Spacer()

            PrimaryButton("Prosseguir") {
                coordinator.popToRoot()
            }
            .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity)
        .background(MallaTheme.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
    }
}

// MARK: - Standalone GIF Player

/// Displays a bundled GIF once and holds its final frame after playback.
private struct FinalGIFView: UIViewRepresentable {
    /// The GIF asset name, without its `.gif` extension.
    let name: String

    func makeUIView(context: Context) -> UIImageView {
        let imageView = UIImageView()
        imageView.contentMode = .center
        imageView.backgroundColor = .clear

        guard let gif = FinalGIFLoader.load(named: name) else {
            return imageView
        }

        imageView.image = gif.animatedImage
        imageView.animationRepeatCount = 1
        imageView.startAnimating()

        DispatchQueue.main.asyncAfter(deadline: .now() + gif.duration) {
            [weak imageView] in

            imageView?.stopAnimating()
            imageView?.image = gif.lastFrame
        }

        return imageView
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {}
}

/// Loads GIF frames and playback timing from the app bundle.
private enum FinalGIFLoader {
    /// The decoded animation, its final frame, and its total playback duration.
    struct LoadedGIF {
        let animatedImage: UIImage
        let lastFrame: UIImage
        let duration: TimeInterval
    }

    /// Loads and decodes a bundled GIF by asset name.
    ///
    /// - Parameter name: The GIF asset name, without its `.gif` extension.
    /// - Returns: The decoded animation and final frame, or `nil` if loading fails.
    static func load(named name: String) -> LoadedGIF? {
        guard
            let url = Bundle.main.url(forResource: name, withExtension: "gif"),
            let data = try? Data(contentsOf: url),
            let source = CGImageSourceCreateWithData(data as CFData, nil)
        else {
            return nil
        }

        var frames: [UIImage] = []
        var duration: TimeInterval = 0

        for index in 0..<CGImageSourceGetCount(source) {
            guard let cgImage = CGImageSourceCreateImageAtIndex(source, index, nil) else {
                continue
            }

            frames.append(UIImage(cgImage: cgImage))
            duration += frameDuration(source: source, index: index)
        }

        guard let lastFrame = frames.last else {
            return nil
        }

        let animatedImage = UIImage.animatedImage(
            with: frames,
            duration: duration
        ) ?? lastFrame

        return LoadedGIF(
            animatedImage: animatedImage,
            lastFrame: lastFrame,
            duration: duration
        )
    }

    /// Returns the display duration of a GIF frame.
    ///
    /// - Parameters:
    ///   - source: The image source containing the GIF.
    ///   - index: The index of the frame to inspect.
    /// - Returns: The frame duration in seconds, using a fallback when metadata is missing.
    private static func frameDuration(
        source: CGImageSource,
        index: Int
    ) -> TimeInterval {
        guard
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil)
                as? [CFString: Any],
            let gifProperties = properties[kCGImagePropertyGIFDictionary]
                as? [CFString: Any]
        else {
            return 0.1
        }

        let unclamped = gifProperties[kCGImagePropertyGIFUnclampedDelayTime] as? Double
        let clamped = gifProperties[kCGImagePropertyGIFDelayTime] as? Double

        return max(unclamped ?? clamped ?? 0.1, 0.02)
    }
}

#Preview {
    PackingDoneView()
        .environment(Coordinator())
}
