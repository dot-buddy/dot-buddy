// Demo GIFs for the README, drawn offscreen with the app's own sprite and bubble renderers (no screen recording, nothing private on screen).
//   DotBuddy --demo-gif <out.gif> [hero|jump|characters|chara:<id>]   (chara:<id> = a short loop of one character, used for community previews)
import AppKit
import ImageIO
import UniformTypeIdentifiers

/// One pet dot = P pixels, one bubble dot = B pixels (Galmuri small at 2x: the same ratio the app uses on a Retina screen)
private let P = 4, B = 3, FPS = 12.0

private struct Stage {
  let W: Int, H: Int, floorY: Int
  let ctx: CGContext
  init(_ w: Int, _ h: Int, floorY: Int) {
    W = w; H = h; self.floorY = floorY
    ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: RGB_SPACE, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .none
  }
  /// A calm desktop: soft gradient, one app window on the right, the Dock edge as the floor
  func backdrop(window: CGRect? = nil) {
    let top = CGColor(red: 0.80, green: 0.87, blue: 0.95, alpha: 1), bottom = CGColor(red: 0.95, green: 0.90, blue: 0.84, alpha: 1)
    let g = CGGradient(colorsSpace: RGB_SPACE, colors: [bottom, top] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: H), options: [])
    if let r = window {
      ctx.setFillColor(CGColor(gray: 0, alpha: 0.10)); ctx.addPath(CGPath(roundedRect: r.offsetBy(dx: 0, dy: -4), cornerWidth: 12, cornerHeight: 12, transform: nil)); ctx.fillPath()
      ctx.setFillColor(CGColor(gray: 1, alpha: 1)); ctx.addPath(CGPath(roundedRect: r, cornerWidth: 12, cornerHeight: 12, transform: nil)); ctx.fillPath()
      ctx.setFillColor(CGColor(gray: 0.93, alpha: 1)); ctx.fill(CGRect(x: r.minX, y: r.maxY - 30, width: r.width, height: 18))
      ctx.addPath(CGPath(roundedRect: CGRect(x: r.minX, y: r.maxY - 30, width: r.width, height: 30), cornerWidth: 12, cornerHeight: 12, transform: nil)); ctx.fillPath()
      for (i, c) in [(0.99, 0.37, 0.34), (0.99, 0.74, 0.18), (0.16, 0.79, 0.25)].enumerated() {
        ctx.setFillColor(CGColor(red: c.0, green: c.1, blue: c.2, alpha: 1)); ctx.fillEllipse(in: CGRect(x: r.minX + 14 + CGFloat(i) * 20, y: r.maxY - 21, width: 12, height: 12))
      }
      ctx.setFillColor(CGColor(gray: 0.86, alpha: 1))                         // a few lines of "terminal output"
      for (i, w) in [0.7, 0.5, 0.82, 0.38, 0.6].enumerated() where r.maxY - 52 - CGFloat(i) * 20 > r.minY + 10 {
        ctx.fill(CGRect(x: r.minX + 18, y: r.maxY - 52 - CGFloat(i) * 20, width: (r.width - 36) * w, height: 8))
      }
    }
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.55)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: floorY))
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.08)); ctx.fill(CGRect(x: 0, y: floorY, width: W, height: 1))
  }
  /// The pet canvas (32×40 dots, feet on row GY) with its feet at (x, footY) in pixels. Returns the y of the top of its head
  @discardableResult func pet(_ ch: Chara, _ p: Pose, x: Int, footY: Int) -> Int {
    let cv = draw(ch, p)
    guard let img = cv.image() else { return footY }
    ctx.draw(img, in: CGRect(x: x - 16 * P, y: footY - (CH - 1 - GY) * P, width: CW * P, height: CH * P))
    return footY + (GY - cv.top) * P
  }
  /// A bubble centered above (cx, bottomY)
  func bubble(_ img: CGImage?, cx: Int, bottomY: Int) {
    guard let img else { return }
    ctx.draw(img, in: CGRect(x: cx - img.width * B / 2, y: bottomY, width: img.width * B, height: img.height * B))
  }
  /// A bubble whose left edge is at x
  func bubble(_ img: CGImage?, left x: Int, bottomY: Int) {
    guard let img else { return }
    ctx.draw(img, in: CGRect(x: x, y: bottomY, width: img.width * B, height: img.height * B))
  }
  func frame() -> CGImage { ctx.makeImage()! }
}

private func writeGIF(_ frames: [CGImage], to path: String, fps: Double) -> Bool {
  guard let dst = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.gif.identifier as CFString, frames.count, nil) else { return false }
  CGImageDestinationSetProperties(dst, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
  for f in frames { CGImageDestinationAddImage(dst, f, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1 / fps]] as CFDictionary) }
  return CGImageDestinationFinalize(dst)
}

/// Pose for a pack motion at time t (frame from the pack's own fps)
private func packPose(_ ch: Chara, _ motion: String, _ t: Double, look: Int = 1) -> Pose {
  var p = Pose(); p.motion = motion; p.look = look
  if let m = ch.sprite?.motions[motion] { p.frame = Int(t * m.fps) }
  return p
}

func demoGIF(_ out: String, scene: String) -> Bool {
  registerFont(); CANVAS_BUBBLE = false
  FONT_FAMILY = FONT_FAMILIES.firstIndex { $0.id == "galmuri" } ?? 0; TEXT_SIZE = 1
  ALL_CHARAS = mergeCharas(loadCustomCharas())
  let paper = BubbleColor.fill.cg, edge = BubbleColor.edge.cg, ink = BubbleColor.ink.cg, green = BubbleColor.done.cg, gold = BubbleColor.ask.cg
  var frames: [CGImage] = []
  switch scene {
  case "jump":                                                                   // the README's first picture: a session in another tab finishes → the bubble says so → click → that tab
    let S = 7, Z = 4, st = Stage(960, 540, floorY: 0), c = st.ctx, FP = 20.0
    let pip = findChara("pip")
    let term = CGRect(x: 70, y: 24, width: 560, height: 212), other = CGRect(x: 520, y: 14, width: 380, height: 262), top = Int(term.maxY)
    func col(_ h: String, _ a: CGFloat = 1) -> CGColor { cg(h).copy(alpha: a)! }
    func words(_ s: String, _ color: CGColor, _ x: Int, _ y: Int, _ z: Int = 3) {     // pixel text, bottom-left at (x, y)
      let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: textFont(), .foregroundColor: color]) as CFAttributedString)
      let w = Int(ceil(CTLineGetTypographicBounds(line, nil, nil, nil))) + 1, h = 14
      let t = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: RGB_SPACE, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      t.setShouldAntialias(false); t.textPosition = CGPoint(x: 0, y: 3); CTLineDraw(line, t)
      c.draw(t.makeImage()!, in: CGRect(x: x, y: y - 3 * z, width: w * z, height: h * z))
    }
    func box(_ r: CGRect, _ fill: String) { c.setFillColor(col(fill)); c.fill(r) }
    func lights(_ r: CGRect, _ on: Bool) { for (k, h) in ["#ff6b5e", "#ffc93c", "#4ecb71"].enumerated() { box(CGRect(x: Int(r.minX) + 15 + k * 22, y: Int(r.maxY) - 24, width: 14, height: 14), on ? h : "#8b90a8") } }
    func terminal(tab: Int, front: Bool) {
      c.setFillColor(col("#0b1030", front ? 0.35 : 0.22)); c.fill(term.offsetBy(dx: 8, dy: -8))
      box(term, "#20243f"); box(CGRect(x: term.minX, y: term.maxY - 34, width: term.width, height: 34), "#323757"); lights(term, front)
      for (k, name) in ["web-app", "fix-login"].enumerated() {
        let r = CGRect(x: term.minX + CGFloat(96 + k * 190), y: term.maxY - 34, width: 182, height: 30)
        box(r, k == tab ? "#20243f" : "#3d4368"); words(name, col(k == tab ? "#ffffff" : "#a9afd0"), Int(r.minX) + 16, Int(r.minY) + 8)
      }
      let rows: [(String, String)] = tab == 0 ? [("$ npm run dev", "#ffffff"), (T("5173 포트에서 실행 중", "ready on port 5173"), "#8fd8a4"), ("GET /  200", "#a9afd0"), ("GET /cart  200", "#a9afd0")]
        : [(T("> 로그인 오류 고쳐 줘", "> fix the login redirect"), "#ffffff"), (T("auth.ts 수정", "Edited auth.ts"), "#a9afd0"), (T("테스트 42개 통과", "42 tests passed"), "#8fd8a4"), (T("다 됐어요.", "All done."), "#ffffff")]
      for (k, r) in rows.enumerated() { words(r.0, col(r.1), Int(term.minX) + 24, Int(term.maxY) - 70 - k * 38) }
    }
    func browser(front: Bool) {
      c.setFillColor(col("#0b1030", front ? 0.35 : 0.22)); c.fill(other.offsetBy(dx: 8, dy: -8))
      box(other, "#f7f3ea"); box(CGRect(x: other.minX, y: other.maxY - 34, width: other.width, height: 34), "#dfd7c6"); lights(other, front)
      box(CGRect(x: other.minX + 96, y: other.maxY - 28, width: 250, height: 22), "#f7f3ea")
      box(CGRect(x: other.minX + 24, y: other.maxY - 134, width: 332, height: 78), "#bcd7f2")
      for (k, w) in [1.0, 0.86, 0.5].enumerated() { box(CGRect(x: Int(other.minX) + 24, y: Int(other.maxY) - 166 - k * 30, width: Int(332 * w), height: 12), "#d3cab8") }
    }
    let arrow = ["X..........", "XX.........", "XoX........", "XooX.......", "XoooX......", "XooooX.....", "XoooooX....", "XooooooX...", "XoooooooX..", "XooooooooX.", "XoooooXXXXX", "XooXooX....", "XoX.XooX...", "XX..XooX...", "X....XooX..", ".....XooX..", "......XX..."]
    func cursor(_ x: Int, _ y: Int) {                                              // its tip at (x, y)
      for (r, row) in arrow.enumerated() { for (q, ch) in row.enumerated() where ch != "." { box(CGRect(x: x + q * 3, y: y - (r + 1) * 3, width: 3, height: 3), ch == "X" ? "#1f2433" : "#ffffff") } }
    }
    func pet(_ p: Pose, _ x: Int, _ y: Int) -> Int {
      let cv = draw(pip, p); c.draw(cv.image()!, in: CGRect(x: x - 16 * S, y: y - (CH - 1 - GY) * S, width: CW * S, height: CH * S)); return y + (GY - cv.top) * S
    }
    func up(_ img: CGImage?, _ cx: Int, _ y: Int) { if let img { c.draw(img, in: CGRect(x: cx - img.width * Z / 2, y: y, width: img.width * Z, height: img.height * Z)) } }
    let ease = { (u: Double) -> Double in let v = min(1, max(0, u)); return v * v * (3 - 2 * v) }
    let px = 250, doneAt = 2.4, clickAt = 5.0, end = 7.6
    let done = noticeImage([("fix-login", ink), (T("끝났어요!", "Done!"), green)], fill: paper, edge: edge), say = T("테스트 돌리는 중~", "Running the tests~")
    for i in 0..<Int(FP * end) {
      let t = Double(i) / FP, jumped = t >= clickAt + 0.12
      let g = CGGradient(colorsSpace: RGB_SPACE, colors: [cg("#f1e3d3"), cg("#c3daf1")] as CFArray, locations: [0, 1])!
      c.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: st.H), options: [])
      if jumped { browser(front: false); terminal(tab: 1, front: true) } else { terminal(tab: 0, front: false); browser(front: true) }
      var head = top
      if t < doneAt {
        var p = packPose(pip, "work", t); p.laptop = Int(t * 6) % 2; head = pet(p, px, top)
        if t > 0.3 { up(noticeImage([(say, ink)], fill: BubbleColor.chatFill.cg, edge: BubbleColor.chatEdge.cg, reveal: Int((t - 0.3) * 18) + 1), px, head + 6) }
      } else if !jumped {
        let u = t - doneAt; var p = packPose(pip, "cheer", t); p.confetti = min(1, u / 1.6); p.fx = 2; p.fxK = min(1, u / 2)
        let hop = u < 0.4 ? Int(sin(u / 0.4 * .pi) * 28) : 0; head = pet(p, px, top + hop) - hop; up(done, px, head + 6)
      } else { head = pet(packPose(pip, t < clickAt + 1.4 ? "happy" : "idle", t), px, top) }
      let from = (690.0, 150.0), to = (Double(px) + 58, Double(top) + 214), u = ease((t - 3.6) / 1.1)
      let mx = Int(from.0 + (to.0 - from.0) * u), my = Int(from.1 + (to.1 - from.1) * u + sin(u * .pi) * 30)
      if t >= clickAt - 0.05, t < clickAt + 0.3 { let r = 10 + Int((t - clickAt + 0.05) * 90) / 4 * 4; c.setStrokeColor(col("#ff8a3d")); c.setLineWidth(5); c.stroke(CGRect(x: mx - r, y: my - r, width: 2 * r, height: 2 * r)) }
      cursor(mx, my)
      frames.append(st.frame())
    }
  case "characters":
    let ids = ["pip", "mandu", "acorn", "sprout", "cloud", "candle", "pebble"], st = Stage(720, 200, floorY: 36)
    let acts = ["idle", "wave", "walk", "cheer", "work", "hum"]
    for i in 0..<Int(FPS * 6) {
      let t = Double(i) / FPS
      st.backdrop()
      for (k, id) in ids.enumerated() {
        let ch = findChara(id), m = acts[(k + Int(t / 1.5)) % acts.count]
        var p = packPose(ch, m, t + Double(k) * 0.3)
        if m == "work" { p.laptop = Int(t * 6) % 2 }
        st.pet(ch, p, x: 54 + k * 102, footY: st.floorY)
      }
      frames.append(st.frame())
    }
  case "event:party", "event:santa":                                              // EVENTS.md: the seven built-ins dressed for the day (santa also gets the snow)
    let santa = scene == "event:santa"
    let ids = ["pip", "mandu", "acorn", "sprout", "cloud", "candle", "pebble"], st = Stage(720, 200, floorY: 36)
    let acts = ["idle", "wave", "hum", "cheer", "work", "happy"]
    for i in 0..<Int(FPS * 6) {
      let t = Double(i) / FPS
      st.backdrop()
      for (k, id) in ids.enumerated() {
        let ch = findChara(id), m = acts[(k + Int(t / 1.5)) % acts.count]
        var p = packPose(ch, m, t + Double(k) * 0.3)
        if m == "work" { p.laptop = Int(t * 6) % 2 }
        if santa { p.santa = true; p.snow = (t / 4.5 + Double(k) * 0.17).truncatingRemainder(dividingBy: 1) } else { p.party = true }
        st.pet(ch, p, x: 54 + k * 102, footY: st.floorY)
      }
      frames.append(st.frame())
    }
  case let s where s.hasPrefix("chara:"):                                       // one character: idle → walk → work → cheer → wave, for the community gallery
    let id = String(s.dropFirst(6))
    let bare = { (s: String) in s.replacingOccurrences(of: "pack:", with: "").replacingOccurrences(of: "custom:", with: "") }
    guard ALL_CHARAS.contains(where: { $0.id == id || bare($0.id) == bare(id) }) else { return false }   // a pack can stand in for a built-in of the same name
    let ch = findChara(id), st = Stage(220, 120, floorY: 12)
    let acts = ["idle", "walk", "work", "cheer", "wave"], each = 1.6
    for i in 0..<Int(FPS * each * Double(acts.count)) {
      let t = Double(i) / FPS, k = Int(t / each), m = acts[k], u = t - Double(k) * each
      st.backdrop()
      var p = packPose(ch, m, t)
      if m == "work" { p.laptop = Int(t * 6) % 2 }
      let x = m == "walk" ? 80 + Int(60 * u / each) : (k > 1 ? 140 : 80)
      st.pet(ch, p, x: x, footY: st.floorY)
      frames.append(st.frame())
    }
  default:                                                                       // hero: stroll along a window's top edge → work → done (✓) → question (?)
    let ch = findChara("pip"), st = Stage(720, 360, floorY: 20)
    let win = CGRect(x: 300, y: 34, width: 380, height: 120), top = Int(win.maxY)
    let walkFrom = 330, walkTo = 470
    let done = noticeImage([("api-server", ink), (T("끝났어요!", "Done!"), green)], fill: paper, edge: edge)
    let badge = noticeImage([("1", green)], fill: BubbleColor.doneFill.cg, edge: edge, check: true)
    let ask = noticeImage([("web-app", ink), (T("물어볼 게 있대요", "Has a question for you"), gold)], fill: BubbleColor.askFill.cg, edge: edge)
    let say = T("테스트 돌리는 중~", "Running the tests~")
    for i in 0..<Int(FPS * 12) {
      let t = Double(i) / FPS
      st.backdrop(window: win)
      switch t {
      case ..<2.5:                                                               // stroll along the window's top edge
        let x = walkFrom + Int(Double(walkTo - walkFrom) * t / 2.5)
        st.pet(ch, packPose(ch, "walk", t), x: x, footY: top)
      case ..<5.5:                                                               // the agent is working: laptop out, a little chatter
        var p = packPose(ch, "work", t); p.laptop = Int(t * 6) % 2
        let head = st.pet(ch, p, x: walkTo, footY: top)
        if t > 3.0 { st.bubble(noticeImage([(say, ink)], fill: BubbleColor.chatFill.cg, edge: BubbleColor.chatEdge.cg, reveal: Int((t - 3.0) * 14) + 1), cx: walkTo, bottomY: head + 6) }
      case ..<9:                                                                 // done: a hop, confetti, the notice and the ✓ badge
        var p = packPose(ch, "cheer", t); p.confetti = min(1, (t - 5.5) / 1.6); p.fx = 2; p.fxK = min(1, (t - 5.5) / 2)
        let hop = t - 5.5 < 0.4 ? Int(sin((t - 5.5) / 0.4 * .pi) * 20) : 0
        let head = st.pet(ch, p, x: walkTo, footY: top + hop) - hop
        st.bubble(done, cx: walkTo, bottomY: head + 6)
        st.bubble(badge, left: walkTo + (done?.width ?? 0) * B / 2 + 8, bottomY: head + 6)
      default:                                                                   // another session asks a question: wave and wait
        let head = st.pet(ch, packPose(ch, "wave", t), x: walkTo, footY: top)
        st.bubble(ask, cx: walkTo, bottomY: head + 6)
      }
      frames.append(st.frame())
    }
  }
  return writeGIF(frames, to: out, fps: scene == "jump" ? 20 : FPS)
}
