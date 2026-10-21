import SwiftUI

/// Ported from `dog()` in `design/pets/pets.py`: an English cream golden retriever shape.
enum DogArt {
    static func nodes(coat c: DogCoat, pose: Pose, accessory: Accessory, accessoryColor: Color,
                      cushion: Color) -> [SVGNode] {
        func outlined(_ fill: Color) -> SVGStyle {
            var s = SVGStyle.fill(fill)
            if let o = c.outline { s.stroke = .color(o); s.lineWidth = 1.5 }
            return s
        }

        var n: [SVGNode] = [
            .ellipse(172, 402, 80, 20, .fill(cushion)),
            // Plume tail
            .path("M214 384 C 238 388 256 372 250 350 C 247 340 238 336 231 342 C 228 346 230 350 234 352 C 238 362 232 372 214 372 Z",
                  .fill(c.ear)),
            .ellipse(184, 376, 56, 29, outlined(c.base)),
            // Fur tufts along the back and belly
            .path("M156 352 q8 -6 16 -2 q8 -6 17 -1 q9 -5 17 1 q8 -3 14 4", .stroke(c.shade, width: 3)),
            .path("M150 390 q30 10 66 0", .stroke(c.shade, width: 3)),
            // Back ear
            .path("M156 346 Q 172 346 172 364 Q 172 384 162 388 Q 154 382 153 364 Z", .fill(c.ear)),
            .ellipse(139, 366, 29, 26, outlined(c.base)),
            .ellipse(117, 378, 17, 11, .fill(c.muzzle)),
            .ellipse(103, 374, 5.5, 4.2, .fill(c.nose)),
            .ellipse(101.5, 372.6, 1.6, 1, .fill(.white, opacity: 0.7)),
            .path("M104 379 q6 5 13 2", .stroke(.ink, width: 1.6)),
        ]
        n += CompanionFace.nodes(species: .dog, pose: pose, ink: c.faceInk ?? .ink)
        n += [
            // Brow tuft
            .path("M124 352 q4 -3 8 0", .stroke(c.shade, width: 2)),
            // Front floppy ear
            .path("M160 347 Q 176 351 174 371 Q 172 389 161 391 Q 152 385 152 367 Q 152 351 160 347 Z", .fill(c.ear)),
            .path("M158 359 q4 12 2 26", .stroke(c.earLine, width: 2)),
        ]
        n += AccessoryArt.nodes(species: .dog, accessory: accessory, color: accessoryColor)
        n += [
            .ellipse(122, 398, 14, 7, .fill(c.muzzle)),
            .ellipse(150, 404, 13, 7, .fill(c.muzzle)),
            .path("M115 398 v3 M121 399 v3", .stroke(c.shade, width: 1.4)),
        ]
        return n
    }
}
