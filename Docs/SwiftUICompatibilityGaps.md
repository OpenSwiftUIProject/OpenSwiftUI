# SwiftUI Compatibility Gaps

This guide tracks known gaps in rendering and text. For build, test, and deployment support, see the [platform support table](../README.md#platform-support).

Last updated: 2026-11-29.

## Rendering and text on `main`

| Area | Supported behavior | Remaining gaps |
| --- | --- | --- |
| [Paths and clipping](../Sources/OpenSwiftUICore/Shape) | `Path` supports Core Graphics conversion, iteration, containment, trimming, stroking, and Boolean operations. The QuartzCore renderer applies clip masks. | Asynchronous clip-mask updates and shape-layer rendering without QuartzCore. |
| [Gradients](../Sources/OpenSwiftUICore/Graphic/Gradient) | The QuartzCore renderer draws and animates linear, radial, elliptical, and angular gradient fills. | Mesh gradients and shader fills. |
| [Shape styles](../Sources/OpenSwiftUICore/Shape/ShapeStyle) | Shapes can use foreground, background, tint, and material styles. | Style-layer interpolation and shadow compositing are incomplete. Multicolor styles need CoreUI to resolve named colors beyond black, white, and the accent color. |
| [Text](../Sources/OpenSwiftUICore/View/Text) | Darwin supports rich text layout and rendering, including attachments. | Font resolution and text layout outside Darwin, plus conversion of accessibility text to attributed strings. |

## Platform previews

Each preview uses a different renderer on its development branch.

| Platform and branch | Supported behavior | Remaining gaps |
| --- | --- | --- |
| Android ([`android/dev`](https://github.com/OpenSwiftUIProject/OpenSwiftUI/blob/android/dev/Android/OpenSwiftUIAndroidDemo/README.md)) | The arm64 demo renders multiline text and gradient fills for rectangles, rounded rectangles, and ellipses. | Gradient strokes and gradient fills for arbitrary paths. Materials use a translucent tint without backdrop blur. |
| WASI ([`wasi/dev`](https://github.com/OpenSwiftUIProject/OpenSwiftUI/blob/wasi/dev/Renderer/Web/README.md)) | Canvas 2D draws single-line text with a system font and fills basic shapes with gradients. | Multiline text layout, arbitrary paths, and gradient text. |
| Embedded ([`embed/folotoy`](https://github.com/OpenSwiftUIProject/OpenSwiftUI/blob/embed/folotoy/Embedded/README.md)) | The LVGL profile wraps text with a fixed font and draws image assets through a platform-provided renderer. | Runtime image decoding, SF Symbols, and accessibility. |

When a major area becomes usable, remove it from the gap list, update the README feature list, and add focused compatibility tests near the implementation.
