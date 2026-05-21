import SwiftUI
import Lottie

/// SwiftUI wrapper for Lottie animations on macOS.
struct LottieAnimationView: NSViewRepresentable {
    let name: String
    var loopMode: LottieLoopMode = .loop
    var speed: CGFloat = 1.0
    var contentMode: LottieContentMode = .scaleAspectFit

    func makeNSView(context: Context) -> NSView {
        let container = NSView(frame: .zero)
        container.wantsLayer = true
        let animationView = Lottie.LottieAnimationView()
        animationView.animation = LottieAnimation.named(name)
        animationView.loopMode = loopMode
        animationView.animationSpeed = speed
        animationView.contentMode = contentMode
        animationView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(animationView)
        NSLayoutConstraint.activate([
            animationView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            animationView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            animationView.topAnchor.constraint(equalTo: container.topAnchor),
            animationView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        animationView.play()
        return container
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        guard let av = nsView.subviews.first as? Lottie.LottieAnimationView else { return }
        if !av.isAnimationPlaying {
            av.play()
        }
    }
}
