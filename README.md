# FrameMotion for iOS

FrameMotion is an original SwiftUI motion-design editor prototype for iPhone and iPad. It includes a 9:16 live composition preview, editable text and shape layers, visibility toggles, a five-second timeline, transform keyframes, playback, and JSON project export through the iOS file exporter.

The browser preview is published at https://aaraveditsx-creator.github.io/framemotion-studio/.

## Open and run

This project requires macOS and Xcode 15 or later. It is generated with XcodeGen:

```sh
brew install xcodegen
cd framemotion-ios
xcodegen generate
open FrameMotion.xcodeproj
```

Select an iPhone simulator or connected device and run the `FrameMotion` scheme. The `FrameMotionTests` target checks keyframe interpolation.

This is an editor prototype, not an Adobe After Effects clone; it currently exports editable project JSON rather than rendered video.

## Browser preview

The responsive preview is in `web/index.html` and can be opened on an iPhone or desktop browser. To serve it locally from the project root:

```sh
python3 -m http.server 8000 --directory web
```
