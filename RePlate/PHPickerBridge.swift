import SwiftUI
import PhotosUI

/// UIKit view that overrides hitTest to strictly enforce a maximum tap height.
/// iOS 26 extends SwiftUI gesture regions beyond view bounds, but UIKit's
/// hitTest executes before SwiftUI's gesture routing, so returning nil here
/// lets touches outside [0, tapHeight] fall through to views below (e.g. TextField).
final class _BoundedTapView: UIView {
    var tapHeight: CGFloat = 120

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard point.y >= 0 && point.y <= tapHeight else { return nil }
        return super.hitTest(point, with: event)
    }
}

/// Drop-in replacement for the old SwiftUI ExactTapZone.
/// Uses UIKit hitTest instead of SwiftUI gestures so iOS 26's extended
/// gesture-routing zone cannot reach views below the declared height.
/// cancelsTouchesInView=false lets the underlying TextField receive its tap.
struct LogoTapZone: UIViewRepresentable {
    var height: CGFloat
    var onTap: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onTap: onTap) }

    func makeUIView(context: Context) -> _BoundedTapView {
        let view = _BoundedTapView()
        view.tapHeight = height
        view.backgroundColor = .clear
        view.isOpaque = false
        let gr = UITapGestureRecognizer(target: context.coordinator,
                                        action: #selector(Coordinator.tapped))
        gr.cancelsTouchesInView = false
        view.addGestureRecognizer(gr)
        return view
    }

    func updateUIView(_ uiView: _BoundedTapView, context: Context) {
        uiView.tapHeight = height
        context.coordinator.onTap = onTap
    }

    final class Coordinator: NSObject {
        var onTap: () -> Void
        init(onTap: @escaping () -> Void) { self.onTap = onTap }
        @objc func tapped() { DispatchQueue.main.async { self.onTap() } }
    }
}

/// Wraps PHPickerViewController to bypass the iOS 26 SwiftUI PhotosPicker
/// gesture region bug. Present as a .sheet(isPresented:) and receive
/// selected UIImages in the onSelect callback (runs on main thread).
struct PHPickerBridge: UIViewControllerRepresentable {
    var selectionLimit: Int = 1
    var onSelect: ([UIImage]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onSelect: onSelect) }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.selectionLimit = selectionLimit
        config.filter = .images
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onSelect: ([UIImage]) -> Void
        init(onSelect: @escaping ([UIImage]) -> Void) { self.onSelect = onSelect }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard !results.isEmpty else { return }
            let group = DispatchGroup()
            var images: [UIImage] = Array(repeating: UIImage(), count: results.count)
            for (i, result) in results.enumerated() {
                group.enter()
                result.itemProvider.loadObject(ofClass: UIImage.self) { object, _ in
                    if let image = object as? UIImage { images[i] = image }
                    group.leave()
                }
            }
            group.notify(queue: .main) { [weak self] in
                self?.onSelect(images.filter { $0.size != .zero })
            }
        }
    }
}
