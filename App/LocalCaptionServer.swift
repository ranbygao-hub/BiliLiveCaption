import Foundation
import Network

final class LocalCaptionServer {
    private struct CaptionSnapshot: Codable {
        var ok: Bool
        var text: String
        var isFinal: Bool
        var sequence: Int
        var updatedAt: Double
        var status: String
        var language: String
        var error: String
    }

    private let queue = DispatchQueue(label: "io.github.ranbygao-hub.BiliLiveCaption.LocalCaptionServer")
    private var listener: NWListener?
    private var snapshot = CaptionSnapshot(
        ok: true,
        text: "",
        isFinal: false,
        sequence: 0,
        updatedAt: LocalCaptionServer.nowMilliseconds,
        status: EngineStatus.idle.rawValue,
        language: "zh-CN",
        error: ""
    )

    func start() throws {
        guard listener == nil else { return }

        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        parameters.requiredLocalEndpoint = .hostPort(
            host: .ipv4(.loopback),
            port: NWEndpoint.Port(rawValue: SharedConfig.localCaptionPort)!
        )

        let listener = try NWListener(using: parameters)
        listener.newConnectionHandler = { [weak self] connection in
            self?.handle(connection)
        }
        listener.stateUpdateHandler = { [weak self] state in
            if case let .failed(error) = state {
                self?.setStatus(.error, error: "本机字幕接口启动失败：\(error.localizedDescription)")
            }
        }
        listener.start(queue: queue)
        self.listener = listener
    }

    func reset(language: String) {
        update(text: "", isFinal: false, status: .idle, language: language, error: "")
    }

    func publish(text: String, isFinal: Bool, language: String) {
        update(text: text, isFinal: isFinal, status: .running, language: language, error: "")
    }

    func setStatus(_ status: EngineStatus, language: String? = nil, error: String? = nil) {
        queue.async {
            self.snapshot.sequence += 1
            self.snapshot.status = status.rawValue
            if let language {
                self.snapshot.language = language
            }
            self.snapshot.error = error ?? ""
            self.snapshot.updatedAt = Self.nowMilliseconds
        }
    }

    private func update(text: String, isFinal: Bool, status: EngineStatus, language: String, error: String) {
        queue.async {
            self.snapshot.sequence += 1
            self.snapshot.ok = true
            self.snapshot.text = text
            self.snapshot.isFinal = isFinal
            self.snapshot.status = status.rawValue
            self.snapshot.language = language
            self.snapshot.error = error
            self.snapshot.updatedAt = Self.nowMilliseconds
        }
    }

    private func handle(_ connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] _, _, _, _ in
            guard let self else {
                connection.cancel()
                return
            }

            let response = self.httpResponse()
            connection.send(content: response, completion: .contentProcessed { _ in
                connection.cancel()
            })
        }
    }

    private func httpResponse() -> Data {
        let body: Data
        do {
            body = try JSONEncoder().encode(snapshot)
        } catch {
            body = Data(#"{"ok":false,"status":"error","error":"无法编码字幕数据"}"#.utf8)
        }

        var header = ""
        header += "HTTP/1.1 200 OK\r\n"
        header += "Content-Type: application/json; charset=utf-8\r\n"
        header += "Cache-Control: no-store\r\n"
        header += "Access-Control-Allow-Origin: *\r\n"
        header += "Content-Length: \(body.count)\r\n"
        header += "\r\n"

        var response = Data(header.utf8)
        response.append(body)
        return response
    }

    private static var nowMilliseconds: Double {
        Date().timeIntervalSince1970 * 1_000
    }
}
