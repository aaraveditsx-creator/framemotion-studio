import XCTest
@testable import FrameMotion

final class MotionLayerTests: XCTestCase {
    func testTransformInterpolatesBetweenKeyframes() {
        let layer = MotionLayer(
            name: "Title",
            kind: .text,
            content: "MOVE",
            colorHex: 0xFFFFFF,
            keyframes: [
                MotionKeyframe(time: 0, transform: MotionTransform(x: -1, y: 0, scale: 1, rotation: 0)),
                MotionKeyframe(time: 2, transform: MotionTransform(x: 1, y: 0.5, scale: 2, rotation: 90))
            ]
        )

        let middle = layer.transform(at: 1)

        XCTAssertEqual(middle.x, 0, accuracy: 0.001)
        XCTAssertEqual(middle.y, 0.25, accuracy: 0.001)
        XCTAssertEqual(middle.scale, 1.5, accuracy: 0.001)
        XCTAssertEqual(middle.rotation, 45, accuracy: 0.001)
    }

    func testTransformUsesEndKeyframeAfterLastTime() {
        let end = MotionTransform(x: 0.4, y: -0.2, scale: 1.6, rotation: 12)
        let layer = MotionLayer(
            name: "Shape",
            kind: .shape,
            content: "",
            colorHex: 0xFFFFFF,
            keyframes: [MotionKeyframe(time: 1, transform: end)]
        )

        XCTAssertEqual(layer.transform(at: 4), end)
    }
}
