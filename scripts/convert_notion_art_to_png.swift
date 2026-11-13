import Foundation
import CoreGraphics
import ImageIO

guard CommandLine.arguments.count >= 3 else {
    print("Usage: convert_notion_art_to_png <input_image> <output_png>")
    exit(1)
}

let inputPath = CommandLine.arguments[1]
let outputPath = CommandLine.arguments[2]

let inputURL = URL(fileURLWithPath: inputPath)
guard let source = CGImageSourceCreateWithURL(inputURL as CFURL, nil),
      let inImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
    print("Failed to load input image: \(inputPath)")
    exit(1)
}

let width = 1024
let height = 1024
let bytesPerPixel = 4
let bytesPerRow = bytesPerPixel * width
let bitsPerComponent = 8

var rawData = [UInt8](repeating: 0, count: width * height * bytesPerPixel)
let colorSpace = CGColorSpaceCreateDeviceRGB()
let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue

guard let context = CGContext(
    data: &rawData,
    width: width,
    height: height,
    bitsPerComponent: bitsPerComponent,
    bytesPerRow: bytesPerRow,
    space: colorSpace,
    bitmapInfo: bitmapInfo
) else {
    print("Failed to create CGContext")
    exit(1)
}

// Draw inImage scaled into 1024x1024
context.interpolationQuality = .high
context.draw(inImage, in: CGRect(x: 0, y: 0, width: width, height: height))

// Process pixels: convert white background to transparent, keep black ink with anti-aliasing
for i in 0..<(width * height) {
    let offset = i * bytesPerPixel
    let r = Double(rawData[offset])
    let g = Double(rawData[offset + 1])
    let b = Double(rawData[offset + 2])
    
    // Grayscale luminance
    let lum = 0.299 * r + 0.587 * g + 0.114 * b
    
    if lum >= 248.0 {
        // Pure or near pure white -> fully transparent
        rawData[offset] = 0
        rawData[offset + 1] = 0
        rawData[offset + 2] = 0
        rawData[offset + 3] = 0
    } else {
        // Ink line: ink intensity is inverted luminance
        // Boost contrast for crisp Notion lines
        let ink = (255.0 - lum) / 255.0
        // Apply smoothstep / contrast curve
        let alpha = min(255.0, max(0.0, ink > 0.4 ? 255.0 : (ink / 0.4) * 255.0))
        let alphaByte = UInt8(alpha)
        
        // Premultiplied black: (0, 0, 0, alphaByte)
        rawData[offset] = 0
        rawData[offset + 1] = 0
        rawData[offset + 2] = 0
        rawData[offset + 3] = alphaByte
    }
}

guard let outCGImage = context.makeImage() else {
    print("Failed to make output image")
    exit(1)
}

let outputURL = URL(fileURLWithPath: outputPath)
guard let destination = CGImageDestinationCreateWithURL(outputURL as CFURL, "public.png" as CFString, 1, nil) else {
    print("Failed to create image destination")
    exit(1)
}

CGImageDestinationAddImage(destination, outCGImage, nil)
if CGImageDestinationFinalize(destination) {
    print("Successfully converted to transparent PNG: \(outputPath)")
} else {
    print("Failed to finalize PNG")
    exit(1)
}
