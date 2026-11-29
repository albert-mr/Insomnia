import AppKit
import SwiftUI

/// Fork (albert-mr): the eye as an AppKit template image, so the menu bar
/// tints and dims it like the system's own icons (grey on an inactive
/// display). SwiftUI-drawn content is never dimmed there. The blink is a
/// few pre-rendered frames of `EyeMarkView(progress:)`.
struct NativeEyeView: View {
    let isRunning: Bool
    let reduceMotion: Bool
    @State private var progress: CGFloat?

    // ponytail: 10 frames over ~0.3 s; more frames if it ever looks steppy
    static let frameCount = 10
    static let frameInterval: Duration = .milliseconds(30)

    @MainActor static let frames: [NSImage] = (0...frameCount).map { i in
        let view = EyeMarkView(progress: CGFloat(i) / CGFloat(frameCount))
            .frame(width: 20, height: 20)
            .environment(\.colorScheme, .light)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        let image = renderer.nsImage ?? NSImage(size: NSSize(width: 20, height: 20))
        image.isTemplate = true
        return image
    }

    var body: some View {
        let shown = progress ?? (isRunning ? 1 : 0)
        TemplateImage(image: Self.frames[Int((shown * CGFloat(Self.frameCount)).rounded())])
            .frame(width: 20, height: 20)
            .task(id: isRunning) {
                let target: CGFloat = isRunning ? 1 : 0
                guard !reduceMotion, let from = progress else { progress = target; return }
                let step = 1 / CGFloat(Self.frameCount) * (target > from ? 1 : -1)
                var p = from
                while abs(target - p) > 0.001 {
                    p = target > from ? min(target, p + step) : max(target, p + step)
                    progress = p
                    try? await Task.sleep(for: Self.frameInterval)
                    if Task.isCancelled { return }
                }
            }
    }
}

private struct TemplateImage: NSViewRepresentable {
    let image: NSImage
    func makeNSView(context: Context) -> NSImageView {
        let view = NSImageView(image: image)
        view.imageScaling = .scaleNone
        return view
    }
    func updateNSView(_ view: NSImageView, context: Context) {
        if view.image !== image { view.image = image }
    }
}
