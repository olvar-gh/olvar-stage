import Foundation
import Network
import UniformTypeIdentifiers

// Only the bundled Expo web export is reachable. No device or app controls are exposed.
final class PreviewServer: @unchecked Sendable {
  private let q = DispatchQueue(label: "app.olvar.stage.preview")
  private var listener: NWListener?
  private let root = Bundle.main.resourceURL!.appendingPathComponent(
    "RehearsalWeb", isDirectory: true)
  private var origin = ""
  func start(_ done: @escaping @MainActor @Sendable (String) -> Void) {
    do {
      let p = NWParameters.tcp
      p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
      let service = try NWListener(using: p)
      listener = service
      service.stateUpdateHandler = { [weak self, weak service] state in
        guard let self else { return }
        if case .ready = state, let port = service?.port {
          let local = "127.0.0.1:\(port)"
          self.origin = local
          Task { @MainActor in done("http://" + local + "/") }
        }
        if case .failed = state { Task { @MainActor in done("") } }
      }
      service.newConnectionHandler = { [weak self] c in
        guard let self else { return }
        c.start(queue: self.q)
        self.receive(c, Data())
        self.q.asyncAfter(deadline: .now() + 12) { [weak c] in c?.cancel() }
      }
      service.start(queue: q)
    } catch { Task { @MainActor in done("") } }
  }
  private func receive(_ c: NWConnection, _ seen: Data) {
    c.receive(minimumIncompleteLength: 1, maximumLength: 16384) {
      [weak self] piece, _, end, error in
      guard let self, error == nil, let piece, seen.count + piece.count <= 32768 else {
        c.cancel()
        return
      }
      var data = seen
      data.append(piece)
      guard let range = data.range(of: Data("\r\n\r\n".utf8)) else {
        if !end { self.receive(c, data) } else { c.cancel() }
        return
      }
      let headers = String(decoding: data[..<range.lowerBound], as: UTF8.self).components(
        separatedBy: "\r\n")
      let first = headers[0].split(separator: " ")
      guard first.count == 3, first[0] == "GET", first[1].hasPrefix("/"),
        headers.contains(where: { $0.lowercased() == "host: " + self.origin }),
        let path = String(first[1].prefix(while: { $0 != "?" })).removingPercentEncoding,
        !path.contains(".."), !path.contains("\0"), !path.contains("\\")
      else {
        c.cancel()
        return
      }
      var url = self.root.appendingPathComponent(String(path.dropFirst()))
      if path == "/" || url.pathExtension.isEmpty {
        url = self.root.appendingPathComponent("index.html")
      }
      let mime =
        ["js": "application/javascript", "html": "text/html; charset=utf-8", "css": "text/css"]
        .first(where: { $0.key == url.pathExtension })?.value
        ?? UTType(filenameExtension: url.pathExtension)?.preferredMIMEType
        ?? "application/octet-stream"
      let body = try? Data(contentsOf: url, options: .mappedIfSafe)
      let status = body == nil ? "404 Not Found" : "200 OK"
      var response = Data(
        "HTTP/1.1 \(status)\r\nContent-Type: \(mime)\r\nContent-Length: \(body?.count ?? 0)\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
          .utf8)
      if let body { response.append(body) }
      c.send(content: response, completion: .contentProcessed { _ in c.cancel() })
    }
  }
}

struct Phone: Decodable, Identifiable, Sendable {
  var id: String { udid }
  let udid: String
  let name: String
  let state: String
  let deviceTypeIdentifier: String
  var system = ""
  enum CodingKeys: String, CodingKey { case udid, name, state, deviceTypeIdentifier }
}
enum Simulator {
  struct List: Decodable { var devices: [String: [Phone]] }
  static func run(_ args: [String]) -> (Bool, Data) {
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
    process.arguments = ["simctl"] + args
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    do { try process.run() } catch { return (false, Data()) }
    let result = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus == 0, result)
  }
  static func list() -> [Phone] {
    guard
      let list = try? JSONDecoder().decode(
        List.self, from: run(["list", "devices", "available", "-j"]).1)
    else { return [] }
    var phones: [Phone] = []
    for (os, devices) in list.devices where os.contains(".iOS-") {
      for var device in devices where device.deviceTypeIdentifier.contains("iPhone") {
        device.system =
          os.components(separatedBy: ".iOS-").last?.replacingOccurrences(of: "-", with: ".") ?? ""
        phones.append(device)
      }
    }
    return phones.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }
  static func launch(_ id: String, _ bundle: String) -> String? {
    guard list().contains(where: { $0.id == id }) else { return "기기 목록을 새로 고쳐 주세요." }
    guard run(["bootstatus", id, "-b"]).0 else { return "iPhone을 켤 수 없습니다. Xcode에서 기기를 확인하세요." }
    if !bundle.isEmpty && !run(["launch", id, bundle]).0 {
      return "이 기기에서 앱을 열지 못했습니다. 설치 여부와 앱 ID를 확인하세요."
    }
    return nil
  }
}
