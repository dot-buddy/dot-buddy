import AppKit

// Changing characters: the new one pops up next to the old one, they high-five, and the old one leaves (off the window's end when it is near, otherwise into the floor).
// The pet itself is the new character from the first frame, so notifications, dragging and quitting never have to know. The old one is only a picture in its own click-through window

/// A picture that isn't the pet: the character that is leaving, the high-five spark, the flying Santa hat
final class Puppet {
  let win = PetWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false), view = DotLayerView()
  init(like w: NSWindow) {
    win.isOpaque = false; win.backgroundColor = .clear; win.hasShadow = false; win.ignoresMouseEvents = true
    win.collectionBehavior = w.collectionBehavior; win.animationBehavior = .none; win.contentView = view
  }
  /// Feet at p, like the pet
  func show(_ img: CGImage?, at p: CGPoint, by pet: Pet) {
    let ds = pet.ds, r = NSRect(x: (p.x - CGFloat(CW) * ds / 2).rounded(), y: (p.y - CGFloat(CH - GY - 1) * ds).rounded(), width: CGFloat(CW) * ds, height: CGFloat(CH) * ds)
    view.image = img
    if win.frame != r { win.setFrame(r, display: false) }
    pet.stickBubble(win)
  }
  func hide() { if win.isVisible { win.orderOut(nil) } }
}

struct Handover {
  enum Exit { case none, run, fly, roll, dive }
  static let risen = 0.5, crouch = 1.25, jump = 1.45, clap = 1.75, land = 2.1, bye = 2.6   // seconds from the start
  static let up: CGFloat = 420, out: CGFloat = 170, fall: CGFloat = 1900             // The jump off the corner
  let old: Chara, asked: Bool, t0: Double, side: CGFloat, gap: CGFloat, floorID: String, line: String, tall: Int
  let edge: CGFloat?                                                                 // Where it can jump off, from the pet's spot
  let actor: Puppet, prop: Puppet
  let hat: (img: CGImage, off: CGPoint)?, hatFrom: CGPoint                           // Santa hat: its picture on the new head, and the spot on the old one (from the feet)
  var at = CGPoint.zero, vel = CGVector.zero, exit = Exit.none, exitT = 0.0, said = false, cut = false
  var ground: CGFloat = 0, hatT = 0.0, hatStart = CGPoint.zero, hatOn = false
  var out: CGFloat { -side }
}

/// The Santa hat alone, as drawn on this character (nil when it doesn't wear one)
private func hatLayer(_ ch: Chara, look: Int) -> (img: CGImage, mid: (CGFloat, CGFloat))? {
  var p = Pose(); p.look = look; if ch.sprite != nil { p.motion = "idle" }
  let bare = draw(ch, p); p.santa = true
  var cv = draw(ch, p); var xs: [Int] = [], ys: [Int] = []
  for i in cv.px.indices { if cv.px[i] == bare.px[i] { cv.px[i] = 0 } else { xs.append(i % CW); ys.append(i / CW) } }
  guard let x0 = xs.min(), let x1 = xs.max(), let y0 = ys.min(), let y1 = ys.max(), let img = cv.image() else { return nil }
  return (img, (CGFloat(x0 + x1) / 2 - CGFloat(CW) / 2, CGFloat(GY) - CGFloat(y0 + y1) / 2))
}
/// How far the drawing reaches from the middle toward a side, and how tall it is (in dots)
private func reach(_ ch: Chara, _ dir: CGFloat) -> (Int, Int) {
  var p = Pose(); p.look = dir > 0 ? 1 : -1; if ch.sprite != nil { p.motion = "idle" }
  let cv = draw(ch, p), xs = cv.px.indices.filter { cv.px[$0] & 0xff > 60 }.map { $0 % CW }
  return (dir > 0 ? (xs.max() ?? 16) - 15 : 16 - (xs.min() ?? 16), GY - cv.top + 1)
}
private func spark(_ k: Double, high: Int) -> CGImage? {
  var cv = Canvas(); let r = 2 + Int(k * 8), y = GY - high
  for (dx, dy) in [(1.0, 0.0), (-1, 0), (0, 1), (0, -1), (0.7, 0.7), (-0.7, 0.7), (0.7, -0.7), (-0.7, -0.7)] {
    let s = k < 0.5 ? 2 : 1
    cv.rect(16 + Int((Double(r) * dx).rounded()), y + Int((Double(r) * dy).rounded()), s, s, rgba(dx == 0 || dy == 0 ? "#ffd95a" : "#ffffff"))
  }
  return cv.image()
}

extension Pet {
  /// Every way of changing the character comes through here. Without room for the scene (in the air, a notice up, Reduce Motion…) it just changes
  func become(_ c: Chara, saying line: String? = nil) {
    let old = chara, t = now, plan = old.id == c.id ? nil : planHandover(to: c, line ?? T("교대하러 왔어!", "My turn!"))
    endHandover()
    chara = c; UD.set(c.id, forKey: "chara"); lastKey = ""; resize()
    guard let h = plan else {
      cheerUntil = t + 1.2
      if let line { say(line, t) }
      return
    }
    handover = h
    pos.x += h.side * h.gap; profPos = .zero
    standLook = 0; act = .stand; actUntil = t + 60; chatQueue = []; chatUntil = min(chatUntil, t); lastTick = t; schedule(1.0 / 60)
    if prof { FileHandle.standardError.write("  HANDOVER \(old.id) -> \(c.id) \(h.edge == nil ? "dive" : "edge") hat=\(h.hat != nil)\n".data(using: .utf8)!) }
  }
  private func planHandover(to c: Chara, _ line: String) -> Handover? {
    guard handover == nil, let f = floor, !inTransit, !visit.active, !calling, showing == nil, rideOff == .zero, !screenLocked, !resting, t0Visible,
          !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return nil }
    let front = wallsInFront(of: f.owner)
    func plan(_ side: CGFloat) -> (gap: CGFloat, edge: CGFloat?)? {
      let gap = CGFloat(reach(chara, side).0 + reach(c, -side).0 + 5) * ds, x = pos.x + side * gap
      guard x >= f.x0 + halfW, x <= f.x1 - halfW, !front.contains(where: { $0.contains(CGPoint(x: x, y: f.y + 6 * scale)) }) else { return nil }
      let end = side > 0 ? f.x0 : f.x1, off = end + side * halfW
      guard f.widget, side > 0 ? f.edgeL : f.edgeR, (end - pos.x) * -side < 240, groundBelow(CGPoint(x: off, y: f.y), -side) != nil else { return (gap, nil) }
      return (gap, off - x)
    }
    let both = [CGFloat(1), -1].compactMap { s in plan(s).map { (s, $0) } }
    guard let (side, p) = both.first(where: { $0.1.edge != nil }) ?? both.first else { return nil }
    let from = santaOn ? hatLayer(chara, look: Int(side)) : nil, to = from == nil ? nil : hatLayer(c, look: Int(-side))
    return Handover(old: chara, asked: mood == .ask, t0: now, side: side, gap: p.gap, floorID: f.id, line: line, tall: reach(c, -side).1 + 1, edge: p.edge,
                    actor: Puppet(like: window), prop: Puppet(like: window),
                    hat: to.map { ($0.img, CGPoint(x: $0.mid.0 * ds, y: $0.mid.1 * ds)) }, hatFrom: from.map { CGPoint(x: $0.mid.0 * ds, y: $0.mid.1 * ds) } ?? .zero)
  }
  private var t0Visible: Bool { coveredPoints() < 2 }
  /// Jumping off a corner at p: the highest place under it with room to land and roll, on this screen
  private func groundBelow(_ p: CGPoint, _ out: CGFloat) -> CGFloat? {
    let H = Handover.self
    guard let s = screenFrames.first(where: { $0.contains(CGPoint(x: p.x, y: p.y + 1)) }) else { return nil }
    return floors.filter { g in
      guard g.y < p.y - 40, g.y >= s.minY - 1, !g.id.hasSuffix(":x") else { return false }
      let secs = (H.up + (H.up * H.up + 2 * H.fall * (p.y - g.y)).squareRoot()) / H.fall, a = p.x + out * H.out * secs, b = a + out * 85
      return min(a, b) > max(g.x0, s.minX) + halfW && max(a, b) < min(g.x1, s.maxX) - halfW
    }.map(\.y).max()
  }
  func endHandover() { handover?.actor.hide(); handover?.prop.hide(); handover = nil }

  /// Every tick. If something else takes the pet (picked up, poked, its window closed), the scene is over for it and the old one dives out where it stands
  func stepHandover(_ t: Double, _ dt: Double) {
    guard var h = handover else { return }
    let k = t - h.t0, H = Handover.self
    if !h.cut {
      if floor == nil || floorID != h.floorID || uninterruptible || mood == .ask && !h.asked || calling {
        h.cut = true; h.prop.hide()
        if h.exit == .none || h.exit == .run { h.exit = .dive; h.exitT = t }
      } else {
        act = .stand; actUntil = t + 60
        if k >= H.risen, !h.said { h.said = true; if chatty > 0, showing == nil { lastChat = t; showChat(h.line, t) } }
      }
    }
    if !h.cut, h.exit == .none || h.exit == .run {                                   // Beside the pet, so it rides along when the window moves
      if h.exit == .none, k >= H.bye { h.exit = h.edge == nil ? .dive : .run; h.exitT = t; if chatQueue.isEmpty { chatUntil = min(chatUntil, t) } }   // The bubble would cover the hat
      let ran = h.exit == .run ? CGFloat(t - h.exitT) * 190 : 0
      h.at = CGPoint(x: pos.x + rideOff.dx - h.side * h.gap + h.out * ran, y: pos.y + rideOff.dy)
      if h.exit == .run, let e = h.edge, (h.at.x - pos.x - e) * h.out >= 0 {
        h.exitT = t
        if let g = groundBelow(h.at, h.out) { h.exit = .fly; h.ground = g; h.vel = CGVector(dx: h.out * H.out, dy: H.up); tossHat(&h, t) } else { h.exit = .dive }   // The window may have moved since
      }
    }
    if h.exit == .dive, !h.cut, h.hatT == 0, t - h.exitT > 0.2 { tossHat(&h, t) }
    let u = t - h.exitT
    var p = Pose(); p.look = h.exit == .none || h.exit == .dive ? Int(h.side) : Int(h.out)
    p.santa = santaOn && (h.hat == nil || h.hatT == 0); p.party = partyOn
    switch h.exit {
    case .none:
      if k < 0.25 { p.eyes = .wide; p.lift = Int(sin(max(0, k) / 0.25 * .pi) * 3); setMotion(&p, h.old, ["startle"], t) } else { greetPose(&p, h.old, k, t, toward: Int(h.side)) }
    case .run: stepPose(&p, h.old, t)
    case .fly:
      h.at.x += h.vel.dx * CGFloat(dt); h.vel.dy -= H.fall * CGFloat(dt); h.at.y += h.vel.dy * CGFloat(dt)
      p.eyes = h.vel.dy > 0 ? .happy : .wide; p.feet = 3; p.squash = -1
      setMotion(&p, h.old, h.vel.dy > 0 ? ["party", "jump"] : ["fall"], t)
      if h.at.y <= h.ground { h.at.y = h.ground; h.exit = .roll; h.exitT = t }
    case .roll:
      h.at.x += h.out * 180 * CGFloat(dt); p.eyes = .happy; p.feet = 3
      if h.old.sprite?.motions["roll"] == nil { p.rot = Int(t / 0.08) % 4 * (h.out > 0 ? 1 : 3) }
      setMotion(&p, h.old, ["roll"], t); if u < 0.35 { p.dust = u / 0.35 }
      if u > 0.45 { h.exit = .dive; h.exitT = t }
    case .dive:                                                                      // As in the pet's own dive: crouch, hop, gone
      if u < 0.12 { p.squash = 2; p.eyes = .closed; setMotion(&p, h.old, ["crouch"], t) }
      else if u < 0.3 { p.lift = Int(sin((u - 0.12) / 0.18 * .pi) * 4); p.squash = -1; p.eyes = .happy; p.feet = 3; setMotion(&p, h.old, ["jump"], t, 0.5) }
      else { p.sink = Int((u - 0.3) / 0.4 * 32); p.eyes = .closed; setMotion(&p, h.old, ["dive"], t, min(0.99, (u - 0.3) / 0.4)) }
    }
    let gone = h.exit == .dive && u >= 0.7
    if gone { h.actor.hide() } else { h.actor.show(draw(h.old, p).image(), at: h.at, by: self) }
    let c = (k - H.clap) / 0.35
    if !h.cut, c >= 0, c < 1 { h.prop.show(spark(c, high: 18), at: CGPoint(x: (pos.x + h.at.x) / 2, y: pos.y), by: self) }
    else if let hat = h.hat, h.hatT > 0, !h.hatOn, !h.cut {                          // The hat flies over and drops onto the new one
      let q = (t - h.hatT) / 0.75, e = CGFloat(q), to = CGPoint(x: pos.x + hat.off.x, y: pos.y + hat.off.y)
      if q >= 1 { h.hatOn = true; h.prop.hide(); startledHat = t }
      else {
        let m = CGPoint(x: h.hatStart.x + (to.x - h.hatStart.x) * e, y: h.hatStart.y + (to.y - h.hatStart.y) * e + 4 * 26 * ds * e * (1 - e))
        h.prop.show(hat.img, at: CGPoint(x: m.x - hat.off.x, y: m.y - hat.off.y), by: self)
      }
    } else { h.prop.hide() }
    let hatLeft = h.hat != nil && !h.cut && !(h.hatOn && t - startledHat > 0.9)
    if gone && !hatLeft { endHandover(); if !h.cut { actUntil = t + .random(in: 0.8...2) } } else { handover = h }
  }
  private func tossHat(_ h: inout Handover, _ t: Double) {
    guard h.hat != nil, h.hatT == 0 else { return }
    h.hatT = t; h.hatStart = CGPoint(x: h.at.x + h.hatFrom.x, y: h.at.y + h.hatFrom.y)
  }
  /// The two of them wave, crouch, jump and slap hands
  private func greetPose(_ p: inout Pose, _ ch: Chara, _ k: Double, _ t: Double, toward: Int) {
    let H = Handover.self
    p.look = toward
    switch k {
    case ..<H.crouch: p.eyes = .happy; p.wave = Int(t / 0.18) % 2; setMotion(&p, ch, ["wave"], t)
    case ..<H.jump: p.eyes = .closed; p.squash = 2; setMotion(&p, ch, ["crouch"], t)
    case ..<H.land:
      let u = (k - H.jump) / (H.land - H.jump)
      p.lift = Int((sin(u * .pi) * 8).rounded()); p.shake = toward * Int((sin(u * .pi) * 2).rounded()); p.eyes = .happy; p.feet = 3; p.squash = -1; p.wave = 1
      setMotion(&p, ch, ["wave"], 0)
    default: p.eyes = .happy; p.wave = Int(t / 0.18) % 2; if k < H.land + 0.12 { p.squash = 2 }; setMotion(&p, ch, ["wave"], t)
    }
  }
  private func stepPose(_ p: inout Pose, _ ch: Chara, _ t: Double) { let ph = Int(t * 9) % 2; p.feet = ph + 1; p.lift = ph; p.eyes = .happy; setMotion(&p, ch, ["walk"], t * 1.5) }
  /// The new one (the pet) during the scene
  func handoverPose(_ t: Double) -> Pose? {
    guard let h = handover, !h.cut else { return nil }
    let k = t - h.t0, toward = Int(-h.side)
    var p = Pose(); p.look = toward
    if k < Handover.risen {
      let u = k / Handover.risen
      if u < 0.7 { p.sink = max(0, Int(Double(h.tall) * (1 - u / 0.7))); p.eyes = .wide } else { p.lift = Int(sin((u - 0.7) / 0.3 * .pi) * 4); p.eyes = .happy; p.feet = 3 }
      setMotion(&p, chara, ["jump"], t, 0.5)
    } else if h.hatOn, t - startledHat < 0.35 {
      p.eyes = .wide; p.lift = Int(sin((t - startledHat) / 0.35 * .pi) * 3); setMotion(&p, chara, ["startle"], t)
    } else if h.hatOn { p.eyes = .happy; setMotion(&p, chara, ["happy"], t) }
    else { greetPose(&p, chara, k, t, toward: toward) }
    p.santa = santaOn && (h.hat == nil || h.hatOn); p.party = partyOn
    return p
  }
}
