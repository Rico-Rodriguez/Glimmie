import XCTest

final class DeviceCheckUITests: XCTestCase {
    let app = XCUIApplication()
    var outDir: URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("device-check", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    func launch(_ inspect: String) {
        app.terminate()
        app.launchArguments = ["-inspect", inspect]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 25), "app did not reach foreground for \(inspect)")
        sleep(2)
    }

    func saveShot(_ name: String) {
        let shot = XCUIScreen.main.screenshot()
        let url = outDir.appendingPathComponent("\(name).png")
        try? shot.pngRepresentation.write(to: url)
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        print("SHOT \(name) \(url.path) \(shot.image.size)")
    }

    func writeText(_ name: String, _ text: String) {
        let url = outDir.appendingPathComponent(name)
        try? text.write(to: url, atomically: true, encoding: .utf8)
        print(text)
    }

    func stickerButtons() -> [XCUIElement] {
        app.buttons.allElementsBoundByIndex.filter {
            $0.isHittable && !$0.label.isEmpty && !["Back", "Hint", "Menu", "Light", "bulb", "PLAY", "Done. Return to the pack grid"].contains($0.label)
        }
    }

    func test01PortraitTrayAndBadges() {
        launch("honey")
        saveShot("honey-portrait")
        launch("pearl")
        saveShot("pearl-portrait")
        launch("tear")
        saveShot("berry-tear-or-play")
        launch("shelf")
        saveShot("shelf-grid")
        launch("sealed")
        saveShot("sealed-honey")
        launch("guided")
        saveShot("guided-pearl")
    }

    func test02PacketOpeningAndDemoMint() {
        launch("demo")
        saveShot("demo-t02-packet")
        sleep(8)
        saveShot("demo-t10-opening")
        sleep(3)
        saveShot("demo-t13-playable")
        sleep(12)
        saveShot("demo-t25-after-pair")
        sleep(8)
        saveShot("demo-t33-after-single")
    }

    func test03ReduceMotionPearlSeats() {
        launch("pearl")
        saveShot("reduce-pearl-start")
        let buttons = app.buttons.allElementsBoundByIndex
        writeText("reduce-pearl-buttons.txt", buttons.map { "\($0.label) hittable=\($0.isHittable) frame=\($0.frame)" }.joined(separator: "\n"))
        guard let piece = stickerButtons().first else {
            writeText("reduce-pearl-drag.txt", "no hittable sticker button")
            saveShot("reduce-pearl-no-button")
            return
        }
        let start = piece.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let dest = app.coordinate(withNormalizedOffset: CGVector(dx: 0.50, dy: 0.42))
        start.press(forDuration: 0.15, thenDragTo: dest)
        saveShot("reduce-pearl-drop-0")
        usleep(80_000)
        saveShot("reduce-pearl-drop-1")
        usleep(80_000)
        saveShot("reduce-pearl-drop-2")
        usleep(80_000)
        saveShot("reduce-pearl-drop-3")
        sleep(1)
        saveShot("reduce-pearl-after-settle")
        writeText("reduce-pearl-drag.txt", "dragged \(piece.label) from \(piece.frame)")
    }

    func test04LandscapeTallySmallPhone() {
        launch("fair")
        saveShot("fair-portrait-tally")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        saveShot("fair-landscape-left-tally")
        writeText("fair-landscape-left-size.txt", "\(XCUIScreen.main.screenshot().image.size)")
        XCUIDevice.shared.orientation = .landscapeRight
        sleep(2)
        saveShot("fair-landscape-right-tally")
        XCUIDevice.shared.orientation = .portrait
        sleep(1)
        launch("reward")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        saveShot("reward-landscape-left-tally")
        let labels = app.staticTexts.allElementsBoundByIndex.map { "\($0.label) frame=\($0.frame) exists=\($0.exists)" }
        writeText("reward-landscape-texts.txt", labels.joined(separator: "\n"))
        let buttons = app.buttons.allElementsBoundByIndex.map { "\($0.label) frame=\($0.frame)" }
        writeText("reward-landscape-buttons.txt", buttons.joined(separator: "\n"))
        XCUIDevice.shared.orientation = .portrait
    }

    func test05SlowPickupUnderFinger() {
        launch("pearl")
        saveShot("pickup-start")
        let buttons = stickerButtons()
        writeText("pickup-buttons.txt", buttons.map { "\($0.label) frame=\($0.frame)" }.joined(separator: "\n"))
        guard let piece = buttons.first(where: { $0.frame.minY > 200 }) ?? buttons.first else {
            writeText("pickup-result.txt", "no sticker button")
            return
        }
        let start = piece.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let mid = piece.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: -1.8))
        start.press(forDuration: 0.8, thenDragTo: mid, withVelocity: .slow, thenHoldForDuration: 1.2)
        saveShot("pickup-after-slow-drag")
        writeText("pickup-result.txt", "dragged \(piece.label) from \(piece.frame)")
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.activate()
        sleep(1)
        saveShot("pickup-after-cancel")
    }

    func test06AccessibilityOrder() {
        var report: [String] = []
        for inspect in ["shelf", "sealed", "pearl", "honey", "fair"] {
            launch(inspect)
            report.append("=== \(inspect) ===")
            report.append("buttons:")
            for (i, el) in app.buttons.allElementsBoundByIndex.enumerated() {
                report.append("  \(i) \(el.label) hittable=\(el.isHittable) frame=\(el.frame)")
            }
            report.append("staticTexts:")
            for (i, el) in app.staticTexts.allElementsBoundByIndex.enumerated() {
                report.append("  \(i) \(el.label) frame=\(el.frame)")
            }
            report.append("other:")
            for (i, el) in app.otherElements.allElementsBoundByIndex.prefix(40).enumerated() {
                if !el.label.isEmpty {
                    report.append("  \(i) \(el.label) frame=\(el.frame)")
                }
            }
            saveShot("ax-\(inspect)")
            if inspect == "pearl" {
                writeText("accessibility-tree-pearl.txt", app.debugDescription)
            }
        }
        writeText("accessibility-order.txt", report.joined(separator: "\n"))
    }
}
