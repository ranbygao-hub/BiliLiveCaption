import AppKit
import SafariServices

final class SafariWebExtensionHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {
        let inputItem = context.inputItems.first as? NSExtensionItem
        let message = inputItem?.userInfo?[SFExtensionMessageKey] as? [String: Any]
        let messageType = message?["type"] as? String ?? "getCaption"

        switch messageType {
        case "openApp":
            if let url = URL(string: "bililivecaption://open") {
                NSWorkspace.shared.open(url)
            }
            complete(context, response: ["ok": true])
        default:
            fetchCaption(context: context)
        }
    }

    private func complete(_ context: NSExtensionContext, response: [String: Any]) {
        let responseItem = NSExtensionItem()
        responseItem.userInfo = [SFExtensionMessageKey: response]
        context.completeRequest(returningItems: [responseItem], completionHandler: nil)
    }

    private func fetchCaption(context: NSExtensionContext) {
        guard let url = URL(string: "http://127.0.0.1:\(SharedConfig.localCaptionPort)/caption") else {
            complete(context, response: [
                "ok": false,
                "status": EngineStatus.error.rawValue,
                "error": "本机字幕接口地址无效。"
            ])
            return
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 1

        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            if let error {
                self?.complete(context, response: [
                    "ok": false,
                    "status": EngineStatus.error.rawValue,
                    "error": "无法连接 BiliLiveCaption App。请先打开 App 并点击开始识别。(\(error.localizedDescription))"
                ])
                return
            }

            guard
                let data,
                let response = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else {
                self?.complete(context, response: [
                    "ok": false,
                    "status": EngineStatus.error.rawValue,
                    "error": "无法解析 BiliLiveCaption App 返回的字幕数据。"
                ])
                return
            }

            self?.complete(context, response: response)
        }.resume()
    }
}
