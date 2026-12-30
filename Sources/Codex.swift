// Reading Codex sessions: which ones are open, whether they work or wait, and which terminal shows them
import AppKit

// Codex has no small status file like Claude Code's. What it has (checked with Codex CLI 0.180):
//   - a transcript per session, sessions/<y>/<m>/<d>/rollout-<time>-<id>.jsonl, which the process running the session keeps open for writing.
//     So "open sessions" = the transcripts codex processes hold open, and the last turn marker in one says working or done
//   - session_index.jsonl, the session titles
//   - a background server (codex app-server) that runs the sessions of every terminal, so the process holding the transcript is usually not
//     the one in the tab. It alone knows that a session waits for your approval; its control socket answers that (thread/read)
// Everything here only reads. Nothing is written to the Codex folder and no hook has to be installed.
final class CodexSessions: SessionSource {
  let tool = "codex"
  let root: String
  private var rolls: [String: Rollout] = [:]                                  // transcript path → what has been read of it
  private var titles: [String: String] = [:], titlesAt: Date?
  private lazy var daemon = CodexDaemon(root + "/app-server-control/app-server-control.sock")
  private let lock = NSLock()                                                 // read() runs on the io queue, watchFiles is asked for on main
  private var watching: [String] = []
  private var drawn: [Int32: Drawn] = [:]                                     // codex in a terminal → when it drew its answers
  init() {
    let e = ProcessInfo.processInfo.environment
    let dir = [e["DOTBUDDY_CODEX_DIR"], e["CODEX_HOME"]].compactMap { $0 }.first { !$0.isEmpty } ?? NSHomeDirectory() + "/.codex"
    root = realPath(dir) ?? dir                                               // open files are listed with their real path
  }
  var watchDir: String? { root + "/thread-writer-locks" }                     // a session being opened or closed
  /// The open transcripts, and today's folder, where a new one appears with the first message
  var watchFiles: [String] {
    let c = gregorian().dateComponents([.year, .month, .day], from: Date())
    lock.lock(); defer { lock.unlock() }
    return watching + [root + String(format: "/sessions/%04d/%02d/%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)]
  }
  func jsonl(_ sid: String) -> URL? { rolls.values.first { "codex:" + $0.id == sid }.map { URL(fileURLWithPath: $0.path) } }

  func read(now: Double) -> [Sess] {
    var open: [String: Int32] = [:], clients: [Int32] = []                    // transcript → the process writing it; codex in a terminal that writes none (its session runs in the server)
    if FileManager.default.fileExists(atPath: root + "/sessions") {
      for p in codexPids() {
        let files = writtenFiles(p), own = files.filter { $0.hasPrefix(root + "/sessions/") && $0.hasSuffix(".jsonl") }
        for f in own { open[f] = p }
        guard own.isEmpty, ttyPath(p) != nil else { continue }
        clients.append(p)
        if let l = files.first(where: { $0.hasSuffix(".log") && $0.contains("/log/tui/") }) {
          if drawn[p]?.path != l { drawn[p] = Drawn(l) }
          drawn[p]?.pull()
        }
      }
    }
    drawn = drawn.filter { clients.contains($0.key) }
    rolls = rolls.filter { open[$0.key] != nil }
    for f in open.keys where rolls[f] == nil { rolls[f] = Rollout(f) }
    let live = rolls.values.filter { $0.shown }.sorted { $0.path < $1.path }
    for r in live { r.pull() }
    lock.lock(); watching = live.map(\.path); lock.unlock()
    readTitles()
    // Only a turn stopped in the middle of a tool call can be waiting for you, so the server is asked about nothing else
    let stuck = live.filter { $0.working && !$0.calls.isEmpty }
    let served = stuck.filter { ttyPath(open[$0.path] ?? 0) == nil }.map(\.id)
    let flags = served.isEmpty ? [:] : daemon.flags(served, now: now)
    if served.isEmpty { daemon.close() }
    let tabs = matchClients(live.filter { ttyPath(open[$0.path] ?? 0) == nil }, clients)
    return live.filter { r in
      // The server lets go of a session only a minute or so after its terminal quit. A finished one goes with its terminal; one still working stays and gets its "done"
      if let t = tabs[r.id] { r.tab = t } else if r.tab > 0, !clients.contains(r.tab) { if r.working { r.tab = 0 } else { return false } }
      return r.at > 0
    }.map { r in
      let owner = open[r.path] ?? 0
      let pid = ttyPath(owner) != nil ? owner : tabs[r.id] ?? (procInfo(owner).map { $0.pbi_ppid > 1 } == true ? owner : 0)   // an editor's or desktop app's own server: clicking brings that app up
      var mood: Mood = .work, since = r.at, why = ""
      let cut = r.working && procStart(owner) > r.at + 1                      // codex died in the middle of this turn and the session was opened again: nothing runs
      if r.working, !cut {
        if let f = flags[r.id] {
          if f.contains("waitingOnApproval") { mood = .ask; why = "permission" } else if f.contains("waitingOnUserInput") { mood = .ask }
        } else if let w = r.asking(owner) { mood = .ask; why = w }
        if mood == .ask { since = r.calls.values.map(\.at).max() ?? since }
      } else {
        let idle = now - r.at                                                 // the same steps as for Claude Code: 5 minutes "done", playing until 20
        if cut || procStart(pid > 0 ? pid : owner) > r.at + 1 { r.old = r.at }   // finished before this codex started (codex resume): not a new "done"
        mood = idle < 5 * 60 && r.old != r.at ? .wait : idle < 20 * 60 ? .free : .sleep
      }
      let title = titles[r.id] ?? ""
      let folder = (r.cwd as NSString).lastPathComponent
      return Sess(pid: pid, id: "codex:" + r.id, name: !title.isEmpty ? title : folder.isEmpty || folder == "/" ? r.id : folder, mood: mood, since: min(now, since), derived: title.isEmpty, tool: tool, label: T("코덱스", "Codex"), why: why)
    }
  }
  /// Titles Codex gives its sessions: one JSON object per line, a later line for the same id wins
  private func readTitles() {
    let u = URL(fileURLWithPath: root + "/session_index.jsonl")
    let mt = (try? u.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    guard mt != titlesAt else { return }
    titlesAt = mt; titles = [:]
    guard let d = try? Data(contentsOf: u) else { return }
    for l in d.split(separator: 0x0a) {
      if let j = try? JSONSerialization.jsonObject(with: Data(l)) as? [String: Any], let id = j["id"] as? String, let n = j["thread_name"] as? String { titles[id] = n }
    }
  }
  /// Which terminal shows a session the server runs. Codex records no link between the two, so, in this order: the session whose latest answers were
  /// written at the moments the tab drew them, the id on the command line (codex resume <id>), the tab it was seen in before, the same folder and
  /// made just after that codex started, just the same folder.
  /// No match: the bubble still shows, but clicking it goes nowhere
  private func matchClients(_ rs: [Rollout], _ pids: [Int32]) -> [String: Int32] {
    guard !rs.isEmpty, !pids.isEmpty else { return [:] }
    var out: [String: Int32] = [:]
    var left = pids.map { (pid: $0, start: procStart($0), cwd: procCwd($0)) }
    var rest = rs.sorted { ($0.working ? 1 : 0, $0.at) > ($1.working ? 1 : 0, $1.at) }   // the most recently used first: after /new, two sessions know the same tab
    func take(_ r: Rollout, _ p: Int32) { out[r.id] = p; left.removeAll { $0.pid == p }; rest.removeAll { $0.id == r.id } }
    func byStart(_ within: Double, sameFolder: Bool) {                        // made within so many seconds after that codex started, the closest pair first
      var near: [(r: Rollout, pid: Int32, gap: Double)] = []
      for r in rest where r.tab == 0 {
        for c in left where !sameFolder || c.cwd == r.cwd {
          let gap = r.made - c.start
          if gap > -1, gap < within { near.append((r, c.pid, gap)) }
        }
      }
      near.sort { $0.gap < $1.gap }
      for n in near where out[n.r.id] == nil && left.contains(where: { $0.pid == n.pid }) { take(n.r, n.pid) }
    }
    // An answer is in the transcript and in the tab's log within a few milliseconds; tabs answering side by side are a tenth of a second or more apart
    var shows: [(r: Rollout, pid: Int32, at: Double)] = []
    for c in left {
      for t in (drawn[c.pid]?.times ?? []).reversed() {                       // the latest answer that belongs to an open session says what the tab shows now
        let near = rs.compactMap { r in r.said.map { abs($0 - t) }.min().map { (r: r, gap: $0) } }.min { $0.gap < $1.gap }
        if let n = near, n.gap < 0.05 { shows.append((n.r, c.pid, t)); break }
      }
    }
    for s in shows.sorted(by: { $0.at > $1.at }) where out[s.r.id] == nil { take(s.r, s.pid); s.r.sure = true }
    for r in rest { if let c = left.first(where: { procArgs($0.pid)?.range(of: Data(r.id.utf8)) != nil }) { take(r, c.pid); r.sure = true } }
    for r in rest where left.contains(where: { $0.pid == r.tab }) { take(r, r.tab) }
    byStart(20, sameFolder: true)
    // the second group: its tab was closed, or turned out to show another session when it was only a guess
    for r in rest.filter({ $0.tab == 0 }) + rest.filter({ r in r.tab > 0 && (!pids.contains(r.tab) || !r.sure && !left.contains { $0.pid == r.tab }) }) {
      let same = left.filter { $0.cwd == r.cwd }.sorted { $0.start > $1.start }
      if let c = same.first(where: { $0.start <= r.made + 1 }) ?? same.first { take(r, c.pid) }
    }
    for r in rest where r.tab == 0 {                                          // /new in a tab: the server keeps the tab's previous session for a minute; the newer one takes the tab over
      if let o = rs.first(where: { o in out[o.id].map { procStart($0) <= r.made + 1 } == true && o.cwd == r.cwd && !o.working && o.made < r.made && o.at < r.at }) { out[r.id] = out[o.id]; out[o.id] = nil }
    }
    byStart(3, sameFolder: false)                                             // codex -C <folder>: the folders differ, so only a very close start counts
    for r in rs where out[r.id] == nil && pids.contains(r.tab) { out[r.id] = r.tab }   // the tab went on to another session (/new): clicking still goes where this one was
    return out
  }

  /// When a codex in a terminal finished drawing its answers, from the log it keeps open. The answers' text is in there too; only the times are kept
  final class Drawn {
    let path: String
    private(set) var times: [Double] = []
    private var offset: UInt64 = 0, buf = Data()
    private static let mark = Data(" ConsolidateAgentMessage".utf8)
    init(_ path: String) { self.path = path }
    func pull() {
      guard let h = FileHandle(forReadingAtPath: path) else { return }
      defer { try? h.close() }
      let end = (try? h.seekToEnd()) ?? offset
      if end < offset { offset = 0; buf = Data() }
      if end > offset + 1024 * 1024 { offset = end - 1024 * 1024; buf = Data() }   // only the latest answers matter
      guard end > offset, (try? h.seek(toOffset: offset)) != nil, let d = try? h.read(upToCount: Int(end - offset)) else { return }
      offset += UInt64(d.count); buf.append(d)
      guard let nl = buf.lastIndex(of: 0x0a) else { return }
      let done = Data(buf[...nl]); buf = Data(buf[(nl + 1)...])
      var from = done.startIndex
      while let m = done.range(of: Drawn.mark, in: from..<done.endIndex) {
        let start = done[..<m.lowerBound].lastIndex(of: 0x0a).map { $0 + 1 } ?? done.startIndex
        if let t = isoTime(String(decoding: done[start..<m.lowerBound].prefix { $0 != 0x20 }, as: UTF8.self)) { times.append(t) }
        from = m.upperBound
      }
      times = Array(times.suffix(8))
    }
  }
  /// One transcript, read on from where the last read stopped
  final class Rollout {
    let path: String
    private(set) var id = "", cwd = "", shown = false                         // shown: a session of a person, not a subagent, a review or codex exec
    private(set) var made = 0.0, working = false, at = 0.0                    // at: when the last turn started or ended; 0 = no turn yet
    private(set) var calls: [String: (at: Double, text: String)] = [:]        // tool calls of this turn without a result
    var old = 0.0                                                             // the `at` of a turn already judged to be from an earlier run
    var tab: Int32 = 0, sure = false                                          // the codex in a terminal that was seen showing it; sure: not just by folder and time
    private(set) var said: [Double] = []                                      // when its latest answers were written
    private var offset: UInt64 = 0, buf = Data(), reviewer = "", policy = ""
    init(_ path: String) {
      self.path = path
      guard let h = FileHandle(forReadingAtPath: path) else { return }
      defer { try? h.close() }
      var first = Data()                                                      // the first line holds the session's details (and Codex's whole instructions, so it is long)
      while first.count < 8 * 1024 * 1024, let d = try? h.read(upToCount: 64 * 1024), !d.isEmpty { first.append(d); if d.contains(0x0a) { break } }
      guard let nl = first.firstIndex(of: 0x0a), let j = try? JSONSerialization.jsonObject(with: first[..<nl]) as? [String: Any],
            j["type"] as? String == "session_meta", let p = j["payload"] as? [String: Any], let id = p["id"] as? String else { return }
      self.id = id; cwd = p["cwd"] as? String ?? ""
      made = Int(id.replacingOccurrences(of: "-", with: "").prefix(12), radix: 16).map { Double($0) / 1000 } ?? 0   // a UUIDv7 starts with the time in ms
      let src = p["source"] as? String ?? ((p["source"] as? [String: Any])?["custom"] != nil ? "custom" : "")
      shown = ["cli", "vscode", "appServer", "custom"].contains(src) && (p["thread_source"] as? String ?? "user") == "user"
      let size = (try? h.seekToEnd()) ?? 0                                    // a long transcript: start near the end, and go further back until a turn marker is in view
      var back: UInt64 = 256 * 1024
      while shown {
        offset = size > back ? size - back : 0; buf = Data(); at = 0; calls = [:]
        pull(skipPartial: offset > 0)
        if at > 0 || offset == 0 || back >= size { break }
        back *= 8
      }
    }
    private static let marks = ["\"task_started\"", "\"task_complete\"", "\"turn_aborted\"", "_call\"", "_call_output\"", "\"turn_context\"", "\"role\":\"assistant\""].map { Data($0.utf8) }
    func pull(skipPartial: Bool = false) {
      guard let h = FileHandle(forReadingAtPath: path) else { return }
      defer { try? h.close() }
      let end = (try? h.seekToEnd()) ?? offset
      if end < offset { offset = 0; buf = Data(); at = 0; working = false; calls = [:] }   // rewritten: read it again
      guard end > offset else { return }
      try? h.seek(toOffset: offset)
      var skip = skipPartial
      while offset < end, let d = try? h.read(upToCount: Int(min(end - offset, 1024 * 1024))), !d.isEmpty {
        offset += UInt64(d.count); buf.append(d)
        var start = buf.startIndex
        while let nl = buf[start...].firstIndex(of: 0x0a) {
          if skip { skip = false } else if nl > start { autoreleasepool { line(buf[start..<nl]) } }
          start = nl + 1
        }
        buf = Data(buf[start...])
      }
    }
    private func line(_ l: Data) {
      guard Rollout.marks.contains(where: { l.range(of: $0) != nil }),        // most lines (messages, outputs, token counts) need no parsing
            let j = try? JSONSerialization.jsonObject(with: l) as? [String: Any], let p = j["payload"] as? [String: Any] else { return }
      let time = (j["timestamp"] as? String).flatMap(isoTime) ?? Date().timeIntervalSince1970
      switch (j["type"] as? String, p["type"] as? String) {
      case ("turn_context", _): reviewer = p["approvals_reviewer"] as? String ?? "user"; policy = p["approval_policy"] as? String ?? ""
      case ("event_msg", "task_started"): working = true; at = time; calls = [:]
      case ("event_msg", "task_complete"), ("event_msg", "turn_aborted"): working = false; at = time; calls = [:]
      case ("response_item", "message"): if p["role"] as? String == "assistant" { said = Array((said + [time]).suffix(32)) }
      case ("response_item", let t?) where t.hasSuffix("_call"):
        if let id = p["call_id"] as? String { calls[id] = (time, (p["name"] as? String ?? "") + " " + (p["input"] as? String ?? p["arguments"] as? String ?? "")) }
      case ("response_item", let t?) where t.hasSuffix("_call_output"): if let id = p["call_id"] as? String { calls[id] = nil }
      default: break
      }
    }
    /// Is it waiting for you, judged from the transcript alone (codex running the session itself, without the server)? nil = no, "permission" = a tool needs your OK.
    /// A call that asks to leave the sandbox stays open both while you decide and while it then runs; once it runs, codex has started a process for it
    func asking(_ owner: Int32) -> String? {
      if calls.values.contains(where: { $0.text.contains("request_user_input") }) { return "" }
      guard reviewer == "user", policy != "never", let c = calls.values.filter({ $0.text.contains("require_escalated") }).max(by: { $0.at < $1.at }) else { return nil }
      return childStarted(owner, since: c.at - 0.5) ? nil : "permission"
    }
  }
}
private let isoFull: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f }()
private func isoTime(_ s: String) -> Double? { isoFull.date(from: s)?.timeIntervalSince1970 }

// ---------- The Codex background server ----------
/// Asks the server, over its control socket (WebSocket, JSON-RPC), whether sessions wait for you. It reads their status and nothing else: no session is
/// subscribed to, resumed or answered. The connection is kept only while there is something to ask, and a server that doesn't answer is left alone for 30 seconds
final class CodexDaemon {
  private let path: String
  private var fd: Int32 = -1, buf = Data(), n = 0, retryAt = 0.0, deadline = Date()
  init(_ path: String) { self.path = path }
  deinit { close() }
  func close() { if fd >= 0 { Darwin.close(fd); fd = -1 }; buf = Data() }
  /// Session id → what it waits for (empty: just working). A session the server doesn't run is left out
  func flags(_ ids: [String], now: Double) -> [String: [String]] {
    deadline = Date(timeIntervalSinceNow: 2)
    if fd < 0 {
      guard now >= retryAt else { return [:] }
      guard connect() else { close(); retryAt = now + 30; return [:] }
    }
    var out: [String: [String]] = [:]
    for id in ids {
      guard let r = call("thread/read", ["threadId": id, "includeTurns": false]) else { close(); break }
      let st = ((r["result"] as? [String: Any])?["thread"] as? [String: Any])?["status"] as? [String: Any]
      if let t = st?["type"] as? String, t != "notLoaded" { out[id] = st?["activeFlags"] as? [String] ?? [] }
    }
    return out
  }
  private func connect() -> Bool {
    guard let real = realPath(path) else { return false }                     // a link: the socket itself lives in a temp folder, because socket paths must be short
    var a = sockaddr_un(); a.sun_family = sa_family_t(AF_UNIX)
    let b = Array(real.utf8); guard b.count < MemoryLayout.size(ofValue: a.sun_path) else { return false }
    withUnsafeMutableBytes(of: &a.sun_path) { $0.copyBytes(from: b) }
    fd = socket(AF_UNIX, SOCK_STREAM, 0); guard fd >= 0 else { return false }
    var one: Int32 = 1, t = timeval(tv_sec: 1, tv_usec: 0)
    setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, socklen_t(MemoryLayout<Int32>.size))
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &t, socklen_t(MemoryLayout<timeval>.size)); setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &t, socklen_t(MemoryLayout<timeval>.size))
    guard withUnsafePointer(to: &a, { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.connect(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }) == 0 else { return false }
    let key = Data((0..<16).map { _ in UInt8.random(in: 0...255) }).base64EncodedString()
    guard send(Data("GET / HTTP/1.1\r\nHost: localhost\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: \(key)\r\nSec-WebSocket-Version: 13\r\n\r\n".utf8)) else { return false }
    let stop = Data("\r\n\r\n".utf8)
    while buf.range(of: stop) == nil { guard buf.count < 16384, more() else { return false } }
    let head = buf.range(of: stop)!
    guard String(decoding: buf[..<head.lowerBound], as: UTF8.self).hasPrefix("HTTP/1.1 101") else { return false }
    buf = Data(buf[head.upperBound...])
    guard call("initialize", ["clientInfo": ["name": "dotbuddy", "title": "Dot Buddy", "version": APP_VERSION]])?["result"] != nil else { return false }
    return frame(1, (try? JSONSerialization.data(withJSONObject: ["method": "initialized"])) ?? Data())
  }
  private func call(_ method: String, _ params: [String: Any]) -> [String: Any]? {
    n += 1
    guard let d = try? JSONSerialization.data(withJSONObject: ["id": n, "method": method, "params": params]), frame(1, d) else { return nil }
    while let m = message() {                                                 // notifications to every client come in between; skip them
      if let j = try? JSONSerialization.jsonObject(with: m) as? [String: Any], j["method"] == nil, (j["id"] as? NSNumber)?.intValue == n { return j }
    }
    return nil
  }
  /// One WebSocket message (a client masks what it sends, a server doesn't)
  private func message() -> Data? {
    var whole = Data()
    while true {
      guard let h = take(2) else { return nil }
      var len = Int(h[1] & 0x7f)
      if len >= 126 { guard let x = take(len == 126 ? 2 : 8) else { return nil }; len = x.reduce(0) { ($0 & 0xff_ffff_ffff) << 8 | Int($1) } }
      guard len <= 32 * 1024 * 1024, let d = take(len) else { return nil }
      switch h[0] & 0x0f {
      case 0, 1, 2: whole.append(contentsOf: d); if h[0] & 0x80 != 0 { return whole }
      case 8: return nil
      case 9: guard frame(10, Data(d)) else { return nil }
      default: break
      }
    }
  }
  private func frame(_ op: UInt8, _ d: Data) -> Bool {
    var f: [UInt8] = [0x80 | op]
    if d.count < 126 { f.append(0x80 | UInt8(d.count)) }
    else if d.count < 65536 { f += [0xfe, UInt8(d.count >> 8), UInt8(d.count & 0xff)] }
    else { return false }                                                     // nothing sent here is that long
    let mask = (0..<4).map { _ in UInt8.random(in: 0...255) }
    f += mask
    for (k, b) in d.enumerated() { f.append(b ^ mask[k % 4]) }
    return send(Data(f))
  }
  private func send(_ d: Data) -> Bool {
    var sent = 0
    while sent < d.count {
      let k = d.withUnsafeBytes { Darwin.send(fd, $0.baseAddress! + sent, d.count - sent, 0) }
      guard k > 0 else { return false }
      sent += k
    }
    return true
  }
  private func take(_ k: Int) -> [UInt8]? {
    while buf.count < k { guard more() else { return nil } }
    let d = [UInt8](buf.prefix(k)); buf = Data(buf.dropFirst(k)); return d
  }
  private func more() -> Bool {
    guard deadline.timeIntervalSinceNow > 0 else { return false }
    var b = [UInt8](repeating: 0, count: 65536)
    let k = recv(fd, &b, b.count, 0)
    guard k > 0 else { return false }
    buf.append(contentsOf: b[0..<k]); return true
  }
}

// ---------- Looking at processes (libproc) ----------
func realPath(_ p: String) -> String? { guard let c = realpath(p, nil) else { return nil }; defer { free(c) }; return String(cString: c) }
private func cString<T>(_ t: T) -> String { withUnsafeBytes(of: t) { String(decoding: $0.prefix(while: { $0 != 0 }), as: UTF8.self) } }
/// This user's processes named codex
private func codexPids() -> [Int32] {
  let w = MemoryLayout<Int32>.stride, n = proc_listpids(UInt32(PROC_UID_ONLY), getuid(), nil, 0); guard n > 0 else { return [] }
  var pids = [Int32](repeating: 0, count: Int(n) / w + 16)
  let got = proc_listpids(UInt32(PROC_UID_ONLY), getuid(), &pids, Int32(pids.count * w))
  return pids.prefix(Int(max(0, got)) / w).filter { p in procInfo(p).map { cString($0.pbi_comm) == "codex" } ?? false }
}
/// Paths of the files a process has open for writing
private func writtenFiles(_ pid: Int32) -> [String] {
  let n = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, nil, 0); guard n > 0 else { return [] }
  let w = MemoryLayout<proc_fdinfo>.stride
  var fds = [proc_fdinfo](repeating: proc_fdinfo(), count: Int(n) / w + 8)
  let got = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, &fds, Int32(fds.count * w))
  return fds.prefix(Int(max(0, got)) / w).filter { $0.proc_fdtype == UInt32(PROX_FDTYPE_VNODE) }.compactMap { f in
    var v = vnode_fdinfowithpath(); let sz = Int32(MemoryLayout<vnode_fdinfowithpath>.size)
    guard proc_pidfdinfo(pid, f.proc_fd, PROC_PIDFDVNODEPATHINFO, &v, sz) == sz, v.pfi.fi_openflags & UInt32(FWRITE) != 0 else { return nil }
    return cString(v.pvip.vip_path)
  }
}
private func procStart(_ pid: Int32) -> Double { procInfo(pid).map { Double($0.pbi_start_tvsec) + Double($0.pbi_start_tvusec) / 1e6 } ?? 0 }
private func procCwd(_ pid: Int32) -> String {
  var v = proc_vnodepathinfo(); let sz = Int32(MemoryLayout<proc_vnodepathinfo>.size)
  return proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &v, sz) == sz ? cString(v.pvi_cdir.vip_path) : ""
}
/// The raw argument block a process was started with
private func procArgs(_ pid: Int32) -> Data? {
  var mib = [CTL_KERN, KERN_PROCARGS2, pid], n = 0
  guard sysctl(&mib, 3, nil, &n, nil, 0) == 0, n > 4 else { return nil }
  var b = [UInt8](repeating: 0, count: n)
  return sysctl(&mib, 3, &b, &n, nil, 0) == 0 ? Data(b.prefix(n)) : nil
}
/// Has pid started a program of its own (not another codex helper) since t
private func childStarted(_ pid: Int32, since t: Double) -> Bool {
  var pids = [Int32](repeating: 0, count: 512)
  let got = proc_listpids(UInt32(PROC_PPID_ONLY), UInt32(pid), &pids, Int32(pids.count * MemoryLayout<Int32>.stride))
  return pids.prefix(Int(max(0, got)) / MemoryLayout<Int32>.stride).contains { p in
    procInfo(p).map { Double($0.pbi_start_tvsec) + Double($0.pbi_start_tvusec) / 1e6 >= t && !cString($0.pbi_comm).hasPrefix("codex") } ?? false
  }
}
