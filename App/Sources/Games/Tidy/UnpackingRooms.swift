import SwiftUI
import UIKit

// MARK: - Cozy Unpacking Room Specs

enum UnpackingRooms {
    static let all: [UnpackingRoomSpec] = [
        bedroom,
        cozyWardrobe,
        bathroom,
        koreanKitchen,
        livingRoom,
        artNook,
        fairyPlayroom,
        starlightBalcony,
        gardenShed,
        readingLoft,
    ]

    static func spec(for id: UnpackingRoomID) -> UnpackingRoomSpec {
        all.first { $0.id == id } ?? bedroom
    }

    // MARK: 1. Storybook Bedroom (3 containers, 18 items)

    static let bedroom: UnpackingRoomSpec = UnpackingRoomSpec(
        id: .bedroom,
        floorY: 748,
        surfaces: [
            SurfaceZone(id: "bed-wall-left", kind: .wall, rect: CGRect(x: 46, y: 138, width: 174, height: 215), restY: 353),
            SurfaceZone(id: "bed-wall-right", kind: .wall, rect: CGRect(x: 500, y: 118, width: 460, height: 152), restY: 270),
            SurfaceZone(id: "bed-windowsill", kind: .shelf, rect: CGRect(x: 234, y: 312, width: 232, height: 54), restY: 364),
            SurfaceZone(id: "bed-shelf", kind: .shelf, rect: CGRect(x: 520, y: 260, width: 415, height: 52), restY: 308),
            SurfaceZone(id: "bed-bed", kind: .bed, rect: CGRect(x: 68, y: 452, width: 405, height: 86), restY: 532),
            SurfaceZone(id: "bed-desk", kind: .desk, rect: CGRect(x: 518, y: 418, width: 434, height: 74), restY: 486),
            SurfaceZone(id: "bed-floor", kind: .floor, rect: CGRect(x: 76, y: 622, width: 872, height: 134), restY: 748),
        ],
        boxes: [
            UnpackingBoxSpec(
                id: "bed-box-1",
                rect: CGRect(x: 112, y: 638, width: 134, height: 110),
                items: [
                    UnpackingItemSpec(id: "bed-0", kind: .plushBunny, color: 7),
                    UnpackingItemSpec(id: "bed-1", kind: .diaryBook, color: 6),
                    UnpackingItemSpec(id: "bed-2", kind: .alarmClock, color: 10),
                    UnpackingItemSpec(id: "bed-3", kind: .slippers, color: 7),
                    UnpackingItemSpec(id: "bed-12", kind: .plushCat, color: 1),
                    UnpackingItemSpec(id: "bed-13", kind: .musicBox, color: 7),
                ],
                container: .vintageSuitcase,
                tintHex: 0xE2857E
            ),
            UnpackingBoxSpec(
                id: "bed-box-2",
                rect: CGRect(x: 446, y: 640, width: 132, height: 108),
                items: [
                    UnpackingItemSpec(id: "bed-4", kind: .deskLamp, color: 2),
                    UnpackingItemSpec(id: "bed-5", kind: .hanbokDoll, color: 7),
                    UnpackingItemSpec(id: "bed-6", kind: .jewelCompact, color: 7),
                    UnpackingItemSpec(id: "bed-7", kind: .nightLight, color: 2),
                    UnpackingItemSpec(id: "bed-14", kind: .storyGlobe, color: 5),
                    UnpackingItemSpec(id: "bed-15", kind: .mug, color: 0),
                ],
                container: .cardboardBox,
                tintHex: 0xD4AB7B
            ),
            UnpackingBoxSpec(
                id: "bed-box-3",
                rect: CGRect(x: 778, y: 638, width: 132, height: 110),
                items: [
                    UnpackingItemSpec(id: "bed-8", kind: .fairyLights, color: 2),
                    UnpackingItemSpec(id: "bed-9", kind: .familyPhoto, color: 1),
                    UnpackingItemSpec(id: "bed-10", kind: .succulentPot, color: 1),
                    UnpackingItemSpec(id: "bed-11", kind: .book, color: 7),
                    UnpackingItemSpec(id: "bed-16", kind: .artPoster, color: 1),
                    UnpackingItemSpec(id: "bed-17", kind: .flowerVase, color: 7),
                ],
                container: .cardboardBox,
                tintHex: 0xCE9F6E
            ),
        ]
    )

    // MARK: 2. Cozy Wardrobe (2 containers, 16 items)

    static let cozyWardrobe: UnpackingRoomSpec = UnpackingRoomSpec(
        id: .cozyWardrobe,
        floorY: 748,
        surfaces: [
            SurfaceZone(id: "ward-top-shelf", kind: .shelf, rect: CGRect(x: 120, y: 150, width: 466, height: 84), restY: 234),
            SurfaceZone(id: "ward-rail", kind: .wardrobe, rect: CGRect(x: 120, y: 248, width: 466, height: 184), restY: 428),
            SurfaceZone(id: "ward-shoe-shelf", kind: .shelf, rect: CGRect(x: 120, y: 454, width: 466, height: 106), restY: 560),
            SurfaceZone(id: "ward-wall", kind: .wall, rect: CGRect(x: 648, y: 124, width: 304, height: 148), restY: 272),
            SurfaceZone(id: "ward-bench", kind: .bed, rect: CGRect(x: 656, y: 452, width: 294, height: 84), restY: 536),
            SurfaceZone(id: "ward-floor", kind: .floor, rect: CGRect(x: 76, y: 622, width: 872, height: 126), restY: 748),
        ],
        boxes: [
            UnpackingBoxSpec(
                id: "ward-box-1",
                rect: CGRect(x: 158, y: 638, width: 140, height: 110),
                items: [
                    UnpackingItemSpec(id: "ward-0", kind: .dressHanger, color: 0),
                    UnpackingItemSpec(id: "ward-1", kind: .coatHanger, color: 2),
                    UnpackingItemSpec(id: "ward-2", kind: .foldedSweater, color: 5),
                    UnpackingItemSpec(id: "ward-3", kind: .sunHat, color: 2),
                    UnpackingItemSpec(id: "ward-4", kind: .rainBoots, color: 2),
                    UnpackingItemSpec(id: "ward-10", kind: .dressHanger, color: 10),
                    UnpackingItemSpec(id: "ward-11", kind: .hat, color: 7),
                    UnpackingItemSpec(id: "ward-12", kind: .shoe, color: 0),
                ],
                container: .vintageSuitcase,
                tintHex: 0xF4CF65
            ),
            UnpackingBoxSpec(
                id: "ward-box-2",
                rect: CGRect(x: 726, y: 638, width: 136, height: 110),
                items: [
                    UnpackingItemSpec(id: "ward-5", kind: .dressHanger, color: 6),
                    UnpackingItemSpec(id: "ward-6", kind: .foldedSweater, color: 7),
                    UnpackingItemSpec(id: "ward-7", kind: .jewelCompact, color: 7),
                    UnpackingItemSpec(id: "ward-8", kind: .slippers, color: 0),
                    UnpackingItemSpec(id: "ward-9", kind: .wallClock, color: 4),
                    UnpackingItemSpec(id: "ward-13", kind: .coatHanger, color: 5),
                    UnpackingItemSpec(id: "ward-14", kind: .flowerVase, color: 7),
                    UnpackingItemSpec(id: "ward-15", kind: .plushBunny, color: 6),
                ],
                container: .wovenBasket,
                tintHex: 0xD4A874
            ),
        ]
    )

    // MARK: 3. Sunlit Bathroom (2 containers, 14 items)

    static let bathroom: UnpackingRoomSpec = UnpackingRoomSpec(
        id: .bathroom,
        floorY: 748,
        surfaces: [
            SurfaceZone(id: "bath-upper", kind: .shelf, rect: CGRect(x: 582, y: 174, width: 313, height: 106), restY: 280),
            SurfaceZone(id: "bath-lower", kind: .shelf, rect: CGRect(x: 582, y: 298, width: 313, height: 106), restY: 404),
            SurfaceZone(id: "bath-worktop", kind: .desk, rect: CGRect(x: 104, y: 357, width: 388, height: 115), restY: 472),
            SurfaceZone(id: "bath-floor", kind: .floor, rect: CGRect(x: 65, y: 636, width: 894, height: 112), restY: 748),
        ],
        boxes: [
            UnpackingBoxSpec(
                id: "bath-box-1",
                rect: CGRect(x: 154, y: 642, width: 132, height: 106),
                items: [
                    UnpackingItemSpec(id: "bath-0", kind: .foldedTowel, color: 5),
                    UnpackingItemSpec(id: "bath-1", kind: .soapPump, color: 7),
                    UnpackingItemSpec(id: "bath-2", kind: .bathSponge, color: 2),
                    UnpackingItemSpec(id: "bath-3", kind: .duck, color: 3),
                    UnpackingItemSpec(id: "bath-8", kind: .soapPump, color: 10),
                    UnpackingItemSpec(id: "bath-9", kind: .mug, color: 5),
                    UnpackingItemSpec(id: "bath-10", kind: .succulentPot, color: 3),
                ],
                container: .wovenBasket,
                tintHex: 0x8EC7BA
            ),
            UnpackingBoxSpec(
                id: "bath-box-2",
                rect: CGRect(x: 742, y: 642, width: 132, height: 106),
                items: [
                    UnpackingItemSpec(id: "bath-4", kind: .plant, color: 5),
                    UnpackingItemSpec(id: "bath-5", kind: .jar, color: 7),
                    UnpackingItemSpec(id: "bath-6", kind: .slippers, color: 2),
                    UnpackingItemSpec(id: "bath-7", kind: .foldedTowel, color: 3),
                    UnpackingItemSpec(id: "bath-11", kind: .bathSponge, color: 7),
                    UnpackingItemSpec(id: "bath-12", kind: .flowerVase, color: 10),
                    UnpackingItemSpec(id: "bath-13", kind: .jar, color: 2),
                ],
                container: .cardboardBox,
                tintHex: 0xD4AB7B
            ),
        ]
    )

    // MARK: 4. Warm Korean Kitchen (3 containers, 18 items)

    static let koreanKitchen: UnpackingRoomSpec = UnpackingRoomSpec(
        id: .koreanKitchen,
        floorY: 748,
        surfaces: [
            SurfaceZone(id: "kit-fridge-door", kind: .wall, rect: CGRect(x: 72, y: 184, width: 166, height: 224), restY: 408),
            SurfaceZone(id: "kit-wall", kind: .wall, rect: CGRect(x: 292, y: 116, width: 656, height: 128), restY: 244),
            SurfaceZone(id: "kit-shelf", kind: .shelf, rect: CGRect(x: 294, y: 236, width: 648, height: 54), restY: 286),
            SurfaceZone(id: "kit-counter", kind: .desk, rect: CGRect(x: 282, y: 382, width: 454, height: 76), restY: 452),
            SurfaceZone(id: "kit-banquette", kind: .bed, rect: CGRect(x: 758, y: 472, width: 210, height: 74), restY: 540),
            SurfaceZone(id: "kit-floor", kind: .floor, rect: CGRect(x: 76, y: 622, width: 872, height: 134), restY: 748),
        ],
        boxes: [
            UnpackingBoxSpec(
                id: "kit-box-1",
                rect: CGRect(x: 116, y: 638, width: 132, height: 108),
                items: [
                    UnpackingItemSpec(id: "kit-0", kind: .riceCooker, color: 7),
                    UnpackingItemSpec(id: "kit-1", kind: .kettle, color: 10),
                    UnpackingItemSpec(id: "kit-2", kind: .teapot, color: 7),
                    UnpackingItemSpec(id: "kit-3", kind: .teaCaddy, color: 4),
                    UnpackingItemSpec(id: "kit-4", kind: .familyPhoto, color: 2),
                    UnpackingItemSpec(id: "kit-13", kind: .wallClock, color: 1),
                ],
                container: .cardboardBox,
                tintHex: 0xD4AB7B
            ),
            UnpackingBoxSpec(
                id: "kit-box-2",
                rect: CGRect(x: 450, y: 640, width: 132, height: 108),
                items: [
                    UnpackingItemSpec(id: "kit-5", kind: .plate, color: 5),
                    UnpackingItemSpec(id: "kit-6", kind: .plate, color: 7),
                    UnpackingItemSpec(id: "kit-7", kind: .bowl, color: 10),
                    UnpackingItemSpec(id: "kit-8", kind: .mug, color: 7),
                    UnpackingItemSpec(id: "kit-14", kind: .bowl, color: 2),
                    UnpackingItemSpec(id: "kit-15", kind: .mug, color: 10),
                ],
                container: .cardboardBox,
                tintHex: 0xCCA170
            ),
            UnpackingBoxSpec(
                id: "kit-box-3",
                rect: CGRect(x: 778, y: 638, width: 132, height: 108),
                items: [
                    UnpackingItemSpec(id: "kit-9", kind: .jar, color: 2),
                    UnpackingItemSpec(id: "kit-10", kind: .jam, color: 0),
                    UnpackingItemSpec(id: "kit-11", kind: .lunchbox, color: 4),
                    UnpackingItemSpec(id: "kit-12", kind: .flowerVase, color: 2),
                    UnpackingItemSpec(id: "kit-16", kind: .succulentPot, color: 3),
                    UnpackingItemSpec(id: "kit-17", kind: .plushCat, color: 2),
                ],
                container: .wovenBasket,
                tintHex: 0xD8B07E
            ),
        ]
    )

    // MARK: 5. Cozy Pastel Living Room (2 containers, 18 items)

    static let livingRoom: UnpackingRoomSpec = UnpackingRoomSpec(
        id: .livingRoom,
        floorY: 748,
        surfaces: [
            SurfaceZone(id: "liv-wall", kind: .wall, rect: CGRect(x: 100, y: 120, width: 472, height: 196), restY: 316),
            SurfaceZone(id: "liv-sofa", kind: .bed, rect: CGRect(x: 104, y: 396, width: 464, height: 82), restY: 472),
            SurfaceZone(id: "liv-coffee", kind: .desk, rect: CGRect(x: 152, y: 522, width: 368, height: 66), restY: 584),
            SurfaceZone(id: "liv-shelf-1", kind: .shelf, rect: CGRect(x: 642, y: 198, width: 310, height: 54), restY: 248),
            SurfaceZone(id: "liv-shelf-2", kind: .shelf, rect: CGRect(x: 642, y: 332, width: 310, height: 54), restY: 382),
            SurfaceZone(id: "liv-shelf-3", kind: .shelf, rect: CGRect(x: 642, y: 466, width: 310, height: 54), restY: 516),
            SurfaceZone(id: "liv-floor", kind: .floor, rect: CGRect(x: 76, y: 626, width: 872, height: 130), restY: 748),
        ],
        boxes: [
            UnpackingBoxSpec(
                id: "liv-box-1",
                rect: CGRect(x: 204, y: 640, width: 134, height: 108),
                items: [
                    UnpackingItemSpec(id: "liv-0", kind: .familyPhoto, color: 7),
                    UnpackingItemSpec(id: "liv-1", kind: .wallClock, color: 2),
                    UnpackingItemSpec(id: "liv-2", kind: .plushCat, color: 2),
                    UnpackingItemSpec(id: "liv-3", kind: .teapot, color: 4),
                    UnpackingItemSpec(id: "liv-4", kind: .mug, color: 7),
                    UnpackingItemSpec(id: "liv-5", kind: .slippers, color: 4),
                    UnpackingItemSpec(id: "liv-12", kind: .artPoster, color: 0),
                    UnpackingItemSpec(id: "liv-13", kind: .plushBunny, color: 7),
                    UnpackingItemSpec(id: "liv-14", kind: .book, color: 0),
                ],
                container: .cardboardBox,
                tintHex: 0xD4AB7B
            ),
            UnpackingBoxSpec(
                id: "liv-box-2",
                rect: CGRect(x: 696, y: 640, width: 134, height: 108),
                items: [
                    UnpackingItemSpec(id: "liv-6", kind: .deskLamp, color: 7),
                    UnpackingItemSpec(id: "liv-7", kind: .flowerVase, color: 6),
                    UnpackingItemSpec(id: "liv-8", kind: .succulentPot, color: 10),
                    UnpackingItemSpec(id: "liv-9", kind: .book, color: 4),
                    UnpackingItemSpec(id: "liv-10", kind: .storyGlobe, color: 5),
                    UnpackingItemSpec(id: "liv-11", kind: .piggyBank, color: 7),
                    UnpackingItemSpec(id: "liv-15", kind: .musicBox, color: 2),
                    UnpackingItemSpec(id: "liv-16", kind: .diaryBook, color: 3),
                    UnpackingItemSpec(id: "liv-17", kind: .teaCaddy, color: 10),
                ],
                container: .wovenBasket,
                tintHex: 0xCCA170
            ),
        ]
    )

    // MARK: 6. Sunny Art Nook (3 containers, 18 items)

    static let artNook: UnpackingRoomSpec = UnpackingRoomSpec(
        id: .artNook,
        floorY: 748,
        surfaces: [
            SurfaceZone(id: "art-pinboard", kind: .wall, rect: CGRect(x: 106, y: 142, width: 402, height: 196), restY: 338),
            SurfaceZone(id: "art-wall-right", kind: .wall, rect: CGRect(x: 560, y: 118, width: 392, height: 138), restY: 256),
            SurfaceZone(id: "art-shelf-1", kind: .shelf, rect: CGRect(x: 564, y: 248, width: 382, height: 54), restY: 298),
            SurfaceZone(id: "art-shelf-2", kind: .shelf, rect: CGRect(x: 564, y: 354, width: 382, height: 54), restY: 404),
            SurfaceZone(id: "art-desk", kind: .desk, rect: CGRect(x: 84, y: 416, width: 452, height: 78), restY: 488),
            SurfaceZone(id: "art-bench", kind: .bed, rect: CGRect(x: 582, y: 482, width: 354, height: 68), restY: 544),
            SurfaceZone(id: "art-floor", kind: .floor, rect: CGRect(x: 76, y: 622, width: 872, height: 134), restY: 748),
        ],
        boxes: [
            UnpackingBoxSpec(
                id: "art-box-1",
                rect: CGRect(x: 118, y: 638, width: 134, height: 108),
                items: [
                    UnpackingItemSpec(id: "art-0", kind: .artPoster, color: 0),
                    UnpackingItemSpec(id: "art-1", kind: .paintCup, color: 5),
                    UnpackingItemSpec(id: "art-2", kind: .crayon, color: 0),
                    UnpackingItemSpec(id: "art-3", kind: .deskLamp, color: 4),
                    UnpackingItemSpec(id: "art-12", kind: .crayon, color: 5),
                    UnpackingItemSpec(id: "art-13", kind: .frame, color: 7),
                ],
                container: .vintageSuitcase,
                tintHex: 0x74B3E0
            ),
            UnpackingBoxSpec(
                id: "art-box-2",
                rect: CGRect(x: 450, y: 640, width: 132, height: 108),
                items: [
                    UnpackingItemSpec(id: "art-4", kind: .artPoster, color: 2),
                    UnpackingItemSpec(id: "art-5", kind: .flowerVase, color: 10),
                    UnpackingItemSpec(id: "art-6", kind: .mug, color: 2),
                    UnpackingItemSpec(id: "art-7", kind: .book, color: 6),
                    UnpackingItemSpec(id: "art-14", kind: .diaryBook, color: 1),
                    UnpackingItemSpec(id: "art-15", kind: .wallClock, color: 7),
                ],
                container: .cardboardBox,
                tintHex: 0xD4AB7B
            ),
            UnpackingBoxSpec(
                id: "art-box-3",
                rect: CGRect(x: 782, y: 638, width: 132, height: 108),
                items: [
                    UnpackingItemSpec(id: "art-8", kind: .plushCat, color: 7),
                    UnpackingItemSpec(id: "art-9", kind: .piggyBank, color: 7),
                    UnpackingItemSpec(id: "art-10", kind: .musicBox, color: 6),
                    UnpackingItemSpec(id: "art-11", kind: .plant, color: 3),
                    UnpackingItemSpec(id: "art-16", kind: .succulentPot, color: 2),
                    UnpackingItemSpec(id: "art-17", kind: .teddy, color: 0),
                ],
                container: .cardboardBox,
                tintHex: 0xCCA170
            ),
        ]
    )

    // MARK: 7. Whimsical Fairy Playroom (3 containers, 18 items)

    static let fairyPlayroom: UnpackingRoomSpec = UnpackingRoomSpec(
        id: .fairyPlayroom,
        floorY: 748,
        surfaces: [
            SurfaceZone(id: "play-wall-center", kind: .wall, rect: CGRect(x: 334, y: 122, width: 356, height: 186), restY: 308),
            SurfaceZone(id: "play-shelf-l1", kind: .shelf, rect: CGRect(x: 64, y: 214, width: 234, height: 54), restY: 264),
            SurfaceZone(id: "play-shelf-l2", kind: .shelf, rect: CGRect(x: 64, y: 342, width: 234, height: 54), restY: 392),
            SurfaceZone(id: "play-shelf-r1", kind: .shelf, rect: CGRect(x: 726, y: 214, width: 234, height: 54), restY: 264),
            SurfaceZone(id: "play-shelf-r2", kind: .shelf, rect: CGRect(x: 726, y: 342, width: 234, height: 54), restY: 392),
            SurfaceZone(id: "play-windowseat", kind: .bed, rect: CGRect(x: 326, y: 404, width: 372, height: 76), restY: 474),
            SurfaceZone(id: "play-table", kind: .desk, rect: CGRect(x: 348, y: 528, width: 328, height: 64), restY: 588),
            SurfaceZone(id: "play-floor", kind: .floor, rect: CGRect(x: 76, y: 626, width: 872, height: 130), restY: 748),
        ],
        boxes: [
            UnpackingBoxSpec(
                id: "play-box-1",
                rect: CGRect(x: 108, y: 638, width: 134, height: 108),
                items: [
                    UnpackingItemSpec(id: "play-0", kind: .hanbokDoll, color: 6),
                    UnpackingItemSpec(id: "play-1", kind: .plushBunny, color: 6),
                    UnpackingItemSpec(id: "play-2", kind: .teddy, color: 7),
                    UnpackingItemSpec(id: "play-3", kind: .ball, color: 5),
                    UnpackingItemSpec(id: "play-4", kind: .slippers, color: 6),
                    UnpackingItemSpec(id: "play-14", kind: .storyGlobe, color: 6),
                ],
                container: .vintageSuitcase,
                tintHex: 0xD4829C
            ),
            UnpackingBoxSpec(
                id: "play-box-2",
                rect: CGRect(x: 450, y: 640, width: 132, height: 108),
                items: [
                    UnpackingItemSpec(id: "play-5", kind: .fairyLights, color: 7),
                    UnpackingItemSpec(id: "play-6", kind: .musicBox, color: 7),
                    UnpackingItemSpec(id: "play-7", kind: .star, color: 2),
                    UnpackingItemSpec(id: "play-8", kind: .block, color: 0),
                    UnpackingItemSpec(id: "play-9", kind: .block, color: 4),
                    UnpackingItemSpec(id: "play-15", kind: .nightLight, color: 2),
                ],
                container: .cardboardBox,
                tintHex: 0xD4AB7B
            ),
            UnpackingBoxSpec(
                id: "play-box-3",
                rect: CGRect(x: 790, y: 638, width: 132, height: 108),
                items: [
                    UnpackingItemSpec(id: "play-10", kind: .artPoster, color: 1),
                    UnpackingItemSpec(id: "play-11", kind: .plushCat, color: 4),
                    UnpackingItemSpec(id: "play-12", kind: .car, color: 0),
                    UnpackingItemSpec(id: "play-13", kind: .hat, color: 2),
                    UnpackingItemSpec(id: "play-16", kind: .book, color: 6),
                    UnpackingItemSpec(id: "play-17", kind: .duck, color: 2),
                ],
                container: .wovenBasket,
                tintHex: 0xC9A47A
            ),
        ]
    )

    // MARK: 8. Dreamy Starlight Balcony (2 containers, 16 items)

    static let starlightBalcony: UnpackingRoomSpec = UnpackingRoomSpec(
        id: .starlightBalcony,
        floorY: 748,
        surfaces: [
            SurfaceZone(id: "bal-wall", kind: .wall, rect: CGRect(x: 245, y: 120, width: 534, height: 138), restY: 258),
            SurfaceZone(id: "bal-shelf-l", kind: .shelf, rect: CGRect(x: 56, y: 236, width: 224, height: 54), restY: 286),
            SurfaceZone(id: "bal-shelf-r", kind: .shelf, rect: CGRect(x: 744, y: 236, width: 224, height: 54), restY: 286),
            SurfaceZone(id: "bal-daybed", kind: .bed, rect: CGRect(x: 76, y: 432, width: 432, height: 86), restY: 512),
            SurfaceZone(id: "bal-bistro", kind: .desk, rect: CGRect(x: 590, y: 432, width: 338, height: 74), restY: 502),
            SurfaceZone(id: "bal-floor", kind: .floor, rect: CGRect(x: 76, y: 622, width: 872, height: 134), restY: 748),
        ],
        boxes: [
            UnpackingBoxSpec(
                id: "bal-box-1",
                rect: CGRect(x: 214, y: 640, width: 134, height: 108),
                items: [
                    UnpackingItemSpec(id: "bal-0", kind: .fairyLights, color: 2),
                    UnpackingItemSpec(id: "bal-1", kind: .plant, color: 3),
                    UnpackingItemSpec(id: "bal-2", kind: .succulentPot, color: 7),
                    UnpackingItemSpec(id: "bal-3", kind: .plushBunny, color: 5),
                    UnpackingItemSpec(id: "bal-4", kind: .diaryBook, color: 7),
                    UnpackingItemSpec(id: "bal-5", kind: .slippers, color: 10),
                    UnpackingItemSpec(id: "bal-11", kind: .plushCat, color: 6),
                    UnpackingItemSpec(id: "bal-12", kind: .book, color: 5),
                ],
                container: .vintageSuitcase,
                tintHex: 0x8E9ED6
            ),
            UnpackingBoxSpec(
                id: "bal-box-2",
                rect: CGRect(x: 688, y: 640, width: 134, height: 108),
                items: [
                    UnpackingItemSpec(id: "bal-6", kind: .flowerVase, color: 5),
                    UnpackingItemSpec(id: "bal-7", kind: .teapot, color: 6),
                    UnpackingItemSpec(id: "bal-8", kind: .mug, color: 2),
                    UnpackingItemSpec(id: "bal-9", kind: .nightLight, color: 2),
                    UnpackingItemSpec(id: "bal-10", kind: .star, color: 2),
                    UnpackingItemSpec(id: "bal-13", kind: .teaCaddy, color: 6),
                    UnpackingItemSpec(id: "bal-14", kind: .storyGlobe, color: 5),
                    UnpackingItemSpec(id: "bal-15", kind: .musicBox, color: 6),
                ],
                container: .wovenBasket,
                tintHex: 0xCCA170
            ),
        ]
    )

    // MARK: 9. Cozy Garden Shed (2 containers, 14 items)

    static let gardenShed: UnpackingRoomSpec = UnpackingRoomSpec(
        id: .gardenShed,
        floorY: 748,
        surfaces: [
            SurfaceZone(id: "shed-upper", kind: .shelf, rect: CGRect(x: 582, y: 174, width: 313, height: 106), restY: 280),
            SurfaceZone(id: "shed-lower", kind: .shelf, rect: CGRect(x: 582, y: 298, width: 313, height: 106), restY: 404),
            SurfaceZone(id: "shed-worktop", kind: .desk, rect: CGRect(x: 104, y: 357, width: 388, height: 115), restY: 472),
            SurfaceZone(id: "shed-floor", kind: .floor, rect: CGRect(x: 65, y: 636, width: 894, height: 112), restY: 748),
        ],
        boxes: [
            UnpackingBoxSpec(
                id: "shed-box-1",
                rect: CGRect(x: 154, y: 642, width: 132, height: 106),
                items: [
                    UnpackingItemSpec(id: "shed-0", kind: .wateringCan, color: 5),
                    UnpackingItemSpec(id: "shed-1", kind: .seedPacket, color: 7),
                    UnpackingItemSpec(id: "shed-2", kind: .handTrowel, color: 2),
                    UnpackingItemSpec(id: "shed-3", kind: .plant, color: 3),
                    UnpackingItemSpec(id: "shed-8", kind: .flowerVase, color: 2),
                    UnpackingItemSpec(id: "shed-9", kind: .jar, color: 3),
                    UnpackingItemSpec(id: "shed-10", kind: .mug, color: 1),
                ],
                container: .wovenBasket,
                tintHex: 0x8CB88E
            ),
            UnpackingBoxSpec(
                id: "shed-box-2",
                rect: CGRect(x: 742, y: 642, width: 132, height: 106),
                items: [
                    UnpackingItemSpec(id: "shed-4", kind: .rainBoots, color: 2),
                    UnpackingItemSpec(id: "shed-5", kind: .succulentPot, color: 7),
                    UnpackingItemSpec(id: "shed-6", kind: .sunHat, color: 2),
                    UnpackingItemSpec(id: "shed-7", kind: .seedPacket, color: 3),
                    UnpackingItemSpec(id: "shed-11", kind: .jam, color: 0),
                    UnpackingItemSpec(id: "shed-12", kind: .teaCaddy, color: 3),
                    UnpackingItemSpec(id: "shed-13", kind: .plant, color: 1),
                ],
                container: .cardboardBox,
                tintHex: 0xC9A47A
            ),
        ]
    )

    // MARK: 10. Sunlit Reading Loft (2 containers, 16 items)

    static let readingLoft: UnpackingRoomSpec = UnpackingRoomSpec(
        id: .readingLoft,
        floorY: 748,
        surfaces: [
            SurfaceZone(id: "loft-shelf-1", kind: .shelf, rect: CGRect(x: 72, y: 182, width: 326, height: 84), restY: 266),
            SurfaceZone(id: "loft-shelf-2", kind: .shelf, rect: CGRect(x: 72, y: 310, width: 326, height: 84), restY: 394),
            SurfaceZone(id: "loft-shelf-3", kind: .shelf, rect: CGRect(x: 72, y: 438, width: 326, height: 84), restY: 522),
            SurfaceZone(id: "loft-wall", kind: .wall, rect: CGRect(x: 454, y: 122, width: 486, height: 148), restY: 270),
            SurfaceZone(id: "loft-seat", kind: .bed, rect: CGRect(x: 446, y: 422, width: 498, height: 92), restY: 514),
            SurfaceZone(id: "loft-table", kind: .desk, rect: CGRect(x: 432, y: 526, width: 244, height: 66), restY: 592),
            SurfaceZone(id: "loft-floor", kind: .floor, rect: CGRect(x: 76, y: 622, width: 872, height: 126), restY: 748),
        ],
        boxes: [
            UnpackingBoxSpec(
                id: "loft-box-1",
                rect: CGRect(x: 164, y: 638, width: 136, height: 110),
                items: [
                    UnpackingItemSpec(id: "loft-0", kind: .storyGlobe, color: 5),
                    UnpackingItemSpec(id: "loft-1", kind: .diaryBook, color: 0),
                    UnpackingItemSpec(id: "loft-2", kind: .book, color: 3),
                    UnpackingItemSpec(id: "loft-3", kind: .book, color: 6),
                    UnpackingItemSpec(id: "loft-4", kind: .nightLight, color: 2),
                    UnpackingItemSpec(id: "loft-10", kind: .book, color: 1),
                    UnpackingItemSpec(id: "loft-11", kind: .alarmClock, color: 10),
                    UnpackingItemSpec(id: "loft-12", kind: .artPoster, color: 2),
                ],
                container: .vintageSuitcase,
                tintHex: 0xF2A45A
            ),
            UnpackingBoxSpec(
                id: "loft-box-2",
                rect: CGRect(x: 730, y: 638, width: 136, height: 110),
                items: [
                    UnpackingItemSpec(id: "loft-5", kind: .teaCaddy, color: 4),
                    UnpackingItemSpec(id: "loft-6", kind: .mug, color: 0),
                    UnpackingItemSpec(id: "loft-7", kind: .plushCat, color: 1),
                    UnpackingItemSpec(id: "loft-8", kind: .fairyLights, color: 2),
                    UnpackingItemSpec(id: "loft-9", kind: .slippers, color: 7),
                    UnpackingItemSpec(id: "loft-13", kind: .teapot, color: 2),
                    UnpackingItemSpec(id: "loft-14", kind: .succulentPot, color: 3),
                    UnpackingItemSpec(id: "loft-15", kind: .plushBunny, color: 7),
                ],
                container: .wovenBasket,
                tintHex: 0xD4AB7B
            ),
        ]
    )
}

// MARK: - Storybook Full-Room Plate Cache & Flat Container Art

final class UnpackingPlateCache {
    static let shared = UnpackingPlateCache()
    private var images: [UnpackingRoomID: UIImage] = [:]

    func plate(for room: UnpackingRoomID) -> UIImage? {
        if let cached = images[room] { return cached }
        let name = "unpacking-room-\(room.rawValue)"
        let url = GameFiles.url(name, "png", game: "Tidy")
            ?? Bundle(for: UnpackingPlateCache.self).url(forResource: name, withExtension: "png", subdirectory: "Games/Tidy")
        guard let url, let img = UIImage(contentsOfFile: url.path) else { return nil }
        images[room] = img
        return img
    }
}

enum UnpackingRoomArt {
    static func wallColors(for room: UnpackingRoomID) -> (Color, Color) {
        switch room {
        case .bedroom: return (Color(hex: 0xFAD4DE), Color(hex: 0xF5B8C8))
        case .cozyWardrobe: return (Color(hex: 0xFCDAC7), Color(hex: 0xF6BFA2))
        case .bathroom: return (Color(hex: 0xC8EFE6), Color(hex: 0xA6DFD4))
        case .koreanKitchen: return (Color(hex: 0xFCE3B8), Color(hex: 0xF6CC8E))
        case .livingRoom: return (Color(hex: 0xCCE7CD), Color(hex: 0xAED8B3))
        case .artNook: return (Color(hex: 0xFCE5A2), Color(hex: 0xF7D27B))
        case .fairyPlayroom: return (Color(hex: 0xDDD0F8), Color(hex: 0xC7B4ED))
        case .starlightBalcony: return (Color(hex: 0xBCC5EB), Color(hex: 0x9EACE0))
        case .gardenShed: return (Color(hex: 0xF2D49E), Color(hex: 0xE5BA7C))
        case .readingLoft: return (Color(hex: 0xFCE4B2), Color(hex: 0xF4CD8C))
        }
    }

    static func floorColors(for room: UnpackingRoomID) -> (TRGB, TRGB) {
        switch room {
        case .bathroom: return (TRGB(0xB2DFD4), TRGB(0xF2FAF7))
        case .koreanKitchen: return (TRGB(0xDCA86E), TRGB(0xE9BC87))
        case .starlightBalcony: return (TRGB(0xB67F4E), TRGB(0xC99565))
        case .gardenShed: return (TRGB(0xC9955E), TRGB(0xD9A972))
        default: return (TRGB(0xD8A166), TRGB(0xE6B57E))
        }
    }

    /// Full-bleed wallpaper & floorboards behind `UnpackingViewport` for ultra-wide landscape devices.
    static func backdrop(_ room: UnpackingRoomID, _ ctx: GraphicsContext, size: CGSize, floorLineY: CGFloat) {
        let (top, bot) = wallColors(for: room)
        ctx.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(Gradient(colors: [top, bot]), startPoint: .zero, endPoint: CGPoint(x: 0, y: floorLineY))
        )
        let (fDark, fLight) = floorColors(for: room)
        ctx.fill(
            Path(CGRect(x: 0, y: floorLineY, width: size.width, height: max(0, size.height - floorLineY))),
            with: .linearGradient(
                Gradient(colors: [fDark.color, fLight.color]),
                startPoint: CGPoint(x: 0, y: floorLineY),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
        ctx.fill(Path(CGRect(x: 0, y: floorLineY - 18, width: size.width, height: 18)), with: .color(Theme.cream))
        ctx.fill(Path(CGRect(x: 0, y: floorLineY - 2, width: size.width, height: 2.5)), with: .color(Color(hex: 0xA8825A, alpha: 0.65)))
    }

    /// Draws the complete `1024 x 834` room interior & furniture.
    /// Prefers our crisp 2x Retina Sunlit Storybook plates (`unpacking-room-<id>.png`),
    /// then `TidyFlat.drawRoom`, then clean flat fallback vector geometry.
    static func drawRoom(_ room: UnpackingRoomID, in ctx: GraphicsContext, time: Double = 0, warmGlow: Double = 0) {
        if let plate = UnpackingPlateCache.shared.plate(for: room) {
            ctx.draw(Image(uiImage: plate).interpolation(.high), in: CGRect(x: 0, y: 0, width: GameChromeLayout.width, height: GameChromeLayout.height))
            drawRoomAmbientLife(room, in: ctx, time: time)
            drawWarmGlow(in: ctx, warmGlow: warmGlow)
            return
        }
        if TidyFlat.drawRoom(room, in: ctx) {
            drawRoomAmbientLife(room, in: ctx, time: time)
            drawWarmGlow(in: ctx, warmGlow: warmGlow)
            return
        }
        drawRoomFallback(room, in: ctx, time: time, warmGlow: warmGlow)
    }

    /// Subtle living picture-book ambient touches (gently twinkling balcony stars, sunlit dust motes).
    private static func drawRoomAmbientLife(_ room: UnpackingRoomID, in ctx: GraphicsContext, time: Double) {
        if room == .starlightBalcony {
            let stars: [(CGFloat, CGFloat, CGFloat)] = [
                (306, 162, 7.5), (382, 140, 9.5), (468, 184, 6.5),
                (558, 146, 8.5), (626, 204, 7.0), (512, 234, 6.0),
            ]
            for (idx, (sx, sy, sr)) in stars.enumerated() {
                let twinkle = 0.55 + 0.45 * sin(time * 2.2 + Double(idx) * 1.3)
                StorybookArt.sparkle(ctx, at: CGPoint(x: sx, y: sy), radius: sr, color: Color(hex: 0xFDF2CC), opacity: twinkle)
            }
        }
    }

    private static func drawWarmGlow(in ctx: GraphicsContext, warmGlow: Double) {
        guard warmGlow > 0.01 else { return }
        let w: CGFloat = GameChromeLayout.width
        let h: CGFloat = GameChromeLayout.height
        ctx.fill(
            Path(CGRect(x: 0, y: 0, width: w, height: h)),
            with: .radialGradient(
                Gradient(colors: [
                    Color(hex: 0xFFF4C4, alpha: 0.24 * warmGlow),
                    Color(hex: 0xFFE39E, alpha: 0.09 * warmGlow),
                    .clear,
                ]),
                center: CGPoint(x: w * 0.5, y: h * 0.40),
                startRadius: 24,
                endRadius: 580
            )
        )
    }

    /// Clean flat fallback if PNG plates are ever absent (e.g. stripped test bundles).
    private static func drawRoomFallback(_ room: UnpackingRoomID, in ctx: GraphicsContext, time: Double, warmGlow: Double) {
        let w = GameChromeLayout.width
        let h = GameChromeLayout.height
        let floorLineY: CGFloat = 626
        backdrop(room, ctx, size: CGSize(width: w, height: h), floorLineY: floorLineY)
        let spec = UnpackingRooms.spec(for: room)
        for zone in spec.surfaces where zone.kind != .floor && zone.kind != .wall {
            let plank = CGRect(x: zone.rect.minX, y: zone.restY, width: zone.rect.width, height: 16)
            ctx.fill(Path(roundedRect: plank, cornerRadius: 6), with: .color(Theme.timber))
            ctx.stroke(Path(roundedRect: plank, cornerRadius: 6), with: .color(Color(hex: 0x7C604C)), lineWidth: 2.2)
        }
        drawWarmGlow(in: ctx, warmGlow: warmGlow)
    }

    // MARK: - Interactive Honey-Oak Double Wardrobe Doors (Cozy Wardrobe)

    /// Draws animated shaker-paneled double doors over the Cozy Wardrobe armoire.
    /// `open == 0`: closed cabinet doors with brass knobs; `open == 1`: doors swung wide open to the outer edges.
    static func drawWardrobeDoors(
        _ ctx: GraphicsContext,
        rect: CGRect,
        open: CGFloat,
        highlightPulse: Double
    ) {
        let u = max(0, min(1, open))
        let halfW = rect.width * 0.5
        let ink = Color(hex: 0x6E4E39)
        let woodMid = Color(hex: 0xD29C63)
        let woodPanel = Color(hex: 0xF3D7B0)
        let woodEdge = Color(hex: 0xB37D47)
        let brass = Color(hex: 0xECC052)

        if highlightPulse > 0.05 && u < 0.25 {
            let glow = rect.insetBy(dx: -6, dy: -6)
            ctx.stroke(
                Path(roundedRect: glow, cornerRadius: 12),
                with: .color(Color(hex: 0xF4CF65, alpha: 0.72 * highlightPulse)),
                lineWidth: 5
            )
        }

        // Smooth swing: as doors open 0 -> 0.55 they narrow inward toward the hinges,
        // and from 0.55 -> 1 they fold outward onto the left/right edges framing the cabinet!
        let leftRect: CGRect
        let rightRect: CGRect
        let foldedOut = u > 0.55
        if !foldedOut {
            let closeFrac = max(0.08, cos(Double(u / 0.55) * .pi * 0.46))
            let leafW = halfW * CGFloat(closeFrac)
            leftRect = CGRect(x: rect.minX, y: rect.minY, width: leafW, height: rect.height)
            rightRect = CGRect(x: rect.maxX - leafW, y: rect.minY, width: leafW, height: rect.height)
        } else {
            let foldT = (u - 0.55) / 0.45
            let leafW = max(18, 28 * foldT + 14 * (1 - foldT))
            leftRect = CGRect(x: rect.minX - leafW + 6, y: rect.minY + 2, width: leafW, height: rect.height - 4)
            rightRect = CGRect(x: rect.maxX - 6, y: rect.minY + 2, width: leafW, height: rect.height - 4)
        }

        let leaves: [(Bool, CGRect)] = [(true, leftRect), (false, rightRect)]

        // Draw cast shadows first so neither door casts a shadow on top of its partner's closed face.
        for (isLeft, leaf) in leaves {
            let shadowOffset: CGFloat = foldedOut ? (isLeft ? 5 : -5) : 0
            ctx.fill(
                Path(roundedRect: leaf.offsetBy(dx: shadowOffset, dy: 4), cornerRadius: 6),
                with: .color(Color(hex: 0x5B4333, alpha: foldedOut ? 0.14 : 0.16))
            )
        }

        // Seamless vertical meeting strip behind closed doors so zero interior peeks through corners.
        if u < 0.06 {
            let seam = CGRect(x: rect.midX - 5, y: rect.minY, width: 10, height: rect.height)
            ctx.fill(Path(seam), with: .color(woodEdge))
        }

        for (isLeft, leaf) in leaves {
            let doorPath = Path(roundedRect: leaf, cornerRadius: 5)
            ctx.fill(doorPath, with: .color(foldedOut ? woodEdge : woodMid))
            ctx.stroke(doorPath, with: .color(ink), lineWidth: 2.4)

            // Recessed shaker panels when leaf is wide enough to read cleanly
            if leaf.width >= 38 {
                let insetX = min(18, leaf.width * 0.14)
                let topPanel = CGRect(x: leaf.minX + insetX, y: leaf.minY + 20, width: leaf.width - insetX * 2, height: leaf.height * 0.48)
                let botPanel = CGRect(x: leaf.minX + insetX, y: topPanel.maxY + 18, width: leaf.width - insetX * 2, height: leaf.maxY - topPanel.maxY - 38)
                for p in [topPanel, botPanel] where p.width > 10 && p.height > 14 {
                    ctx.fill(Path(roundedRect: p, cornerRadius: 5), with: .color(woodPanel))
                    ctx.stroke(Path(roundedRect: p, cornerRadius: 5), with: .color(Color(hex: 0x9E6A3C)), lineWidth: 1.8)
                }
            }

            // Brass barrel hinges on outer edge
            let hingeX = isLeft ? (foldedOut ? leaf.maxX - 5 : leaf.minX + 2) : (foldedOut ? leaf.minX + 1 : leaf.maxX - 6)
            for hy in [rect.minY + 54, rect.maxY - 68] {
                let hinge = Path(roundedRect: CGRect(x: hingeX, y: hy, width: 5, height: 18), cornerRadius: 2)
                ctx.fill(hinge, with: .color(brass))
                ctx.stroke(hinge, with: .color(ink), lineWidth: 1.2)
            }

            // Gleaming brass round knob on inner meeting stile (or outer handle tab when folded wide open)
            let knobX: CGFloat
            if foldedOut {
                knobX = isLeft ? leaf.minX + 9 : leaf.maxX - 9
            } else {
                knobX = isLeft ? leaf.maxX - min(20, leaf.width * 0.24) : leaf.minX + min(20, leaf.width * 0.24)
            }
            let knobY = rect.midY + 8
            let knob = Path(ellipseIn: CGRect(x: knobX - 8, y: knobY - 8, width: 16, height: 16))
            ctx.fill(knob, with: .color(brass))
            ctx.stroke(knob, with: .color(ink), lineWidth: 2.0)
            ctx.fill(Path(ellipseIn: CGRect(x: knobX - 3.5, y: knobY - 4.5, width: 5, height: 4)),
                     with: .color(Color(hex: 0xFFF8D6, alpha: 0.85)))
        }
    }

    // MARK: - Flat Bluey Tactile Containers (Cardboard Box, Vintage Suitcase, Woven Basket)

    /// Legacy forwarding shim kept for compatibility.
    static func drawMovingBox(
        _ ctx: GraphicsContext,
        rect: CGRect,
        open: CGFloat,
        tapePeel: CGFloat,
        remainingCount: Int,
        kick: CGFloat,
        collapse: CGFloat,
        highlightPulse: Double
    ) {
        drawContainer(
            ctx,
            kind: .cardboardBox,
            tintHex: 0xD4AB7B,
            rect: rect,
            open: open,
            tapePeel: tapePeel,
            tissueRustle: 0,
            remainingCount: remainingCount,
            kick: kick,
            collapse: collapse,
            highlightPulse: highlightPulse,
            peekItem: nil
        )
    }

    static func drawContainer(
        _ ctx: GraphicsContext,
        kind: UnpackingContainerKind,
        tintHex: UInt32,
        rect: CGRect,
        open: CGFloat,
        tapePeel: CGFloat,
        tissueRustle: CGFloat,
        remainingCount: Int,
        kick: CGFloat,
        collapse: CGFloat,
        highlightPulse: Double,
        peekItem: UnpackingItemSpec? = nil
    ) {
        guard collapse < 0.99 else { return }
        let shrink = max(0.01, 1 - collapse)
        var g = ctx
        g.opacity = Double(max(0, 1 - collapse * 1.15))
        g.translateBy(x: rect.midX, y: rect.maxY)
        g.scaleBy(x: (1 + 0.065 * kick) * shrink, y: (1 - 0.095 * kick) * shrink)
        g.translateBy(x: -rect.midX, y: -rect.maxY)

        if highlightPulse > 0.05 && collapse < 0.05 {
            let glowRect = rect.insetBy(dx: -8, dy: -8)
            g.stroke(
                Path(roundedRect: glowRect, cornerRadius: 18),
                with: .color(Color(hex: 0xF4CF65, alpha: 0.72 * highlightPulse)),
                lineWidth: 5
            )
        }

        switch kind {
        case .cardboardBox:
            drawCardboardBox(g, rect: rect, tintHex: tintHex, open: open, tapePeel: tapePeel,
                             tissueRustle: tissueRustle, remainingCount: remainingCount, collapse: collapse, peekItem: peekItem)
        case .vintageSuitcase:
            drawVintageSuitcase(g, rect: rect, tintHex: tintHex, open: open, latchPop: tapePeel,
                                tissueRustle: tissueRustle, remainingCount: remainingCount, collapse: collapse, peekItem: peekItem)
        case .wovenBasket:
            drawWovenBasket(g, rect: rect, tintHex: tintHex, open: open,
                            tissueRustle: tissueRustle, remainingCount: remainingCount, collapse: collapse, peekItem: peekItem)
        }
    }

    /// Renders the next treasure gently peeking out of the open container mouth behind the front rim.
    private static func drawPeekingItem(
        _ g: GraphicsContext,
        spec: UnpackingItemSpec?,
        mouthY: CGFloat,
        centerX: CGFloat,
        mouthWidth: CGFloat,
        open: CGFloat,
        rustle: CGFloat
    ) {
        guard let spec, open > 0.32 else { return }
        let peekT = min(1, (open - 0.32) / 0.55)
        let bob = CGFloat(sin(Double(rustle) * .pi * 2.5)) * 4 * rustle
        let itemSize = spec.kind.size
        let maxW = mouthWidth * 0.68
        let maxH: CGFloat = 58
        let scale = min(0.76, min(maxW / max(1, itemSize.width), maxH / max(1, itemSize.height)))
        var clipCtx = g
        clipCtx.clip(to: Path(CGRect(x: centerX - mouthWidth * 0.56, y: mouthY - 72, width: mouthWidth * 1.12, height: 76)))
        clipCtx.translateBy(x: centerX, y: mouthY + 12 - 22 * peekT + bob)
        clipCtx.scaleBy(x: scale, y: scale)
        UnpackingItemArt.draw(spec.kind, color: spec.color, in: clipCtx, isLit: false, interactPhase: 0, time: 0)
    }

    private static func drawTissuePeeks(_ g: GraphicsContext, mouthY: CGFloat, minX: CGFloat, width: CGFloat,
                                        open: CGFloat, rustle: CGFloat, visible: Bool) {
        guard visible, open > 0.12 else { return }
        let rise = min(1, (open - 0.12) / 0.7) * (16 + rustle * 7)
        let wobble = sin(Double(rustle) * .pi * 3) * 4.0 * Double(rustle)
        let tissueLine = Color(hex: 0xC6A984)
        let puffs: [(CGFloat, CGFloat, CGFloat, Color)] = [
            (0.24, 0.78, 22, Color(hex: 0xFDF8EE)),
            (0.50, 1.00, 26, Color(hex: 0xFFFDF7)),
            (0.76, 0.82, 21, Color(hex: 0xFDF2CC)),
        ]
        for (idx, (frac, hScale, radius, fill)) in puffs.enumerated() {
            let cx = minX + width * frac + CGFloat(wobble) * (idx == 1 ? 1 : -0.7)
            let cy = mouthY - rise * hScale + 4
            var crinkle = Path()
            crinkle.move(to: CGPoint(x: cx - radius, y: mouthY + 8))
            crinkle.addQuadCurve(to: CGPoint(x: cx - radius * 0.25, y: cy - 6),
                                 control: CGPoint(x: cx - radius * 0.9, y: cy + 2))
            crinkle.addQuadCurve(to: CGPoint(x: cx + radius * 0.45, y: cy - 3),
                                 control: CGPoint(x: cx + radius * 0.1, y: cy - 11))
            crinkle.addQuadCurve(to: CGPoint(x: cx + radius, y: mouthY + 8),
                                 control: CGPoint(x: cx + radius * 0.95, y: cy + 3))
            crinkle.closeSubpath()
            g.fill(crinkle, with: .color(fill))
            g.stroke(crinkle, with: .color(tissueLine), lineWidth: 1.8)
        }
    }

    private static func drawCardboardBox(
        _ g: GraphicsContext,
        rect: CGRect,
        tintHex: UInt32,
        open: CGFloat,
        tapePeel: CGFloat,
        tissueRustle: CGFloat,
        remainingCount: Int,
        collapse: CGFloat,
        peekItem: UnpackingItemSpec?
    ) {
        let base = TRGB(tintHex)
        let ink = Color(hex: 0x6E4E39)
        let rimY = rect.minY + 14
        let bodyRect = CGRect(x: rect.minX, y: rimY, width: rect.width, height: rect.height - 14)

        // Open box dark interior + next surprise treasure peeking out of crinkled tissue paper!
        if open > 0.05 {
            let mouth = CGRect(x: rect.minX + 6, y: rimY - 12 * open, width: rect.width - 12, height: 22 * open + 6)
            g.fill(Path(roundedRect: mouth, cornerRadius: 5), with: .color(Color(hex: 0x9C754F)))
            g.stroke(Path(roundedRect: mouth, cornerRadius: 5), with: .color(ink), lineWidth: 2)
            drawPeekingItem(g, spec: remainingCount > 0 ? peekItem : nil, mouthY: rimY + 2,
                            centerX: rect.midX, mouthWidth: rect.width - 16, open: open, rustle: tissueRustle)
            drawTissuePeeks(g, mouthY: rimY + 2, minX: rect.minX + 10, width: rect.width - 20,
                            open: open, rustle: tissueRustle, visible: remainingCount > 0)
        }

        // Swinging left & right corrugated cardboard flaps!
        let flapW = rect.width * 0.49
        let flapLift = open * 26
        let flapSpread = open * 22
        var leftFlap = Path()
        leftFlap.move(to: CGPoint(x: rect.minX, y: rimY))
        leftFlap.addLine(to: CGPoint(x: rect.minX + flapW - open * 16, y: rimY - flapLift))
        leftFlap.addLine(to: CGPoint(x: rect.minX - flapSpread, y: rimY - flapLift * 0.72 - 4))
        leftFlap.addLine(to: CGPoint(x: rect.minX - flapSpread * 0.65, y: rimY + 6 * open))
        leftFlap.closeSubpath()
        g.fill(leftFlap, with: .color(Color(hex: 0xE6C296)))
        g.stroke(leftFlap, with: .color(ink), style: StrokeStyle(lineWidth: 2.3, lineJoin: .round))

        var rightFlap = Path()
        rightFlap.move(to: CGPoint(x: rect.maxX, y: rimY))
        rightFlap.addLine(to: CGPoint(x: rect.maxX - flapW + open * 16, y: rimY - flapLift))
        rightFlap.addLine(to: CGPoint(x: rect.maxX + flapSpread, y: rimY - flapLift * 0.72 - 4))
        rightFlap.addLine(to: CGPoint(x: rect.maxX + flapSpread * 0.65, y: rimY + 6 * open))
        rightFlap.closeSubpath()
        g.fill(rightFlap, with: .color(Color(hex: 0xDFB788)))
        g.stroke(rightFlap, with: .color(ink), style: StrokeStyle(lineWidth: 2.3, lineJoin: .round))

        // Main honey-kraft box front face (two-plane flat shading!)
        let boxPath = Path(roundedRect: bodyRect, cornerRadius: 9)
        g.fill(boxPath, with: .color(base.color))
        // Right subtle warm shade band
        let shadeBand = Path(roundedRect: CGRect(x: bodyRect.maxX - 24, y: bodyRect.minY + 2, width: 22, height: bodyRect.height - 4), cornerRadius: 6)
        g.fill(shadeBand, with: .color(Color(hex: 0xB88B5D, alpha: 0.45)))
        // Crisp top lip highlight
        g.fill(Path(roundedRect: CGRect(x: bodyRect.minX + 4, y: bodyRect.minY + 2, width: bodyRect.width - 8, height: 7), cornerRadius: 3),
               with: .color(Color(hex: 0xEED0AA, alpha: 0.65)))
        g.stroke(boxPath, with: .color(ink), lineWidth: 2.6)

        // Vertical front tape tab, hand-hold cutout & cute shipping stamp sticker
        let centerTape = Path(roundedRect: CGRect(x: rect.midX - 10, y: rimY, width: 20, height: 24), cornerRadius: 3)
        g.fill(centerTape, with: .color(Color(hex: 0xF5E0B8, alpha: 0.90)))
        g.stroke(centerTape, with: .color(Color(hex: 0xC69E68)), lineWidth: 1.5)

        let handleSlot = Path(roundedRect: CGRect(x: rect.midX - 18, y: rimY + 34, width: 36, height: 10), cornerRadius: 5)
        g.fill(handleSlot, with: .color(Color(hex: 0x8F6A47)))

        // Cute storybook heart shipping label on left corner
        let stamp = CGRect(x: bodyRect.minX + 10, y: bodyRect.minY + 26, width: 22, height: 18)
        g.fill(Path(roundedRect: stamp, cornerRadius: 4), with: .color(Theme.cream))
        g.stroke(Path(roundedRect: stamp, cornerRadius: 4), with: .color(Color(hex: 0xB88B5D)), lineWidth: 1.4)
        StorybookArt.heart(g, at: CGPoint(x: stamp.midX, y: stamp.midY), size: 9, color: Color(hex: 0xE2857E))

        // Cream packing tape across top seam that VISIBLY PEELS & CURLS UP as tapePeel 0 -> 1!
        if tapePeel < 0.98 {
            let peel = max(0, min(1, tapePeel))
            let remainingLen = max(8, (rect.width - 10) * (1 - peel * 0.85))
            let startX = rect.minX + 5 + (rect.width - 10 - remainingLen)
            let flatStrip = Path(roundedRect: CGRect(x: startX, y: rimY - 6, width: remainingLen, height: 12), cornerRadius: 3)
            g.fill(flatStrip, with: .color(Color(hex: 0xF7E4BE, alpha: Double(1 - peel * 0.55))))
            g.stroke(flatStrip, with: .color(Color(hex: 0xC69B62, alpha: Double(1 - peel * 0.55))), lineWidth: 1.8)

            // Curling peeled tail rising off the left side!
            let curlLen = 16 + peel * 38
            var curl = Path()
            curl.move(to: CGPoint(x: startX, y: rimY - 6))
            curl.addQuadCurve(to: CGPoint(x: startX - curlLen * 0.55, y: rimY - 12 - peel * 28),
                              control: CGPoint(x: startX - curlLen * 0.15, y: rimY - 18 - peel * 18))
            curl.addLine(to: CGPoint(x: startX - curlLen * 0.55 + 9, y: rimY - 3 - peel * 26))
            curl.addQuadCurve(to: CGPoint(x: startX, y: rimY + 6),
                              control: CGPoint(x: startX - curlLen * 0.1, y: rimY - 6 - peel * 16))
            curl.closeSubpath()
            g.fill(curl, with: .color(Color(hex: 0xFDF2D8, alpha: Double(max(0, 1 - peel * 0.85)))))
            g.stroke(curl, with: .color(Color(hex: 0xC69B62, alpha: Double(max(0, 1 - peel * 0.85)))), lineWidth: 1.6)
        }

        // Cute cream shipping label tag with pictorial item pip dots (zero numbers/words!)
        if remainingCount > 0 && collapse < 0.05 {
            drawContainerPipTag(g, center: CGPoint(x: rect.midX, y: rect.maxY - 17), count: remainingCount, dotColor: Theme.pink)
        }
    }

    private static func drawVintageSuitcase(
        _ g: GraphicsContext,
        rect: CGRect,
        tintHex: UInt32,
        open: CGFloat,
        latchPop: CGFloat,
        tissueRustle: CGFloat,
        remainingCount: Int,
        collapse: CGFloat,
        peekItem: UnpackingItemSpec?
    ) {
        let shell = Color(hex: tintHex)
        let ink = Color(hex: 0x6B4E3D)
        let leather = Color(hex: 0xC68B59)
        let leatherDark = Color(hex: 0x9F6B3E)
        let brass = Color(hex: 0xF4CF65)

        let bodyRect = CGRect(x: rect.minX, y: rect.minY + 18, width: rect.width, height: rect.height - 18)

        // Open striped suitcase lid swinging up & back + peeking treasure!
        if open > 0.04 {
            let lidH = 42 * open + 10
            let lidRect = CGRect(x: rect.minX + 4, y: bodyRect.minY - lidH + 6, width: rect.width - 8, height: lidH)
            let lidPath = Path(roundedRect: lidRect, cornerRadius: 12)
            g.fill(lidPath, with: .color(Theme.cream))
            // Soft pastel vertical lining stripes inside open lid
            var clipLid = g
            clipLid.clip(to: lidPath)
            var sx = lidRect.minX + 10
            while sx < lidRect.maxX {
                clipLid.fill(Path(CGRect(x: sx, y: lidRect.minY, width: 8, height: lidRect.height)),
                             with: .color(shell.opacity(0.32)))
                sx += 18
            }
            g.stroke(lidPath, with: .color(shell), lineWidth: 5)
            g.stroke(lidPath, with: .color(ink), lineWidth: 2.3)

            drawPeekingItem(g, spec: remainingCount > 0 ? peekItem : nil, mouthY: bodyRect.minY + 4,
                            centerX: rect.midX, mouthWidth: rect.width - 20, open: open, rustle: tissueRustle)
            drawTissuePeeks(g, mouthY: bodyRect.minY + 4, minX: rect.minX + 12, width: rect.width - 24,
                            open: open, rustle: tissueRustle, visible: remainingCount > 0)
        } else {
            // Closed stitched leather carry handle arches above top edge!
            var handle = Path()
            handle.move(to: CGPoint(x: rect.midX - 24, y: bodyRect.minY + 2))
            handle.addQuadCurve(to: CGPoint(x: rect.midX + 24, y: bodyRect.minY + 2),
                                control: CGPoint(x: rect.midX, y: rect.minY - 6))
            g.stroke(handle, with: .color(ink), style: StrokeStyle(lineWidth: 10, lineCap: .round))
            g.stroke(handle, with: .color(leather), style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
        }

        // Main rounded vintage suitcase shell
        let shellPath = Path(roundedRect: bodyRect, cornerRadius: 16)
        g.fill(shellPath, with: .color(shell))
        // Lit top band
        g.fill(Path(roundedRect: CGRect(x: bodyRect.minX + 6, y: bodyRect.minY + 3, width: bodyRect.width - 12, height: 12), cornerRadius: 6),
               with: .color(.white.opacity(0.28)))
        g.stroke(shellPath, with: .color(ink), lineWidth: 2.6)

        // Camel leather corner caps
        for cx in [bodyRect.minX, bodyRect.maxX - 18] {
            for cy in [bodyRect.minY, bodyRect.maxY - 18] {
                let cap = Path(roundedRect: CGRect(x: cx, y: cy, width: 18, height: 18), cornerRadius: 6)
                g.fill(cap, with: .color(leather))
                g.stroke(cap, with: .color(ink), lineWidth: 1.8)
            }
        }

        // Twin vertical leather straps + brass clasps that pop up when opening!
        let popLift = latchPop * 10 * (1 - open * 0.5)
        for sx in [rect.minX + 28, rect.maxX - 40] {
            let strap = Path(roundedRect: CGRect(x: sx, y: bodyRect.minY + 2, width: 12, height: bodyRect.height - 4), cornerRadius: 3)
            g.fill(strap, with: .color(leather))
            g.stroke(strap, with: .color(leatherDark), lineWidth: 1.6)

            let buckle = Path(roundedRect: CGRect(x: sx - 2, y: bodyRect.minY + 12 - popLift, width: 16, height: 12), cornerRadius: 3.5)
            g.fill(buckle, with: .color(brass))
            g.stroke(buckle, with: .color(ink), lineWidth: 1.8)
        }

        // Cute pastel travel sticker badge on front
        StorybookArt.sparkle(g, at: CGPoint(x: rect.midX, y: bodyRect.midY - 6), radius: 10.5, color: Theme.lemonWash)

        if remainingCount > 0 && collapse < 0.05 {
            drawContainerPipTag(g, center: CGPoint(x: rect.midX, y: rect.maxY - 16), count: remainingCount, dotColor: Theme.ink)
        }
    }

    private static func drawWovenBasket(
        _ g: GraphicsContext,
        rect: CGRect,
        tintHex: UInt32,
        open: CGFloat,
        tissueRustle: CGFloat,
        remainingCount: Int,
        collapse: CGFloat,
        peekItem: UnpackingItemSpec?
    ) {
        let ink = Color(hex: 0x6E4E39)
        let wicker = Color(hex: 0xDBB281)
        let wickerShade = Color(hex: 0xBE915E)
        let liner = Color(hex: tintHex)
        let rimY = rect.minY + 20
        let bodyRect = CGRect(x: rect.minX + 4, y: rimY, width: rect.width - 8, height: rect.height - 20)

        // Domed wicker lid lifting & tilting back as open 0 -> 1!
        var lidCtx = g
        let hinge = CGPoint(x: rect.minX + 12, y: rimY)
        lidCtx.translateBy(x: hinge.x, y: hinge.y)
        lidCtx.rotate(by: .radians(-Double(open) * 1.12))
        lidCtx.translateBy(x: -hinge.x, y: -hinge.y)
        let lidRect = CGRect(x: rect.minX, y: rimY - 18, width: rect.width, height: 22)
        let lidPath = Path(roundedRect: lidRect, cornerRadius: 11)
        lidCtx.fill(lidPath, with: .color(wicker))
        lidCtx.stroke(lidPath, with: .color(ink), lineWidth: 2.4)
        // Little wooden knob on lid
        lidCtx.fill(Path(ellipseIn: CGRect(x: rect.midX - 8, y: rimY - 25, width: 16, height: 11)), with: .color(wickerShade))
        lidCtx.stroke(Path(ellipseIn: CGRect(x: rect.midX - 8, y: rimY - 25, width: 16, height: 11)), with: .color(ink), lineWidth: 2)

        // Open basket interior + peeking treasure + tissue peeks
        if open > 0.06 {
            let mouth = Path(ellipseIn: CGRect(x: bodyRect.minX + 4, y: rimY - 8, width: bodyRect.width - 8, height: 18))
            g.fill(mouth, with: .color(Color(hex: 0x946D48)))
            drawPeekingItem(g, spec: remainingCount > 0 ? peekItem : nil, mouthY: rimY + 2,
                            centerX: rect.midX, mouthWidth: bodyRect.width - 14, open: open, rustle: tissueRustle)
            drawTissuePeeks(g, mouthY: rimY + 2, minX: bodyRect.minX + 8, width: bodyRect.width - 16,
                            open: open, rustle: tissueRustle, visible: remainingCount > 0)
        }

        // Tapered rounded woven basket body
        var body = Path()
        body.move(to: CGPoint(x: bodyRect.minX, y: bodyRect.minY + 6))
        body.addLine(to: CGPoint(x: bodyRect.maxX, y: bodyRect.minY + 6))
        body.addLine(to: CGPoint(x: bodyRect.maxX - 10, y: bodyRect.maxY - 6))
        body.addQuadCurve(to: CGPoint(x: bodyRect.minX + 10, y: bodyRect.maxY - 6),
                          control: CGPoint(x: bodyRect.midX, y: bodyRect.maxY + 4))
        body.closeSubpath()
        g.fill(body, with: .color(wicker))

        // Crisp flat horizontal & vertical weave ribs
        var weaveCtx = g
        weaveCtx.clip(to: body)
        for row in 0..<5 {
            let y = bodyRect.minY + 18 + CGFloat(row) * 15
            weaveCtx.stroke(Path { p in p.move(to: CGPoint(x: bodyRect.minX, y: y)); p.addLine(to: CGPoint(x: bodyRect.maxX, y: y)) },
                            with: .color(wickerShade), lineWidth: 2.2)
            var x = bodyRect.minX + (row.isMultiple(of: 2) ? 14 : 26)
            while x < bodyRect.maxX {
                weaveCtx.fill(Path(roundedRect: CGRect(x: x, y: y - 5, width: 12, height: 10), cornerRadius: 3),
                              with: .color(Color(hex: 0xE8C79B, alpha: 0.72)))
                x += 26
            }
        }
        g.stroke(body, with: .color(ink), lineWidth: 2.5)

        // Scalloped pastel cloth liner folded neatly over rim + charming center ribbon knot
        let trim = Path(roundedRect: CGRect(x: bodyRect.minX - 2, y: bodyRect.minY - 2, width: bodyRect.width + 4, height: 18), cornerRadius: 8)
        g.fill(trim, with: .color(Theme.cream))
        g.fill(Path(roundedRect: CGRect(x: bodyRect.minX + 4, y: bodyRect.minY + 3, width: bodyRect.width - 8, height: 6), cornerRadius: 3),
               with: .color(liner.opacity(0.78)))
        g.stroke(trim, with: .color(ink), lineWidth: 2.2)
        g.fill(Path(ellipseIn: CGRect(x: rect.midX - 6, y: bodyRect.minY + 2, width: 12, height: 9)), with: .color(liner))
        g.stroke(Path(ellipseIn: CGRect(x: rect.midX - 6, y: bodyRect.minY + 2, width: 12, height: 9)), with: .color(ink), lineWidth: 1.5)

        if remainingCount > 0 && collapse < 0.05 {
            drawContainerPipTag(g, center: CGPoint(x: rect.midX, y: rect.maxY - 17), count: remainingCount, dotColor: Theme.eucalyptusShade)
        }
    }

    private static func drawContainerPipTag(_ g: GraphicsContext, center: CGPoint, count: Int, dotColor: Color) {
        let dots = min(count, 9)
        let spacing: CGFloat = dots > 6 ? 10 : 12
        let radius: CGFloat = dots > 6 ? 2.9 : 3.3
        let tagW = CGFloat(dots) * spacing + 14
        let tagRect = CGRect(x: center.x - tagW * 0.5, y: center.y - 9, width: tagW, height: 18)
        g.fill(Path(roundedRect: tagRect, cornerRadius: 9), with: .color(Theme.cream.opacity(0.96)))
        g.stroke(Path(roundedRect: tagRect, cornerRadius: 9), with: .color(Theme.ledge), lineWidth: 1.6)
        let startX = center.x - CGFloat(dots - 1) * spacing * 0.5
        for i in 0..<dots {
            let cx = startX + CGFloat(i) * spacing
            g.fill(Path(ellipseIn: CGRect(x: cx - radius, y: center.y - radius, width: radius * 2, height: radius * 2)), with: .color(dotColor))
        }
    }
}
