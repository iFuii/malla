//  Created by Felipe Colares Cardoso on 03/12/26.
//
//
//  SplashView.swift
//  Malla
//
//  Tela de abertura.
//

import SwiftUI
import UIKit
import ImageIO

/// Tela de abertura do app.
///
/// Camada **Interface Adapters / Controllers**. Puramente visual: não conhece
/// presenters nem navegação.
///
/// Exibe um GIF animado (com fundo transparente) centralizado, toca uma única vez
/// e faz um fade out ao terminar, avisando quem a criou via `onFinished`.
/// O arquivo deve se chamar `splash.gif` e estar no target do app
/// (arraste para o Xcode marcando "Add to targets: Malla").
struct SplashView: View {

    /// Nome do arquivo GIF (sem extensão) incluído no bundle do app.
    private let gifName = "splash"

    /// Duração do fade out ao final do GIF.
    private let fadeDuration: Double = 0.5

    /// Chamado depois que o fade out termina (use para trocar de tela).
    var onFinished: (() -> Void)? = nil

    @State private var opacity: Double = 1
    @State private var didFinish = false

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
                    DispatchQueue.main.asyncAfter(deadline: .now() + fadeDuration) {
                        onFinished?()
                    }
                }
                .frame(width: proxy.size.width * 1.4, height: proxy.size.height * 1.1)
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
        }
        .opacity(opacity)
    }
}

// MARK: - GIF animado

/// Renderiza um GIF animado usando `UIImageView`, preservando a transparência.
/// Toca uma única vez, congela no último frame e avisa via `onFinished`.
private struct AnimatedGIFView: UIViewRepresentable {

    let name: String
    let onFinished: () -> Void

    func makeUIView(context: Context) -> UIImageView {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.backgroundColor = .clear
        imageView.isOpaque = false
        imageView.clipsToBounds = true
        // Deixa o SwiftUI controlar o tamanho (o GIF não impõe seu tamanho original).
        imageView.setContentHuggingPriority(.defaultLow, for: .horizontal)
        imageView.setContentHuggingPriority(.defaultLow, for: .vertical)
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)

        guard let gif = GIFLoader.load(named: name) else {
            // Sem GIF: não trava a splash, finaliza logo.
            DispatchQueue.main.async { onFinished() }
            return imageView
        }

        imageView.image = gif.animatedImage
        imageView.animationRepeatCount = 1   // toca apenas uma vez
        imageView.startAnimating()

        // Ao terminar, congela no último frame (evita voltar ao primeiro)
        // e avisa a SplashView para iniciar o fade out.
        DispatchQueue.main.asyncAfter(deadline: .now() + gif.duration) {
            imageView.stopAnimating()
            imageView.image = gif.lastFrame
            onFinished()
        }

        return imageView
    }

    // Não reinicia a animação aqui, senão ela tocaria de novo.
    func updateUIView(_ uiView: UIImageView, context: Context) {}
}

private enum GIFLoader {

    struct Result {
        let animatedImage: UIImage
        let lastFrame: UIImage
        let duration: TimeInterval
    }

    /// Carrega `name.gif` do bundle e devolve a imagem animada, o último frame
    /// e a duração total.
    static func load(named name: String) -> Result? {
        guard
            let url = Bundle.main.url(forResource: name, withExtension: "gif"),
            let data = try? Data(contentsOf: url),
            let source = CGImageSourceCreateWithData(data as CFData, nil)
        else { return nil }

        let count = CGImageSourceGetCount(source)
        guard count > 0 else { return nil }

        var frames: [UIImage] = []
        var totalDuration: TimeInterval = 0

        for index in 0..<count {
            guard let cgImage = CGImageSourceCreateImageAtIndex(source, index, nil) else { continue }
            frames.append(UIImage(cgImage: cgImage))
            totalDuration += frameDuration(source: source, index: index)
        }

        guard let last = frames.last else { return nil }

        let animated = frames.count == 1
            ? last
            : (UIImage.animatedImage(with: frames, duration: totalDuration) ?? last)

        return Result(animatedImage: animated, lastFrame: last, duration: totalDuration)
    }

    private static func frameDuration(source: CGImageSource, index: Int) -> TimeInterval {
        let defaultDelay = 0.1
        guard
            let props = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
            let gif = props[kCGImagePropertyGIFDictionary] as? [CFString: Any]
        else { return defaultDelay }

        let unclamped = gif[kCGImagePropertyGIFUnclampedDelayTime] as? Double
        let clamped = gif[kCGImagePropertyGIFDelayTime] as? Double
        let delay = unclamped ?? clamped ?? defaultDelay
        return delay < 0.011 ? defaultDelay : delay
    }
}

#Preview {
    SplashView()
}
