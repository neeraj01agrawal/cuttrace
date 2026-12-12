import Flutter
import UIKit
import Vision
import CoreImage

/// On-device background removal using Vision's foreground instance mask
/// (the same model as "Lift subject from background"). iOS 17+.
/// Input: PNG bytes at working size. Output: width*height bytes, 255 = subject.
enum SubjectMaskChannel {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "cuttrace/subject_mask", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "subjectMask",
        let args = call.arguments as? [String: Any],
        let png = (args["png"] as? FlutterStandardTypedData)?.data,
        let width = args["width"] as? Int,
        let height = args["height"] as? Int
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let mask = subjectMask(png: png, width: width, height: height)
        DispatchQueue.main.async {
          if let mask = mask {
            result(FlutterStandardTypedData(bytes: mask))
          } else {
            result(nil)
          }
        }
      }
    }
  }

  static func subjectMask(png: Data, width: Int, height: Int) -> Data? {
    guard #available(iOS 17.0, *) else { return nil }
    guard let cg = UIImage(data: png)?.cgImage else { return nil }
    let request = VNGenerateForegroundInstanceMaskRequest()
    let handler = VNImageRequestHandler(cgImage: cg, options: [:])
    do {
      try handler.perform([request])
      guard let observation = request.results?.first,
        !observation.allInstances.isEmpty
      else { return nil }
      let buffer = try observation.generateScaledMaskForImage(
        forInstances: observation.allInstances, from: handler)
      return grayBytes(from: buffer, width: width, height: height)
    } catch {
      return nil
    }
  }

  /// Draws the mask into an 8-bit grey buffer of exactly width x height.
  private static func grayBytes(from buffer: CVPixelBuffer, width: Int, height: Int) -> Data? {
    let ci = CIImage(cvPixelBuffer: buffer)
    let sx = CGFloat(width) / ci.extent.width
    let sy = CGFloat(height) / ci.extent.height
    let scaled = ci.transformed(by: CGAffineTransform(scaleX: sx, y: sy))
    let context = CIContext(options: nil)
    var bytes = [UInt8](repeating: 0, count: width * height)
    context.render(
      scaled, toBitmap: &bytes, rowBytes: width,
      bounds: CGRect(x: 0, y: 0, width: width, height: height),
      format: .L8, colorSpace: CGColorSpaceCreateDeviceGray())
    return Data(bytes)
  }
}
