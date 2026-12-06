import SwiftUI
import UIKit

struct ExercisePictureSection: View {
    let exercise: Exercise
    var body: some View {
        if let picture = UIImage(named: exercise.id) {
            Section("Position pictures") {
                Image(uiImage: picture)
                    .resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 260)
                    .accessibilityLabel("\(exercise.name): setup on the left, movement or hold on the right")
                    .accessibilityIdentifier("exercise-position-picture")
                HStack { Text("Start / setup"); Spacer(); Text("Move / hold") }.font(.caption).foregroundStyle(.secondary)
                if exercise.id == "dead_bug" || exercise.id == "bird_dog" {
                    Text("Leg-only option shown. The opposite-arm reach in the instructions is optional.").font(.caption)
                }
                NavigationLink("Enlarge picture") { ExercisePicturePage(exercise: exercise, picture: picture) }
                    .accessibilityIdentifier("enlarge-exercise-picture")
                Text("Position reference · use the technique and comfort cues below. The illustration is not a target for your range of motion.").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }
}

struct ExercisePicturePage: View {
    let exercise: Exercise
    let picture: UIImage
    var body: some View {
        VStack(spacing: 8) {
            Text("Setup on the left · movement / hold on the right").font(.caption)
            ZoomableExercisePicture(image: picture)
            Text("Pinch to zoom · drag to move around the picture").font(.caption).foregroundStyle(.secondary)
        }.padding(12).background(.white).navigationTitle(exercise.name).navigationBarTitleDisplayMode(.inline)
    }
}

struct ZoomableExercisePicture: UIViewRepresentable {
    let image: UIImage
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> PictureScrollView {
        let view = PictureScrollView()
        view.delegate = context.coordinator
        view.pictureView.image = image
        view.pictureView.isAccessibilityElement = true
        view.pictureView.accessibilityTraits = .image
        view.pictureView.accessibilityLabel = "Exercise position picture; pinch to zoom"
        view.pictureView.accessibilityIdentifier = "enlarged-exercise-position-picture"
        view.backgroundColor = .white
        view.bouncesZoom = true
        return view
    }
    func updateUIView(_ view: PictureScrollView, context: Context) {
        if view.pictureView.image !== image { view.pictureView.image = image; view.lastSize = .zero; view.setNeedsLayout() }
    }
    final class Coordinator: NSObject, UIScrollViewDelegate {
        func viewForZooming(in scrollView: UIScrollView) -> UIView? { (scrollView as? PictureScrollView)?.pictureView }
        func scrollViewDidZoom(_ scrollView: UIScrollView) { (scrollView as? PictureScrollView)?.centerPicture() }
    }
}

final class PictureScrollView: UIScrollView {
    let pictureView = UIImageView()
    var lastSize = CGSize.zero
    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(pictureView)
        pictureView.contentMode = .scaleAspectFit
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0, let image = pictureView.image, image.size.width > 0, image.size.height > 0 else { return }
        if lastSize != bounds.size {
            lastSize = bounds.size
            setZoomScale(1, animated: false)
            pictureView.frame = CGRect(origin: .zero, size: image.size)
            contentSize = image.size
            let fit = min(bounds.width / image.size.width, bounds.height / image.size.height)
            minimumZoomScale = fit
            maximumZoomScale = fit * 5
            setZoomScale(fit, animated: false)
        }
        centerPicture()
    }
    func centerPicture() {
        let horizontal = max(0, (bounds.width - contentSize.width) / 2)
        let vertical = max(0, (bounds.height - contentSize.height) / 2)
        let insets = UIEdgeInsets(top: vertical, left: horizontal, bottom: vertical, right: horizontal)
        if contentInset != insets { contentInset = insets }
    }
}
