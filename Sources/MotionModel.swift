import Foundation
import SwiftUI
import UniformTypeIdentifiers

enum MotionLayerKind: String, Codable, CaseIterable, Identifiable {
    case shape
    case text

    var id: String { rawValue }
}

struct MotionTransform: Codable, Equatable {
    var x: Double = 0
    var y: Double = 0
    var scale: Double = 1
    var rotation: Double = 0

    static let identity = MotionTransform()

    func interpolated(to other: MotionTransform, amount: Double) -> MotionTransform {
        MotionTransform(
            x: x + (other.x - x) * amount,
            y: y + (other.y - y) * amount,
            scale: scale + (other.scale - scale) * amount,
            rotation: rotation + (other.rotation - rotation) * amount
        )
    }
}

struct MotionKeyframe: Codable, Identifiable, Equatable {
    var id = UUID()
    var time: Double
    var transform: MotionTransform
}

struct MotionLayer: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var kind: MotionLayerKind
    var content: String
    var colorHex: UInt32
    var isVisible = true
    var baseTransform = MotionTransform.identity
    var keyframes: [MotionKeyframe] = []

    func transform(at time: Double) -> MotionTransform {
        let frames = keyframes.sorted { $0.time < $1.time }
        guard let first = frames.first else { return baseTransform }
        guard time > first.time else { return first.transform }
        guard let last = frames.last, time < last.time else { return frames.last?.transform ?? baseTransform }

        guard let upperIndex = frames.firstIndex(where: { $0.time >= time }), upperIndex > 0 else {
            return baseTransform
        }
        let lower = frames[upperIndex - 1]
        let upper = frames[upperIndex]
        let span = max(upper.time - lower.time, .leastNonzeroMagnitude)
        let amount = (time - lower.time) / span
        return lower.transform.interpolated(to: upper.transform, amount: amount)
    }
}

struct MotionProject: Codable {
    var title: String
    var duration: Double
    var layers: [MotionLayer]

    static let starter = MotionProject(
        title: "NIGHT SIGNAL",
        duration: 5,
        layers: [
            MotionLayer(
                name: "Glow shape",
                kind: .shape,
                content: "",
                colorHex: 0xF47D55,
                baseTransform: MotionTransform(x: 0, y: 0.02, scale: 1.2)
            ),
            MotionLayer(
                name: "Title",
                kind: .text,
                content: "NIGHT\nSIGNAL",
                colorHex: 0xF4EEE5,
                baseTransform: MotionTransform(x: 0, y: -0.08, scale: 1, rotation: -4),
                keyframes: [
                    MotionKeyframe(time: 0, transform: MotionTransform(x: -0.18, y: 0.16, scale: 0.78, rotation: -9)),
                    MotionKeyframe(time: 2.5, transform: MotionTransform(x: 0, y: -0.08, scale: 1, rotation: -4)),
                    MotionKeyframe(time: 5, transform: MotionTransform(x: 0.12, y: -0.22, scale: 1.12, rotation: 2))
                ]
            ),
            MotionLayer(
                name: "Subtitle",
                kind: .text,
                content: "A CITY IN MOTION",
                colorHex: 0xE2A77B,
                baseTransform: MotionTransform(x: 0, y: 0.27, scale: 1)
            )
        ]
    )
}

@MainActor
final class MotionEditorStore: ObservableObject {
    @Published var project = MotionProject.starter
    @Published var selectedLayerID: UUID?
    @Published var playhead = 0.0
    @Published var isPlaying = false

    private var playbackTimer: Timer?

    init() {
        selectedLayerID = project.layers.first(where: { $0.name == "Title" })?.id
    }

    var selectedLayer: MotionLayer? {
        project.layers.first(where: { $0.id == selectedLayerID })
    }

    func addLayer(_ kind: MotionLayerKind) {
        let number = project.layers.filter { $0.kind == kind }.count + 1
        let layer = MotionLayer(
            name: kind == .text ? "Text \(number)" : "Shape \(number)",
            kind: kind,
            content: kind == .text ? "NEW TITLE" : "",
            colorHex: kind == .text ? 0xF4EEE5 : 0x67C7B7,
            baseTransform: MotionTransform(x: 0, y: 0, scale: 1)
        )
        project.layers.append(layer)
        selectedLayerID = layer.id
    }

    func selectLayer(_ id: UUID) {
        selectedLayerID = id
    }

    func toggleVisibility(_ id: UUID) {
        guard let index = project.layers.firstIndex(where: { $0.id == id }) else { return }
        project.layers[index].isVisible.toggle()
    }

    func updateSelectedContent(_ content: String) {
        guard let index = project.layers.firstIndex(where: { $0.id == selectedLayerID }) else { return }
        project.layers[index].content = content
    }

    func updateSelectedColor(_ colorHex: UInt32) {
        guard let index = project.layers.firstIndex(where: { $0.id == selectedLayerID }) else { return }
        project.layers[index].colorHex = colorHex
    }

    func toggleKeyframe() {
        guard let index = project.layers.firstIndex(where: { $0.id == selectedLayerID }) else { return }
        let existing = project.layers[index].keyframes.firstIndex {
            abs($0.time - playhead) < 0.025
        }
        if let existing {
            project.layers[index].keyframes.remove(at: existing)
        } else {
            let transform = project.layers[index].transform(at: playhead)
            project.layers[index].keyframes.append(
                MotionKeyframe(time: playhead, transform: transform)
            )
        }
    }

    func updateSelectedTransform(_ keyPath: WritableKeyPath<MotionTransform, Double>, value: Double) {
        guard let index = project.layers.firstIndex(where: { $0.id == selectedLayerID }) else { return }
        var transform = project.layers[index].transform(at: playhead)
        transform[keyPath: keyPath] = value

        if let frameIndex = project.layers[index].keyframes.firstIndex(where: {
            abs($0.time - playhead) < 0.025
        }) {
            project.layers[index].keyframes[frameIndex].transform = transform
        } else if !project.layers[index].keyframes.isEmpty {
            project.layers[index].keyframes.append(
                MotionKeyframe(time: playhead, transform: transform)
            )
        } else {
            project.layers[index].baseTransform = transform
        }
    }

    func togglePlayback() {
        isPlaying.toggle()
        playbackTimer?.invalidate()
        guard isPlaying else { return }
        playbackTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            if self.playhead + 1.0 / 30.0 >= self.project.duration {
                self.playhead = 0
            } else {
                self.playhead += 1.0 / 30.0
            }
        }
    }

    func stopPlayback() {
        playbackTimer?.invalidate()
        playbackTimer = nil
        isPlaying = false
    }
}

struct MotionProjectDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var project: MotionProject

    init(project: MotionProject) {
        self.project = project
    }

    init(configuration: ReadConfiguration) throws {
        guard let contents = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        project = try JSONDecoder().decode(MotionProject.self, from: contents)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let contents = try JSONEncoder().encode(project)
        return FileWrapper(regularFileWithContents: contents)
    }
}
