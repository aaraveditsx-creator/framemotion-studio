import SwiftUI
import UniformTypeIdentifiers

private enum StudioStyle {
    static let background = Color(hex: 0x0B1017)
    static let panel = Color(hex: 0x141C25)
    static let raised = Color(hex: 0x1B2631)
    static let muted = Color(hex: 0x8997A5)
    static let accent = Color(hex: 0xF2A46F)
    static let mint = Color(hex: 0x73D1C0)
}

struct MotionEditorView: View {
    @StateObject private var store = MotionEditorStore()
    @State private var isExporting = false
    @State private var exportError: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                ScrollView {
                    VStack(spacing: 14) {
                        CompositionPreview(store: store)
                        TimelinePanel(store: store)
                        InspectorPanel(store: store)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }
            }
            .background(StudioStyle.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .fileExporter(
            isPresented: $isExporting,
            document: MotionProjectDocument(project: store.project),
            contentType: .json,
            defaultFilename: store.project.title.replacingOccurrences(of: " ", with: "-")
        ) { result in
            if case let .failure(error) = result {
                exportError = error.localizedDescription
            }
        }
        .alert("Couldn't export project", isPresented: Binding(
            get: { exportError != nil },
            set: { if !$0 { exportError = nil } }
        )) {
            Button("OK", role: .cancel) { exportError = nil }
        } message: {
            Text(exportError ?? "")
        }
        .onDisappear {
            store.stopPlayback()
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 11)
                    .fill(StudioStyle.accent)
                    .frame(width: 38, height: 38)
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(StudioStyle.background)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("FRAME / MOTION")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .tracking(1.7)
                    .foregroundStyle(.white)
                Text("MOBILE MOTION STUDIO")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(StudioStyle.muted)
            }

            Spacer(minLength: 4)

            Menu {
                Button {
                    store.addLayer(.text)
                } label: {
                    Label("Add text layer", systemImage: "textformat")
                }
                Button {
                    store.addLayer(.shape)
                } label: {
                    Label("Add shape layer", systemImage: "square.on.circle")
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(StudioStyle.raised, in: RoundedRectangle(cornerRadius: 11))
            }
            .accessibilityLabel("Add layer")

            Button {
                isExporting = true
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(StudioStyle.background)
                    .frame(width: 38, height: 38)
                    .background(StudioStyle.accent, in: RoundedRectangle(cornerRadius: 11))
            }
            .accessibilityLabel("Export project")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(StudioStyle.background)
    }
}

private struct CompositionPreview: View {
    @ObservedObject var store: MotionEditorStore
    private let stageSize = CGSize(width: 174, height: 300)

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Label("COMPOSITION", systemImage: "viewfinder")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.2)
                    .foregroundStyle(.white)
                Spacer()
                Text("9:16  ·  30 FPS")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(StudioStyle.muted)
            }

            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(StudioStyle.panel)
                    .overlay {
                        Circle()
                            .fill(Color(hex: 0x324657).opacity(0.35))
                            .frame(width: 180, height: 180)
                            .blur(radius: 36)
                            .offset(x: 55, y: -84)
                    }

                ZStack {
                    LinearGradient(
                        colors: [Color(hex: 0x182734), Color(hex: 0x080D13), Color(hex: 0x241914)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    Circle()
                        .fill(StudioStyle.accent.opacity(0.13))
                        .frame(width: 95, height: 95)
                        .blur(radius: 28)
                        .offset(x: 35, y: -88)

                    ForEach(store.project.layers.filter(\.isVisible)) { layer in
                        LayerCanvasItem(
                            layer: layer,
                            transform: layer.transform(at: store.playhead),
                            size: stageSize,
                            isSelected: layer.id == store.selectedLayerID
                        )
                        .onTapGesture {
                            store.selectLayer(layer.id)
                        }
                    }

                    VStack {
                        HStack {
                            Circle().fill(StudioStyle.accent).frame(width: 5, height: 5)
                            Text("LIVE PREVIEW")
                                .font(.system(size: 7, weight: .black, design: .monospaced))
                                .tracking(1)
                            Spacer()
                        }
                        Spacer()
                        HStack {
                            Text("FRAME 01")
                            Spacer()
                            Image(systemName: "waveform")
                        }
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(Color.white.opacity(0.58))
                    .padding(11)
                    .allowsHitTesting(false)
                }
                .frame(width: stageSize.width, height: stageSize.height)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.white.opacity(0.17), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.45), radius: 16, y: 8)
            }
            .frame(height: 318)
        }
    }
}

private struct LayerCanvasItem: View {
    let layer: MotionLayer
    let transform: MotionTransform
    let size: CGSize
    let isSelected: Bool

    var body: some View {
        let x = size.width * (0.5 + CGFloat(transform.x) * 0.5)
        let y = size.height * (0.5 + CGFloat(transform.y) * 0.5)

        ZStack {
            if layer.kind == .text {
                Text(layer.content)
                    .font(.system(size: layer.name == "Title" ? 33 : 12, weight: .black, design: .rounded))
                    .tracking(layer.name == "Title" ? 3 : 2)
                    .multilineTextAlignment(.center)
                    .lineSpacing(0)
                    .foregroundStyle(Color(hex: layer.colorHex))
                    .shadow(color: Color(hex: layer.colorHex).opacity(0.38), radius: 12)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 150)
            } else {
                RoundedRectangle(cornerRadius: 27)
                    .fill(Color(hex: layer.colorHex).opacity(0.87))
                    .overlay {
                        RoundedRectangle(cornerRadius: 27)
                            .stroke(Color.white.opacity(0.52), lineWidth: 1)
                            .padding(7)
                    }
                    .shadow(color: Color(hex: layer.colorHex).opacity(0.62), radius: 24)
                    .frame(width: 94, height: 94)
            }

            if isSelected {
                RoundedRectangle(cornerRadius: 5)
                    .stroke(StudioStyle.mint.opacity(0.9), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .frame(
                        width: layer.kind == .text ? 154 : 108,
                        height: layer.kind == .text ? 68 : 108
                    )
                    .allowsHitTesting(false)
            }
        }
        .frame(width: layer.kind == .text ? 154 : 108, height: layer.kind == .text ? 68 : 108)
        .scaleEffect(CGFloat(transform.scale))
        .rotationEffect(.degrees(transform.rotation))
        .position(x: x, y: y)
    }
}

private struct TimelinePanel: View {
    @ObservedObject var store: MotionEditorStore

    private var playheadBinding: Binding<Double> {
        Binding(
            get: { store.playhead },
            set: { store.playhead = $0 }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("TIMELINE")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.3)
                    .foregroundStyle(.white)
                Text("· \(store.project.layers.count) LAYERS")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(StudioStyle.muted)
                Spacer()
                Text(String(format: "%.2f s", store.playhead))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(StudioStyle.accent)
                Button {
                    store.togglePlayback()
                } label: {
                    Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(StudioStyle.background)
                        .frame(width: 29, height: 29)
                        .background(StudioStyle.accent, in: Circle())
                }
                .accessibilityLabel(store.isPlaying ? "Pause preview" : "Play preview")
            }

            HStack {
                Text("00:00")
                Spacer()
                Text("00:02.5")
                Spacer()
                Text("00:05")
            }
            .font(.system(size: 8, weight: .medium, design: .monospaced))
            .foregroundStyle(StudioStyle.muted)
            .padding(.leading, 94)
            .padding(.trailing, 4)

            Slider(value: playheadBinding, in: 0...store.project.duration, step: 1.0 / 30.0)
                .tint(StudioStyle.accent)
                .controlSize(.small)
                .accessibilityLabel("Playhead")

            VStack(spacing: 5) {
                ForEach(store.project.layers.reversed()) { layer in
                    TimelineTrack(
                        layer: layer,
                        duration: store.project.duration,
                        playhead: store.playhead,
                        isSelected: layer.id == store.selectedLayerID,
                        select: { store.selectLayer(layer.id) },
                        toggleVisibility: { store.toggleVisibility(layer.id) }
                    )
                }
            }
        }
        .padding(12)
        .background(StudioStyle.panel, in: RoundedRectangle(cornerRadius: 15))
    }
}

private struct TimelineTrack: View {
    let layer: MotionLayer
    let duration: Double
    let playhead: Double
    let isSelected: Bool
    let select: () -> Void
    let toggleVisibility: () -> Void

    var body: some View {
        HStack(spacing: 7) {
            Button(action: select) {
                HStack(spacing: 5) {
                    Image(systemName: layer.kind == .text ? "textformat" : "square.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color(hex: layer.colorHex))
                    Text(layer.name.uppercased())
                        .font(.system(size: 8, weight: .bold))
                        .lineLimit(1)
                        .foregroundStyle(isSelected ? .white : StudioStyle.muted)
                }
                .frame(width: 83, alignment: .leading)
            }
            .buttonStyle(.plain)

            GeometryReader { geometry in
                let width = geometry.size.width
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(isSelected ? Color(hex: 0x293A47) : StudioStyle.raised)

                    HStack(spacing: 0) {
                        ForEach(0..<5, id: \.self) { _ in
                            Rectangle()
                                .fill(Color.white.opacity(0.08))
                                .frame(width: 1)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                    }
                    .padding(.vertical, 4)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: layer.colorHex).opacity(0.24))
                        .frame(width: width * CGFloat(min(1, max(0, playhead / duration))), height: 3)

                    ForEach(layer.keyframes) { keyframe in
                        Image(systemName: "diamond.fill")
                            .font(.system(size: 8))
                            .foregroundStyle(Color(hex: layer.colorHex))
                            .position(
                                x: width * CGFloat(keyframe.time / duration),
                                y: geometry.size.height / 2
                            )
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { select() }
            }
            .frame(height: 25)

            Button(action: toggleVisibility) {
                Image(systemName: layer.isVisible ? "eye.fill" : "eye.slash")
                    .font(.system(size: 10))
                    .foregroundStyle(layer.isVisible ? StudioStyle.muted : StudioStyle.accent)
                    .frame(width: 20, height: 24)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(layer.isVisible ? "Hide \(layer.name)" : "Show \(layer.name)")
        }
    }
}

private struct InspectorPanel: View {
    @ObservedObject var store: MotionEditorStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("LAYER CONTROLS")
                        .font(.system(size: 9, weight: .heavy))
                        .tracking(1.2)
                        .foregroundStyle(StudioStyle.muted)
                    Text(store.selectedLayer?.name ?? "Select a layer")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                Button {
                    store.toggleKeyframe()
                } label: {
                    Label("KEYFRAME", systemImage: "diamond")
                        .font(.system(size: 8, weight: .heavy))
                        .tracking(0.8)
                        .foregroundStyle(StudioStyle.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(StudioStyle.raised, in: Capsule())
                }
                .disabled(store.selectedLayer == nil)
            }

            if let layer = store.selectedLayer {
                if layer.kind == .text {
                    TextField("Text", text: Binding(
                        get: { store.selectedLayer?.content ?? "" },
                        set: { store.updateSelectedContent($0) }
                    ))
                    .font(.system(size: 12, weight: .semibold))
                    .padding(10)
                    .background(StudioStyle.raised, in: RoundedRectangle(cornerRadius: 9))
                }

                HStack(spacing: 10) {
                    colorSwatch(0xF4EEE5)
                    colorSwatch(0xF2A46F)
                    colorSwatch(0x73D1C0)
                    colorSwatch(0x8B8CF6)
                    Spacer()
                    Text("\(layer.keyframes.count) KEYS")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundStyle(StudioStyle.muted)
                }

                sliderRow("POSITION X", value: binding(for: \.x), range: -1...1)
                sliderRow("POSITION Y", value: binding(for: \.y), range: -1...1)
                sliderRow("SCALE", value: binding(for: \.scale), range: 0.3...2.5)
                sliderRow("ROTATION", value: binding(for: \.rotation), range: -180...180)
            } else {
                Text("Add a layer to start animating.")
                    .font(.system(size: 11))
                    .foregroundStyle(StudioStyle.muted)
            }
        }
        .padding(13)
        .background(StudioStyle.panel, in: RoundedRectangle(cornerRadius: 15))
    }

    private func binding(for keyPath: WritableKeyPath<MotionTransform, Double>) -> Binding<Double> {
        Binding(
            get: {
                guard let layer = store.selectedLayer else { return 0 }
                return layer.transform(at: store.playhead)[keyPath: keyPath]
            },
            set: { store.updateSelectedTransform(keyPath, value: $0) }
        )
    }

    private func sliderRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        HStack(spacing: 9) {
            Text(title)
                .font(.system(size: 8, weight: .bold))
                .tracking(0.7)
                .foregroundStyle(StudioStyle.muted)
                .frame(width: 76, alignment: .leading)
            Slider(value: value, in: range)
                .tint(StudioStyle.mint)
                .controlSize(.small)
            Text(String(format: "%.2f", value.wrappedValue))
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(.white)
                .frame(width: 38, alignment: .trailing)
        }
    }

    private func colorSwatch(_ hex: UInt32) -> some View {
        Button {
            store.updateSelectedColor(hex)
        } label: {
            Circle()
                .fill(Color(hex: hex))
                .frame(width: 17, height: 17)
                .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Set layer color")
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
