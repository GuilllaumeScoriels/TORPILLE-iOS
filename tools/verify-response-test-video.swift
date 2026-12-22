// swift -module-cache-path /tmp/torpille-video-module-cache tools/verify-response-test-video.swift /tmp/response-downloaded.mp4
import Foundation
import AVFoundation
import CoreVideo

let path = CommandLine.arguments[1]
let asset = AVURLAsset(url: URL(fileURLWithPath: path))
guard asset.isPlayable, asset.duration.seconds > 0,
      let track = asset.tracks(withMediaType: .video).first else {
    fatalError("Downloaded response is not a playable movie")
}
let reader = try AVAssetReader(asset: asset)
let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
])
reader.add(output)
guard reader.startReading(), output.copyNextSampleBuffer() != nil else {
    fatalError("Cannot decode the downloaded response: \(String(describing: reader.error))")
}
reader.cancelReading()
print("PASS: AVFoundation opens and decodes the downloaded video (\(asset.duration.seconds) seconds).")
