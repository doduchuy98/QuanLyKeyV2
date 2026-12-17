import Foundation
import UIKit
import WebKit

// Only the bundled UI may use this fixed HTTPS endpoint.
final class AdminBridge: NSObject, WKScriptMessageHandlerWithReply, URLSessionTaskDelegate {
    private let endpoint = URL(string: "https://script.google.com/macros/s/AKfycbzb6ZsHhlwHcHkm0kYsk8nOFmYj_X3BOLkUYOpAkLRkw56iatNY38M7urLqguR9yCnD/exec")!
    private let allowed: Set<String> = ["adminLogin", "adminLogout", "adminVerify", "getDevices", "getLogs", "approveRequest", "generateKey", "rejectRequest", "blockDevice", "unblockDevice", "extendLicense", "revokeLicense", "resetDevice", "changeAdminKey", "ping"]

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping (Any?, String?) -> Void) {
        guard message.frameInfo.isMainFrame,
              let source = message.frameInfo.request.url,
              let local = Bundle.main.url(forResource: "Index", withExtension: "html"),
              source.isFileURL, source.standardizedFileURL.path == local.standardizedFileURL.path,
              let body = message.body as? String, let data = body.data(using: .utf8), data.count <= 12000,
              let payload = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let action = payload["action"] as? String else {
            replyHandler(nil, "Yêu cầu nội bộ không hợp lệ."); return
        }
        if action == "nativeCopy" {
            guard let text = payload["text"] as? String, !text.isEmpty, text.count <= 512 else { replyHandler(nil, "Không có KEY để sao chép."); return }
            DispatchQueue.main.async {
                UIPasteboard.general.setItems([["public.utf8-plain-text": text]], options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
                replyHandler("{\"ok\":true}", nil)
            }
            return
        }
        guard allowed.contains(action) else { replyHandler(nil, "Hành động không được hỗ trợ."); return }
        var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 35)
        request.httpMethod = "POST"
        request.setValue("text/plain;charset=UTF-8", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = data
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 35
        config.timeoutIntervalForResource = 50
        config.httpShouldSetCookies = false
        let session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        session.dataTask(with: request) { data, response, error in
            defer { session.finishTasksAndInvalidate() }
            func finish(_ value: String?, _ problem: String?) { DispatchQueue.main.async { replyHandler(value, problem) } }
            if let error = error as NSError? {
                finish(nil, error.code == NSURLErrorTimedOut ? "Máy chủ phản hồi quá chậm. Hãy thử lại." : "Không kết nối được máy chủ. Kiểm tra mạng."); return
            }
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                finish(nil, "Máy chủ từ chối yêu cầu. Kiểm tra URL /exec và quyền triển khai."); return
            }
            guard let data = data, data.count <= 10_000_000,
                  let result = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any], result["ok"] is Bool,
                  let text = String(data: data, encoding: .utf8) else {
                finish(nil, "Máy chủ không trả JSON hợp lệ. Kiểm tra doPost và quyền truy cập Apps Script."); return
            }
            finish(text, nil)
        }.resume()
    }

    // ContentService returns a short-lived HTTPS URL at script.googleusercontent.com.
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        guard let url = request.url, url.scheme == "https", url.host == "script.googleusercontent.com", request.httpMethod == "GET" || request.httpMethod == "HEAD" else {
            completionHandler(nil); return
        }
        completionHandler(request)
    }
}
