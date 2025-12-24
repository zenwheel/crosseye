//
//  main.swift
//  crosseye
//
//  Created by Scott Jann on 12/23/25.
//

import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

func swapEyes(at path: String) {
	let url = URL(fileURLWithPath: path)
	let filename = url.deletingPathExtension().lastPathComponent
	let ext = url.pathExtension
	let directory = url.deletingLastPathComponent()
	let outputURL = directory.appendingPathComponent("\(filename)-swapped.\(ext)")
	
	guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil),
		  let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) else {
		print("Failed to load image: \(path)")
		return
	}
	
	let width = cgImage.width
	let height = cgImage.height
	let halfWidth = width / 2
	
	// Create cropped images for left and right halves
	guard let leftHalf = cgImage.cropping(to: CGRect(x: 0, y: 0, width: halfWidth, height: height)),
		  let rightHalf = cgImage.cropping(to: CGRect(x: halfWidth, y: 0, width: halfWidth, height: height)) else {
		print("Failed to crop image")
		return
	}
	
	// Create context for swapped image
	guard let context = CGContext(data: nil,
								  width: width,
								  height: height,
								  bitsPerComponent: 8,
								  bytesPerRow: 0,
								  space: CGColorSpaceCreateDeviceRGB(),
								  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
		print("Failed to create context")
		return
	}
	
	// Draw swapped halves
	context.draw(rightHalf, in: CGRect(x: 0, y: 0, width: halfWidth, height: height))
	context.draw(leftHalf, in: CGRect(x: halfWidth, y: 0, width: halfWidth, height: height))
	
	guard let swappedImage = context.makeImage() else {
		print("Failed to create swapped image")
		return
	}
	
	// Save with appropriate quality settings
	saveImage(swappedImage, to: outputURL, sourceURL: url)
	print("Saved swapped image to: \(outputURL.path)")
}

func saveImage(_ image: CGImage, to url: URL, sourceURL: URL) {
	let fileExtension = url.pathExtension.lowercased()
	
	guard let destination = CGImageDestinationCreateWithURL(url as CFURL,
															imageType(for: fileExtension),
															1,
															nil) else {
		print("Failed to create image destination")
		return
	}
	
	var options: [CFString: Any] = [:]
	
	if fileExtension == "jpg" || fileExtension == "jpeg" {
		options[kCGImageDestinationLossyCompressionQuality] = 0.95
		// Note: Core Graphics doesn't directly expose subsampling control
	}
	
	CGImageDestinationAddImage(destination, image, options as CFDictionary)
	CGImageDestinationFinalize(destination)
}

func imageType(for ext: String) -> CFString {
	switch ext.lowercased() {
	case "jpg", "jpeg":
		return UTType.jpeg.identifier as CFString
	case "png":
		return UTType.png.identifier as CFString
	case "tiff", "tif":
		return UTType.tiff.identifier as CFString
	case "heic":
		return UTType.heic.identifier as CFString
	default:
		return UTType.jpeg.identifier as CFString
	}
}

// Main execution
let arguments = CommandLine.arguments.dropFirst()

if arguments.isEmpty {
	print("Usage: \(CommandLine.arguments[0]) <image1> [image2] ...")
	exit(1)
}

for path in arguments {
	swapEyes(at: path)
}
