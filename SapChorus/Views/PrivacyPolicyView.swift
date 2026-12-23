import SwiftUI
import WebKit

/// The dedicated policy reader is intentionally not a general browser.
struct PrivacyPolicyView: View {
    private static let policyURL = URL(string: "https://youngkkid.github.io/ios-app-privacy-policies/sap-chorus/")!
    private static let externalLinks: Set<String> = [
        "https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages",
        "https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement",
        "https://github.com/youngkkid/ios-app-privacy-policies/issues"
    ]
    private struct Request: Equatable {
        let id = UUID()
        let online: Bool
    }
    private enum Phase: Equatable {
        case loading, online, offline(String), unavailable
    }
    @State private var request: Request
    @State private var phase: Phase = .loading

    init(online: Bool = true) { _request = State(initialValue: Request(online: online)) }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                switch phase {
                case .loading:
                    HStack { ProgressView(); Text("Opening privacy policy…").font(.subheadline) }
                        .accessibilityIdentifier("privacyLoading")
                case .online:
                    Text("Online policy").font(.subheadline).accessibilityIdentifier("privacyOnline")
                case .offline(let reason):
                    Text(reason).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("privacyOffline")
                case .unavailable:
                    Text("The policy could not be displayed. Try again.")
                        .font(.subheadline).accessibilityIdentifier("privacyUnavailable")
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 16) { actions }
                    VStack(alignment: .leading, spacing: 4) { actions }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(Ink.green).background(Ink.paper)
            Divider()
            Reader(request: request) { phase = $0 }
                .accessibilityIdentifier("privacyWebView")
        }
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
    }
    @ViewBuilder private var actions: some View {
        Button("Retry online") { reload(online: true) }
            .frame(minHeight: 44).accessibilityIdentifier("privacyRetry")
        Button("Read offline") { reload(online: false) }
            .frame(minHeight: 44).accessibilityIdentifier("privacyReadOffline")
    }
    private func reload(online: Bool) {
        phase = .loading
        request = Request(online: online)
    }

    private struct Reader: UIViewRepresentable {
        let request: Request
        let publish: (Phase) -> Void
        func makeCoordinator() -> Coordinator { Coordinator(publish: publish) }
        func makeUIView(context: Context) -> WKWebView {
            let config = WKWebViewConfiguration()
            config.websiteDataStore = .nonPersistent()
            config.defaultWebpagePreferences.allowsContentJavaScript = false
            config.preferences.javaScriptCanOpenWindowsAutomatically = false
            let web = WKWebView(frame: .zero, configuration: config)
            web.navigationDelegate = context.coordinator
            web.allowsBackForwardNavigationGestures = false
            context.coordinator.begin(request, web: web)
            return web
        }
        func updateUIView(_ web: WKWebView, context: Context) {
            context.coordinator.publish = publish
            context.coordinator.begin(request, web: web)
        }
        static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
            web.navigationDelegate = nil
            web.stopLoading()
        }

        final class Coordinator: NSObject, WKNavigationDelegate {
            var publish: (Phase) -> Void
            private var requestID: UUID?
            private var current: WKNavigation?
            private var offline = false
            private var offlineReason = "Bundled offline copy. No network request was made."
            private var didRecover = false
            init(publish: @escaping (Phase) -> Void) { self.publish = publish }

            private func report(_ phase: Phase) {
                let id = requestID
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.requestID == id else { return }
                    self.publish(phase)
                }
            }
            func begin(_ request: Request, web: WKWebView) {
                guard requestID != request.id else { return }
                requestID = request.id
                current = nil
                web.stopLoading()
                didRecover = false
                report(.loading)
                if request.online {
                    offline = false
                    current = web.load(URLRequest(url: PrivacyPolicyView.policyURL,
                                              cachePolicy: .reloadIgnoringLocalCacheData,
                                              timeoutInterval: 20))
                } else {
                    useOffline(web, reason: "Bundled offline copy. No network request was made.")
                }
            }
            private func useOffline(_ web: WKWebView, reason: String) {
                current = nil
                web.stopLoading()
                offline = true
                offlineReason = reason
                guard let url = Bundle.main.url(forResource: "PrivacyPolicy", withExtension: "html"),
                      let html = try? String(contentsOf: url, encoding: .utf8) else {
                    report(.unavailable)
                    return
                }
                report(.loading)
                current = web.loadHTMLString(html, baseURL: nil)
            }
            private func fail(_ web: WKWebView) {
                if offline { report(.unavailable) }
                else { useOffline(web, reason: "The online policy could not load. Showing the bundled offline copy.") }
            }
            private func cancelToOffline(_ web: WKWebView) {
                guard !offline else { return }
                let id = requestID
                DispatchQueue.main.async { [weak self, weak web] in
                    guard let self, let web, self.requestID == id, !self.offline else { return }
                    self.fail(web)
                }
            }
            func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                         decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
                guard let url = navigationAction.request.url else {
                    decisionHandler(.cancel); cancelToOffline(webView); return
                }
                // Only an actual link tap to an exact link in the bundled policy is sent to Safari/default browser.
                if navigationAction.navigationType == .linkActivated,
                   PrivacyPolicyView.externalLinks.contains(url.absoluteString) {
                    decisionHandler(.cancel)
                    UIApplication.shared.open(url)
                    return
                }
                guard navigationAction.targetFrame?.isMainFrame == true else {
                    decisionHandler(.cancel); return
                }
                if !offline && url == PrivacyPolicyView.policyURL {
                    decisionHandler(.allow)
                } else if offline && url.absoluteString == "about:blank" {
                    decisionHandler(.allow)
                } else {
                    decisionHandler(.cancel)
                    if navigationAction.navigationType != .linkActivated { cancelToOffline(webView) }
                }
            }
            func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse,
                         decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
                guard navigationResponse.isForMainFrame else { decisionHandler(.cancel); return }
                if offline {
                    decisionHandler(.allow); return
                }
                guard let response = navigationResponse.response as? HTTPURLResponse,
                      response.url == PrivacyPolicyView.policyURL,
                      (200..<300).contains(response.statusCode),
                      response.mimeType?.lowercased() == "text/html" else {
                    decisionHandler(.cancel); cancelToOffline(webView); return
                }
                decisionHandler(.allow)
            }
            func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
                guard navigation === current else { return }
                report(offline ? .offline(offlineReason) : .online)
            }
            func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
                guard navigation === current else { return }
                fail(webView)
            }
            func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
                guard navigation === current else { return }
                fail(webView)
            }
            func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
                if didRecover { report(.unavailable); return }
                didRecover = true
                useOffline(webView, reason: "The reader was interrupted. Showing the bundled offline copy.")
            }
        }
    }
}
