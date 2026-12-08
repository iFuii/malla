
import SwiftUI
import UIKit
import ImageIO

/// Tela de abertura do app.
///
/// Camada Interface Adapters / Controllers.
/// Puramente visual: não conhece presenters nem navegação.
///
/// Exibe um GIF diferente conforme a aparência do sistema,
/// toca uma única vez e faz fade out ao terminar.
struct SplashView: View {

    @Environment(\.colorScheme) private var colorScheme

    /// Duração do fade out ao final do GIF.
    private let fadeDuration: Double = 0.5

    /// Chamado depois que o fade out termina.
    var onFinished: (() -> Void)? = nil

    @State private var opacity: Double = 1
    @State private var didFinish = false

    /// Seleciona o GIF conforme o tema atual.
    private var gifName: String {
        colorScheme == .dark ? "splashDark" : "splash"
    }

    var body: some View {
        ZStack {

            MallaTheme.background
                .ignoresSafeArea()

            GeometryReader { proxy in

                AnimatedGIFView(name: gifName) {

                    guard !didFinish else { return }

                    didFinish = true

                    withAnimation(.easeOut(duration: fadeDuration)) {
                        opacity = 0
                    }

                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + fadeDuration
                    ) {
                        onFinished?()
                    }
                }
                .frame(
                    width: proxy.size.width * 1.4,
                    height: proxy.size.height * 1.1
                )
                .position(
                    x: proxy.size.width / 2,
                    y: proxy.size.height / 2
                )
            }
        }
        .opacity(opacity)
    }
}

// MARK: - GIF animado

/// Renderiza um GIF usando UIImageView.
/// Toca uma única vez e congela no último frame.
private struct AnimatedGIFView: UIViewRepresentable {

    let name: String
    let onFinished: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIImageView {

        let imageView = UIImageView()

        imageView.contentMode = .scaleAspectFit
        imageView.backgroundColor = .clear
        imageView.isOpaque = false
        imageView.clipsToBounds = true

        imageView.setContentHuggingPriority(
            .defaultLow,
            for: .horizontal
        )

        imageView.setContentHuggingPriority(
            .defaultLow,
            for: .vertical
        )

        imageView.setContentCompressionResistancePriority(
            .defaultLow,
            for: .horizontal
        )

        imageView.setContentCompressionResistancePriority(
            .defaultLow,
            for: .vertical
        )

        context.coordinator.configure(
            imageView: imageView,
            name: name,
            onFinished: onFinished
        )

        return imageView
    }

    func updateUIView(
        _ uiView: UIImageView,
        context: Context
    ) {

        context.coordinator.onFinished = onFinished

        // Só recarrega se o tema alterar o nome do GIF.
        guard context.coordinator.currentName != name else {
            return
        }

        context.coordinator.configure(
            imageView: uiView,
            name: name,
            onFinished: onFinished
        )
    }

    // MARK: Coordinator

    final class Coordinator {

        var currentName: String?
        var onFinished: () -> Void = {}

        private var finishWorkItem: DispatchWorkItem?

        func configure(
            imageView: UIImageView,
            name: String,
            onFinished: @escaping () -> Void
        ) {

            finishWorkItem?.cancel()
            finishWorkItem = nil

            imageView.stopAnimating()
            imageView.animationImages = nil
            imageView.image = nil

            currentName = name
            self.onFinished = onFinished

            guard let gif = GIFLoader.load(named: name) else {

                DispatchQueue.main.async { [weak self] in
                    self?.onFinished()
                }

                return
            }

            imageView.image = gif.animatedImage
            imageView.animationRepeatCount = 1
            imageView.startAnimating()

            let workItem = DispatchWorkItem {
                [weak self, weak imageView] in

                guard let self, let imageView else {
                    return
                }

                imageView.stopAnimating()
                imageView.animationImages = nil
                imageView.image = gif.lastFrame

                self.onFinished()
            }

            finishWorkItem = workItem

            DispatchQueue.main.asyncAfter(
                deadline: .now() + gif.duration,
                execute: workItem
            )
        }
    }
}

// MARK: - GIF Loader

private enum GIFLoader {

    struct Result {
        let animatedImage: UIImage
        let lastFrame: UIImage
        let duration: TimeInterval
    }

    /// Carrega o GIF do bundle e devolve a animação,
    /// o último frame e a duração total.

    static func load(named name: String) -> Result? {

        guard
            let url = Bundle.main.url(
                forResource: name,
                withExtension: "gif"
            ),
            let data = try? Data(contentsOf: url),
            let source = CGImageSourceCreateWithData(
                data as CFData,
                nil
            )
        else {
            return nil
        }

        let count = CGImageSourceGetCount(source)

        guard count > 0 else {
            return nil
        }

        var frames: [UIImage] = []
        var totalDuration: TimeInterval = 0

        for index in 0..<count {

            guard let cgImage = CGImageSourceCreateImageAtIndex(
                source,
                index,
                nil
            ) else {
                continue
            }

            frames.append(UIImage(cgImage: cgImage))

            totalDuration += frameDuration(
                source: source,
                index: index
            )
        }

        guard let last = frames.last else {
            return nil
        }

        let animated = frames.count == 1
            ? last
            : (
                UIImage.animatedImage(
                    with: frames,
                    duration: totalDuration
                ) ?? last
            )

        return Result(
            animatedImage: animated,
            lastFrame: last,
            duration: totalDuration
        )
    }

    private static func frameDuration(
        source: CGImageSource,
        index: Int
    ) -> TimeInterval {

        let defaultDelay = 0.1

        guard
            let props = CGImageSourceCopyPropertiesAtIndex(
                source,
                index,
                nil
            ) as? [CFString: Any],

            let gif = props[kCGImagePropertyGIFDictionary]
                as? [CFString: Any]

        else {
            return defaultDelay
        }

        let unclamped = gif[
            kCGImagePropertyGIFUnclampedDelayTime
        ] as? Double

        let clamped = gif[
            kCGImagePropertyGIFDelayTime
        ] as? Double

        let delay = unclamped ?? clamped ?? defaultDelay

        return delay < 0.011 ? defaultDelay : delay
    }
}

#Preview {
    SplashView()
}
