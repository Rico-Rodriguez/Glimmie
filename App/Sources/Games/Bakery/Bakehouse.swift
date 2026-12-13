import SwiftUI

/// The bakehouse uses the same centre and scale as DesignCanvas. Wide phones
/// reveal more of each return wall without stretching the window or the food.
struct Bakehouse {
    var g: GraphicsContext

    func block(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ color: Color) {
        g.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r), with: .color(color))
    }

    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: Color) {
        g.fill(Path(ellipseIn: CGRect(x: x-rx, y: y-ry, width: 2*rx, height: 2*ry)), with: .color(color))
    }

    /// Give each row a common resting line, then overlap the bases with
    /// its front lip. A shadow alone leaves a gap below the square cakes.
    func breadShelf(_ x: CGFloat, _ y: CGFloat, width: CGFloat, kinds: [Int]) {
        guard !kinds.isEmpty else { return }
        block(x, y - 4, width, 18, 5, Theme.timberShade)
        let pitch = width / CGFloat(kinds.count)
        for (index, kind) in kinds.enumerated() {
            bun(x + (CGFloat(index) + 0.5) * pitch, y + 3, kind)
        }
        block(x, y, width, 8, 4, Theme.timber)
    }

    private func bun(_ x: CGFloat, _ y: CGFloat, _ kind: Int) {
        oval(x, y - 2, 34, 6, Theme.cocoa.opacity(0.18))
        switch kind % 3 {
        case 0:
            block(x-23, y-33, 46, 32, 9, Theme.skyShade)
            for i in -1...1 { block(x+CGFloat(i)*12-3, y-25, 6, 20, 3, Theme.sky) }
            oval(x, y-33, 31, 12, Theme.pinkShade)
            oval(x, y-38, 31, 12, Theme.pink)
            oval(x, y-48, 22, 11, Theme.pinkWash)
            oval(x, y-59, 8, 8, Theme.pinkShade)
        case 1:
            oval(x, y-18, 33, 18, Theme.apricotShade)
            oval(x, y-23, 33, 17, Theme.apricot)
            for dx in [-13, 0, 13] as [CGFloat] { oval(x+dx, y-30, 4, 8, Theme.lemonWash) }
        default:
            block(x-30, y-35, 60, 34, 9, Theme.apricotShade)
            block(x-30, y-24, 60, 9, 3, Theme.pinkWash)
            block(x-32, y-44, 64, 15, 6, Theme.cream)
            for dx in [-18, 0, 18] as [CGFloat] { oval(x+dx, y-49, 8, 10, Theme.pink) }
        }
    }

    func jars(_ x: CGFloat, _ y: CGFloat) {
        block(x, y, 276, 19, 7, Theme.timberShade)
        block(x, y, 276, 11, 5, Theme.timber)
        for i in 0...2 {
            let cx = x+43+CGFloat(i)*70
            let h = CGFloat(71 + 20 * (i % 2))
            block(cx-27, y-h, 54, h, 14, Theme.cream)
            block(cx-24, y-h+17, 48, h-20, 10, [Theme.apricot, Theme.mint, Theme.pink][i])
            block(cx-25, y-h-6, 50, 14, 5, Theme.timberShade)
            oval(cx, y-h*0.4, 12, 11, Theme.oat)
        }
        for dx in [-16, 0, 16] as [CGFloat] {
            oval(x+240+dx, y-54+abs(dx), 10, 24, dx < 0 ? Theme.eucalyptusShade : Theme.eucalyptus)
        }
        block(x+218, y-35, 44, 35, 9, Theme.peachShade)
        block(x+214, y-37, 52, 10, 4, Theme.peach)
    }

    func room(_ size: CGSize, kitchen: Bool) {
        let scale = min(size.width/1024, size.height/834)
        guard scale > 0 else { return }
        var local = g
        local.translateBy(x: size.width/2-512*scale, y: size.height/2-417*scale)
        local.scaleBy(x: scale, y: scale)
        Bakehouse(g: local).wall(kitchen)
    }

    private func wall(_ kitchen: Bool) {
        block(-800, -200, 2624, 1234, 0, Theme.apricotWash)
        for x in stride(from: CGFloat(-800), to: 1824, by: 62) {
            block(x, 0, 3, 796, 1, Theme.timber.opacity(0.24))
            block(x+4, 0, 2, 796, 1, Theme.cream.opacity(0.66))
            for y in stride(from: CGFloat(132), to: 590, by: 120) {
                StorybookArt.sparkle(g, at: CGPoint(x: x+32, y: y), radius: 8, color: Theme.timberShade.opacity(0.09))
            }
        }
        let x: CGFloat = kitchen ? -197 : 7
        block(x-12, 117, 333, 389, 65, Theme.timber)
        block(x, 127, 309, 366, 55, Theme.cream)
        block(x+11, 138, 287, 343, 46, Theme.skyWash)
        oval(x+90, 209, 37, 37, Theme.lemon)
        var window = g
        window.clip(to: Path(roundedRect: CGRect(x: x+11, y: 138, width: 287, height: 343), cornerRadius: 46))
        let view = Bakehouse(g: window)
        view.oval(x+22, 460, 276, 160, Theme.mint)
        view.oval(x+247, 461, 214, 133, Theme.eucalyptus)
        view.block(x+207, 270, 13, 191, 6, Theme.timberShade)
        for i in 0..<3 {
            let cx = x + [195, 240, 170][i], cy = CGFloat([239, 284, 304][i])
            view.oval(cx, cy, 51, 39, Theme.eucalyptusShade)
            view.oval(cx, cy-9, 49, 34, Theme.eucalyptus)
        }
        view.oval(x+25, 489, 235, 93, Theme.eucalyptusShade)
        block(x+148, 132, 12, 350, 4, Theme.cream)
        block(x+4, 320, 300, 12, 4, Theme.cream)
        block(x-24, 478, 357, 23, 8, Theme.timberShade)
        block(x-24, 474, 357, 15, 6, Theme.cream)
        var light = Path()
        light.move(to: CGPoint(x: x+16, y: 276))
        light.addLine(to: CGPoint(x: x+157, y: 276))
        light.addLine(to: CGPoint(x: x+728, y: 810))
        light.addLine(to: CGPoint(x: x+333, y: 810))
        light.closeSubpath()
        g.fill(light, with: .color(Theme.lemonWash.opacity(0.38)))
        jars(-319, 303)
        jars(kitchen ? 953 : 903, 301)
        jars(1067, 472)
        if !kitchen {
            // A pictorial menu and a shelf of warm loaves on the return wall.
            block(-284, 355, 232, 166, 20, Theme.timberShade)
            block(-273, 366, 210, 144, 14, Theme.ink)
            breadShelf(-263, 459, width: 190, kinds: [0, 2])
            breadShelf(858, 503, width: 206, kinds: [1, 2])
        }
        // A shallow scalloped valance leaves air above the customer's ears.
        for i in -10...20 {
            let x = CGFloat(i)*92
            let c = i.isMultiple(of: 2) ? Theme.apricot : Theme.cream
            block(x, -20, 92, 82, 0, c)
            oval(x+46, 60, 46, 29, c)
        }
        for cx in [CGFloat(328), 869] {
            block(cx-3, 0, 6, 122, 2, Theme.cocoa)
            oval(cx, 145, 21, 22, Theme.lemonWash)
            oval(cx, 136, 46, 31, Theme.mintShade)
            block(cx-51, 135, 102, 14, 7, Theme.mint)
        }
        block(-800, 752, 2624, 300, 0, Theme.timber)
        for i in -10...20 { block(CGFloat(i)*94, 752, 3, 200, 0, Theme.timberShade) }
        if kitchen {
            block(-800, 544, 2624, 318, 0, Theme.timber)
            block(-800, 544, 2624, 19, 0, Theme.timberShade)
            for y in stride(from: CGFloat(566), to: 869, by: 84) {
                block(-800, y, 2624, 3, 0, Theme.timberShade.opacity(0.6))
                block(-800, y+3, 2624, 3, 0, Theme.apricotWash.opacity(0.4))
            }
            oval(322, 613, 218, 37, Theme.timberShade.opacity(0.47))
        }
    }

    /// Local y=0 is the back of the worktop. Props rest within its 96pt depth.
    func counter() {
        block(-800, 228, 2624, 22, 0, Theme.cocoa.opacity(0.22))
        block(-800, 70, 2624, 166, 0, Theme.timberShade)
        for i in -6...10 {
            let x = CGFloat(i)*172
            block(x+5, 95, 162, 127, 11, Theme.timber)
            block(x+19, 109, 134, 96, 8, Theme.apricotWash.opacity(0.28))
            StorybookArt.heart(g, at: CGPoint(x: x+86, y: 153), size: 34, color: Theme.timberShade)
        }
        block(-800, 0, 2624, 96, 0, Theme.oat)
        block(-800, 0, 2624, 9, 0, Theme.cream)
        block(-800, 83, 2624, 16, 0, Theme.apricot)
        block(-800, 99, 2624, 8, 0, Theme.apricotShade)
        oval(103, 51, 157, 17, Theme.cocoa.opacity(0.16))
        block(-43, -141, 292, 191, 29, Theme.timberShade)
        block(-33, -131, 272, 169, 19, Theme.skyWash)
        breadShelf(-33, -53, width: 272, kinds: [0, 1, 2])
        breadShelf(-33, 32, width: 272, kinds: [4, 3, 2])
        block(-56, 39, 318, 15, 6, Theme.timber)
        block(-56, 39, 318, 6, 3, Theme.apricotWash)
    }
}
