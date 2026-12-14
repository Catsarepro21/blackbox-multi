import SwiftUI
import UIKit

@MainActor
private final class WindowGestureAnchorView: UIView {
    private weak var attachedWindow: UIWindow?
    private var recognizer: UIGestureRecognizer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func install(recognizer: UIGestureRecognizer) {
        if self.recognizer !== recognizer {
            detachRecognizer()
            self.recognizer = recognizer
        }
        attachIfPossible()
    }

    func detachRecognizer() {
        if let recognizer, let attachedWindow {
            attachedWindow.removeGestureRecognizer(recognizer)
        }
        attachedWindow = nil
    }

    override func willMove(toWindow newWindow: UIWindow?) {
        super.willMove(toWindow: newWindow)
        if newWindow == nil {
            detachRecognizer()
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        attachIfPossible()
    }

    private func attachIfPossible() {
        guard let window, let recognizer else { return }
        if attachedWindow === window {
            return
        }
        detachRecognizer()
        window.addGestureRecognizer(recognizer)
        attachedWindow = window
    }
}

// MARK: - Two-Finger Long Press

private struct TwoFingerLongPressOverlay: UIViewRepresentable {
    let minimumPressDuration: TimeInterval
    let onTrigger: @MainActor () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onTrigger: onTrigger)
    }

    func makeUIView(context: Context) -> WindowGestureAnchorView {
        let view = WindowGestureAnchorView(frame: .zero)
        let recognizer = UILongPressGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleLongPress(_:))
        )
        recognizer.numberOfTouchesRequired = 2
        recognizer.minimumPressDuration = minimumPressDuration
        recognizer.cancelsTouchesInView = false
        recognizer.delaysTouchesBegan = false
        recognizer.delaysTouchesEnded = false
        recognizer.delegate = context.coordinator
        context.coordinator.recognizer = recognizer
        view.install(recognizer: recognizer)
        return view
    }

    func updateUIView(_ uiView: WindowGestureAnchorView, context: Context) {
        context.coordinator.onTrigger = onTrigger
        if let recognizer = context.coordinator.recognizer {
            recognizer.minimumPressDuration = minimumPressDuration
            uiView.install(recognizer: recognizer)
        }
    }

    static func dismantleUIView(_ uiView: WindowGestureAnchorView, coordinator: Coordinator) {
        uiView.detachRecognizer()
        coordinator.recognizer = nil
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onTrigger: @MainActor () -> Void
        var recognizer: UILongPressGestureRecognizer?

        init(onTrigger: @escaping @MainActor () -> Void) {
            self.onTrigger = onTrigger
        }

        @objc func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
            guard gesture.state == .began else { return }
            onTrigger()
        }

        nonisolated func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}

struct TwoFingerLongPressModifier: ViewModifier {
    var minimumPressDuration: TimeInterval = 0.75
    let onTrigger: @MainActor () -> Void

    func body(content: Content) -> some View {
        content
            .overlay {
                TwoFingerLongPressOverlay(
                    minimumPressDuration: minimumPressDuration,
                    onTrigger: onTrigger
                )
                .allowsHitTesting(false)
            }
    }
}

extension View {
    func onTwoFingerLongPress(
        minimumPressDuration: TimeInterval = 0.75,
        perform action: @escaping @MainActor () -> Void
    ) -> some View {
        modifier(
            TwoFingerLongPressModifier(
                minimumPressDuration: minimumPressDuration,
                onTrigger: action
            )
        )
    }
}

// MARK: - Three-Finger Swipe Down (DEBUG)

#if DEBUG
private struct ThreeFingerSwipeDownOverlay: UIViewRepresentable {
    let onTrigger: @MainActor () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onTrigger: onTrigger)
    }

    func makeUIView(context: Context) -> WindowGestureAnchorView {
        let view = WindowGestureAnchorView(frame: .zero)
        let recognizer = UISwipeGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleSwipe(_:))
        )
        recognizer.numberOfTouchesRequired = 3
        recognizer.direction = .down
        recognizer.cancelsTouchesInView = false
        recognizer.delaysTouchesBegan = false
        recognizer.delaysTouchesEnded = false
        recognizer.delegate = context.coordinator
        context.coordinator.recognizer = recognizer
        view.install(recognizer: recognizer)
        return view
    }

    func updateUIView(_ uiView: WindowGestureAnchorView, context: Context) {
        context.coordinator.onTrigger = onTrigger
        if let recognizer = context.coordinator.recognizer {
            uiView.install(recognizer: recognizer)
        }
    }

    static func dismantleUIView(_ uiView: WindowGestureAnchorView, coordinator: Coordinator) {
        uiView.detachRecognizer()
        coordinator.recognizer = nil
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onTrigger: @MainActor () -> Void
        var recognizer: UISwipeGestureRecognizer?

        init(onTrigger: @escaping @MainActor () -> Void) {
            self.onTrigger = onTrigger
        }

        @objc func handleSwipe(_ gesture: UISwipeGestureRecognizer) {
            guard gesture.state == .ended else { return }
            onTrigger()
        }

        nonisolated func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}

struct ThreeFingerSwipeDownModifier: ViewModifier {
    let onTrigger: @MainActor () -> Void

    func body(content: Content) -> some View {
        content
            .overlay {
                ThreeFingerSwipeDownOverlay(onTrigger: onTrigger)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    func onThreeFingerSwipeDown(
        perform action: @escaping @MainActor () -> Void
    ) -> some View {
        modifier(ThreeFingerSwipeDownModifier(onTrigger: action))
    }
}
#endif
