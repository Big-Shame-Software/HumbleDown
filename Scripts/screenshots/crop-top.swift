import AppKit
// Usage: crop-top <file.png> <height-px>: keeps the top <height> pixels, in place.
let url = URL(fileURLWithPath: CommandLine.arguments[1]); let h = Int(CommandLine.arguments[2])!
let image = NSBitmapImageRep(data: try Data(contentsOf: url))!.cgImage!
let cropped = image.cropping(to: CGRect(x: 0, y: 0, width: image.width, height: min(h, image.height)))!
try NSBitmapImageRep(cgImage: cropped).representation(using: .png, properties: [:])!.write(to: url)
