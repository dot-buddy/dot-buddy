import AppKit
import Carbon.HIToolbox

// Playing along: while you type, the pet now and then takes out a xylophone, a drum or a little keyboard and hits it once for every key you press.
// macOS only says how many keys were pressed so far, never which ones, and asks for no permission to say it

enum Toy: Int, CaseIterable { case xylophone, drum, keyboard }
struct JamPose: Hashable {
  struct Fly: Hashable { let x: Int, y: Int, color: Int, fade: Int }                 // A note or a key cap in the air; fade 0 (solid) to 3
  var toy = Toy.xylophone, key = 0, left = true
  var hit = false, both = false, up = false                                          // The stick is down; both sticks; hands in the air after the last beat
  var sink = 0, spark = 0, fly: [Fly] = []                                           // Rows still under the floor; drum sparks, 0 for none
}
struct Jam {
  let toy: Toy, t0: Double, until: Double, tune: [Int]
  var hits: [(t: Double, n: Int)] = [], count = 0, last = 0.0, flew = 0.0, coda = 0.0
}
let JAM_ODDS = 0.5                                                                   // Each time you start typing, and every 15 s while you keep going; after playing it rests a minute or two, so it stays a surprise
var JAM_ON: Bool { UD.object(forKey: "jam") == nil || UD.bool(forKey: "jam") }
/// Six bars are do re mi fa sol la, just enough for these two
private let TWINKLE = [0, 0, 4, 4, 5, 5, 4, 3, 3, 2, 2, 1, 1, 0, 4, 4, 3, 3, 2, 2, 1, 4, 4, 3, 3, 2, 2, 1, 0, 0, 4, 4, 5, 5, 4, 3, 3, 2, 2, 1, 1, 0]
private let JINGLE = [2, 2, 2, 2, 2, 2, 2, 4, 0, 1, 2, 3, 3, 3, 3, 3, 2, 2, 2, 2, 1, 1, 2, 1, 4, 2, 2, 2, 2, 2, 2, 2, 4, 0, 1, 2, 3, 3, 3, 3, 3, 2, 2, 2, 4, 4, 3, 1, 0]
private let BARS = ["#e8574f", "#f2943c", "#f5cf4a", "#57b868", "#4b93e0", "#8f6fd8"], LIT = ["#ff9a90", "#ffc080", "#ffeb9a", "#9be3a6", "#9cc8ff", "#c5b0ff"]
private let CAPS = ["#ffffff", "#ffb893", "#ffffff"]
private let IN = 0.22, RISE = 0.12, HOLD = 2.5, CODA = 0.75, OUT = 0.15              // Startled, toy comes up, waits for more typing, last beat, toy goes down (seconds)

/// How many keys were pressed since login, on any keyboard
func typedKeys() -> UInt32 { CGEventSource.counterForEventType(.combinedSessionState, eventType: .keyDown) }

/// Rows a short character has to step up so the toy doesn't hide its face
func jamStep(_ ch: Chara) -> Int {
  let under: Int                                                                     // Rows from the floor up to its mouth
  if let sp = ch.sprite { guard let eye = sp.eyes.map({ $0.1 + $0.3 }).max() else { return 0 }; under = sp.h - eye - 2 }
  else { let h = KIND_SIZE[ch.kind]?.1 ?? 12, feet = ch.kind != .mandu && ch.kind != .cloud; under = h - 4 - Int(Double(h) * 0.42) + (feet ? 1 : 0) }
  return min(5, max(0, 7 - under))
}
func drawJam(_ cv: inout Canvas, _ ch: Chara, _ j: JamPose) {
  let cx = 16, g = GY + j.sink
  // Hands in the character's own colors, just outside its body
  let row = (0..<CW).filter { cv.alpha($0, GY - 8) >= 0xf0 }, x0 = row.first ?? cx - 8, x1 = row.last ?? cx + 7, edge = (GY - 11..<GY - 4).compactMap { y in (0..<CW).first { cv.alpha($0, y) >= 0xf0 }.map { cv.px[y * CW + $0] } }
  let line = Dictionary(grouping: edge) { $0 }.max { ($0.value.count, $0.key) < ($1.value.count, $1.key) }?.key ?? ch.line
  let solid = cv.px[(GY - 11) * CW..<(GY - 4) * CW].filter { $0 & 0xff >= 0xf0 && $0 != line }
  let body = Dictionary(grouping: solid) { $0 }.max { ($0.value.count, $0.key) < ($1.value.count, $1.key) }?.key ?? ch.body
  func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: String) { cv.rect(x, y, w, min(h, GY - y + 1), rgba(c)) }   // Nothing below the floor
  switch j.toy {
  case .xylophone:
    box(cx - 8, g - 4, 16, 4, "#5b3a2a"); box(cx - 7, g, 2, 1, "#8a5a3c"); box(cx + 5, g, 2, 1, "#8a5a3c")
    for i in 0..<6 {
      let on = j.hit && (j.both ? i == 0 || i == 5 : i == j.key), y = g - 5 + i / 3 + (on ? 1 : 0)
      box(cx - 6 + i * 2, y, 2, g - 1 - y, on ? LIT[i] : BARS[i]); if on { box(cx - 6 + i * 2, y - 1, 2, 1, "#ffffff") }
    }
  case .drum:
    box(cx - 7, g - 5, 14, 5, "#ffd95a"); box(cx - 7, g - 4, 14, 3, "#8d2b2b"); box(cx - 6, g - 4, 12, 3, "#d8483f")
    for i in 0..<12 { box(cx - 6 + i, g - 3 + [0, 1, 1, 0][i % 4], 1, 1, "#ffd95a") }
    box(cx - 6, g - (j.hit ? 5 : 6), 12, 1, j.hit ? "#fff3b8" : "#fbf6ea")
  case .keyboard:
    box(cx - 9, g - 4, 18, 5, "#6d6a78"); box(cx - 8, g - 4, 16, 4, "#d9d5c9")
    for i in 0..<10 {
      let on = j.hit && i == j.key, x = cx - 7 + i % 5 * 3, y = g - 3 + i / 5 * 2
      box(x, on ? y : y - 1, 2, 1, on ? "#ff8f5a" : "#ffffff"); if !on { box(x, y, 2, 1, "#a9a596") }
    }
  }
  if j.sink == 0 {
    for side in [-1, 1] {
      let down = j.hit && (j.both || (side < 0) == j.left), wood = rgba("#a8713f")
      let hx = side < 0 ? min(cx - 6, max(1, x0 - 2)) : max(cx + 5, min(CW - 3, x1 + 1))
      let hy = j.toy == .keyboard ? g - (down ? 5 : j.up ? 11 : 7) : g - (down ? 7 : j.up ? 11 : 8)
      if j.toy != .keyboard {                                                        // A stick from the hand to where it hits, or upright beside the body
        let bar = j.both ? (side < 0 ? 0 : 5) : j.key, tx = !down ? hx : j.toy == .xylophone ? cx - 6 + bar * 2 : side < 0 ? cx - 4 : cx + 2, ty = down ? g - 7 : hy - 5
        let ax = side < 0 ? hx + 1 : hx, bx = side < 0 ? tx : tx + 1, k = max(abs(bx - ax), abs(ty + 1 - hy), 1)
        for q in 0...k { cv.set(ax + (bx - ax) * q / k, hy + (ty + 1 - hy) * q / k, wood) }
        cv.rect(tx, ty, 2, 2, rgba(j.toy == .xylophone ? "#f0506e" : "#f7e3b4")); cv.set(tx, ty, rgba(j.toy == .xylophone ? "#ff9fb0" : "#ffffff"))
      }
      cv.rect(hx, hy, 2, 2, body); cv.rect(side < 0 ? hx - 1 : hx + 2, hy, 1, 2, line); cv.rect(hx, hy - 1, 2, 1, line); cv.rect(hx, hy + 2, 2, 1, line)
      if j.toy != .keyboard, !down { cv.set(side < 0 ? hx + 1 : hx, hy - 1, wood) }
    }
  }
  if j.spark > 0 {
    let r = j.spark - 1, sides = j.both ? [-1, 1] : [j.left ? -1 : 1]
    for s in sides { for (dx, dy) in [(10, -12), (12, -9), (8, -15)] { cv.rect(s < 0 ? cx - dx - r - 1 : cx + dx + r - 1, GY + dy - r / 2, 2, 1, rgba("#ff9d2e")) } }
  }
  for f in j.fly {
    let a = [1, 0.75, 0.5, 0.25][min(3, max(0, f.fade))]
    if j.toy == .keyboard { cv.sprite(["wwww", "wkkw", "wwww", "cccc"], f.x, f.y, ["w": rgba(CAPS[f.color % 3], a), "k": rgba("#b9b4a4", a), "c": rgba("#8c8878", a)]) }
    else { cv.sprite(["..nn", "..n.", "..n.", "nnn.", "nn.."], f.x, f.y, ["n": rgba(BARS[f.color % 6], a)]) }
  }
}

extension Pet {
  /// On its feet with nothing on its mind. Not while the laptop is out: that means an agent is working
  private var freeToJam: Bool {
    guard JAM_ON, floor != nil, mood != .ask, !calling, showing == nil, !visit.active, handover == nil, !away, !screenLocked, graceUntil == 0, rideOff == .zero,
          window.occlusionState.contains(.visible), coveredPoints() < 2, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return false }
    switch act { case .stand, .walk, .stroll, .walkTo, .walkOff, .hum, .cheer, .work: return true; default: return false }   // While agents run it is nearly always at the laptop or cheering
  }
  /// Every tick: how many keys since the last one
  func stepJam(_ t: Double) {
    let n = typedKeys(), d = keysSeen.map { Int(n &- $0) } ?? 0; keysSeen = n
    let typed = d > 0 && !IsSecureEventInputEnabled()                                // Not in a password field: the beat would show how long it is
    if typed {
      if t - lastKeyAt > 4 { jamRoll = 0 }
      lastKeyAt = t; keyTimes += Array(repeating: t, count: min(d, 3))
    }
    keyTimes.removeAll { t - $0 > 3 }
    guard case .jam = act, var j = jam else {
      if jam != nil { endJam(t) }                                                    // Something else took over
      if typed, t > jamRest, t > jamRoll, keyTimes.count >= 6, t - keyTimes[0] > 0.6, freeToJam { jamRoll = t + 15; if Double.random(in: 0..<1) < JAM_ODDS { startJam(t) } }
      return
    }
    if showing != nil || calling || mood == .ask || !JAM_ON { endJam(t); act = .stand; actUntil = t + 0.5; return }
    actUntil = t + 5
    if typed, j.coda == 0, t - j.t0 > IN + RISE {
      j.last = t; j.count += 1
      if t - j.flew > 0.24 { j.flew = t; j.hits.append((t, j.count)) }               // Not every beat sends one up: fast typing would fill the air
    }
    j.hits.removeAll { t - $0.t > 0.95 }
    if j.coda == 0, t - max(j.last, j.t0) > HOLD || t > j.until { j.coda = t }
    if j.coda > 0, t - j.coda > CODA + OUT {
      endJam(t); act = .react(.wave, t, 0.9)
      if chatty >= 2, t - lastChat > 20, Double.random(in: 0..<1) < 0.35 { say(any(T(["한 곡 끝~", "박자 딱 맞았죠?", "타자 소리 좋다!", "앙코르는 다음에~", "손이 빠르시네요!"], ["And that's the song~", "We kept good time!", "Love that typing beat!", "Encore next time~", "You type fast!"])), t) }
      return
    }
    jam = j
  }
  private func endJam(_ t: Double) { jam = nil; jamRest = t + .random(in: 60...150) }
  func startJam(_ t: Double) {
    let toy = Toy.allCases.filter { $0 != lastToy }.randomElement()!; lastToy = toy
    jam = Jam(toy: toy, t0: t, until: t + .random(in: 20...40), tune: santaOn ? JINGLE : TWINKLE)
    standLook = 0; act = .jam; actUntil = t + 5
    if prof { FileHandle.standardError.write("  JAM \(toy)\n".data(using: .utf8)!) }
  }
  var jamBusy: Bool { jam.map { now - max($0.last, $0.t0) < 1 || $0.coda > 0 } ?? false }
  func jamPose(_ p: inout Pose, _ t: Double) {
    guard case .jam = act, let j = jam else { return }
    let k = t - j.t0, calm = t >= pettedUntil && t >= startleUntil && t >= bonkUntil && t >= touchUntil
    if calm { p.look = 0; p.shake = 0; p.squash = 0; p.feet = 0; p.lift = 0; p.up = false }
    if k < IN { if calm { p.eyes = .wide; p.feet = 3; p.lift = Int(sin(k / IN * .pi) * 3) }; return }
    let fast = keyTimes.filter { t - $0 < 1 }.count >= 5, ending = j.coda > 0, c = t - j.coda, i = max(0, j.count - 1)
    var q = JamPose(); q.toy = j.toy; q.both = ending
    q.key = j.toy == .xylophone ? j.tune[i % j.tune.count] : i * 7 % 10
    q.left = j.toy == .xylophone ? q.key < 3 : i % 2 == 0
    q.hit = ending ? c < 0.16 : t - j.last < (fast ? 0.04 : 0.1); q.up = ending && !q.hit
    q.sink = ending && c > CODA ? min(6, 1 + Int((c - CODA) / OUT * 6)) : max(0, Int(((1 - (k - IN) / RISE) * 5).rounded(.up)))
    let hitAge = ending ? c : t - j.last
    if j.toy == .drum, hitAge < 0.3 { q.spark = 1 + Int(hitAge * 9) }
    if chatUntil <= t {                                                              // A bubble over the head needs that room
      if j.toy != .drum {
        q.fly = j.hits.map { h in
          let u = (t - h.t) / 0.95, tone = j.toy == .xylophone ? j.tune[(h.n - 1) % j.tune.count] : h.n, side = j.toy == .xylophone ? (tone < 3 ? -1 : 1) : (h.n % 2 == 0 ? -1 : 1)
          return .init(x: 14 + side * (10 + Int(sin(u * 6 + Double(h.n)) * 1.6)) + h.n % 3 - 1, y: GY - 15 - Int(u * 17), color: tone, fade: u < 0.7 ? 0 : 1 + Int((u - 0.7) * 10))
        }
      }
      if ending, j.toy != .drum { let u = min(1, c / CODA); q.fly += [(0, 3), (2, 14), (4, 25)].map { .init(x: $0.1, y: GY - 20 - Int(sin(u * .pi / 2) * 11) - ($0.0 == 2 ? 4 : 0), color: $0.0, fade: u < 0.7 ? 0 : 1 + Int((u - 0.7) * 10)) } }
    }
    p.jam = q
    if calm { p.lift = jamStep(chara) * max(0, 5 - q.sink) / 5; if fast || ending { p.eyes = .happy; if q.hit { p.lift += 1 } } }
  }
}
