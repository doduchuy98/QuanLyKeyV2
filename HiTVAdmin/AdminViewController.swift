import UIKit
import WebKit

final class AdminViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private let localURL = Bundle.main.url(forResource: "Index", withExtension: "html")
    private let bridge = AdminBridge()
    private let navy = UIColor(red: 11/255, green: 18/255, blue: 32/255, alpha: 1)
    private var webView: WKWebView!
    private let progress = UIProgressView(progressViewStyle: .bar)
    private let errorPanel = UIStackView()
    private let errorLabel = UILabel()
    private var observation: NSKeyValueObservation?
    private let refresh = UIRefreshControl()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = navy
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.userContentController.addScriptMessageHandler(bridge, contentWorld: .page, name: "hitvAPI")
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.allowsInlineMediaPlayback = true
        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.isOpaque = false
        webView.backgroundColor = navy
        webView.scrollView.backgroundColor = navy
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.translatesAutoresizingMaskIntoConstraints = false
        refresh.addTarget(self, action: #selector(reloadPage), for: .valueChanged)
        webView.scrollView.refreshControl = refresh
        view.addSubview(webView)
        progress.translatesAutoresizingMaskIntoConstraints = false
        progress.progressTintColor = .systemBlue
        view.addSubview(progress)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            progress.topAnchor.constraint(equalTo: webView.topAnchor),
            progress.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progress.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        configureErrorPanel()
        observation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] web, _ in
            DispatchQueue.main.async {
                self?.progress.setProgress(Float(web.estimatedProgress), animated: true)
                self?.progress.isHidden = web.estimatedProgress >= 1
            }
        }
        loadHome()
    }
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    private func configureErrorPanel() {
        errorPanel.axis = .vertical
        errorPanel.alignment = .fill
        errorPanel.spacing = 16
        errorPanel.translatesAutoresizingMaskIntoConstraints = false
        errorPanel.backgroundColor = navy
        errorPanel.isLayoutMarginsRelativeArrangement = true
        errorPanel.layoutMargins = UIEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        errorPanel.layer.cornerRadius = 18
        let icon = UIImageView(image: UIImage(systemName: "wifi.exclamationmark"))
        icon.tintColor = .systemOrange
        icon.contentMode = .scaleAspectFit
        icon.heightAnchor.constraint(equalToConstant: 44).isActive = true
        let title = UILabel()
        title.text = "Không thể kết nối HiTV Admin"
        title.textColor = .white
        title.font = .preferredFont(forTextStyle: .headline)
        title.textAlignment = .center
        title.numberOfLines = 0
        errorLabel.textColor = .lightGray
        errorLabel.font = .preferredFont(forTextStyle: .subheadline)
        errorLabel.numberOfLines = 0
        errorLabel.textAlignment = .center
        var buttonConfig = UIButton.Configuration.filled()
        buttonConfig.title = "Thử kết nối lại"
        buttonConfig.baseBackgroundColor = .systemBlue
        let retry = UIButton(configuration: buttonConfig)
        retry.addTarget(self, action: #selector(loadHome), for: .touchUpInside)
        errorPanel.addArrangedSubview(icon)
        errorPanel.addArrangedSubview(title)
        errorPanel.addArrangedSubview(errorLabel)
        errorPanel.addArrangedSubview(retry)
        view.addSubview(errorPanel)
        NSLayoutConstraint.activate([
            errorPanel.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            errorPanel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            errorPanel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24)
        ])
        errorPanel.isHidden = true
    }
    @objc private func loadHome() {
        errorPanel.isHidden = true
        webView.isHidden = false
        progress.isHidden = false
        guard let localURL = localURL else {
            showError("Thiếu Index.html trong gói ứng dụng.")
            return
        }
        webView.loadFileURL(localURL, allowingReadAccessTo: localURL)
    }
    @objc private func reloadPage() {
        if webView.url == nil { loadHome() } else { webView.reload() }
    }
    private func showError(_ text: String) {
        refresh.endRefreshing()
        progress.isHidden = true
        webView.isHidden = true
        errorLabel.text = text
        errorPanel.isHidden = false
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { progress.isHidden = false }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { refresh.endRefreshing(); progress.isHidden = true }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { handle(error) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { handle(error) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { showError("Trang quản trị đã dừng. Hãy tải lại.") }
    private func handle(_ error: Error) {
        if (error as NSError).code == NSURLErrorCancelled { return }
        showError("Không tải được giao diện nội bộ. Hãy thử tải lại.")
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, let localURL = localURL,
              url.isFileURL, url.standardizedFileURL.path == localURL.standardizedFileURL.path,
              action.targetFrame?.isMainFrame == true else { decisionHandler(.cancel); return }
        decisionHandler(.allow)
    }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { nil }
    // HTML Service may use JS dialogs for confirmations. Keep them functional.
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: "HiTV Admin", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        guard view.window != nil, presentedViewController == nil else { completionHandler(); return }
        present(alert, animated: true)
    }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: "HiTV Admin", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Hủy", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "Đồng ý", style: .default) { _ in completionHandler(true) })
        guard view.window != nil, presentedViewController == nil else { completionHandler(false); return }
        present(alert, animated: true)
    }
    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let alert = UIAlertController(title: "HiTV Admin", message: prompt, preferredStyle: .alert)
        alert.addTextField { $0.text = defaultText }
        alert.addAction(UIAlertAction(title: "Hủy", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak alert] _ in completionHandler(alert?.textFields?.first?.text) })
        guard view.window != nil, presentedViewController == nil else { completionHandler(nil); return }
        present(alert, animated: true)
    }
}
