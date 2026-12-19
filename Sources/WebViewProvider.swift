import Foundation
import SwiftUI
import UIKit
import WebKit

final class WebViewProvider: NSObject, ObservableObject {
    let webView = WKWebView(frame: .zero)

    @Published private(set) var progress: Double = 0
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var pageTitle = ""
    @Published var errorMessage: String?

    private(set) var currentURL: URL?

    override init() {
        super.init()
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.backgroundColor = .systemBackground
        if #available(iOS 16.4, *) { webView.isInspectable = true }

        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.estimatedProgress), options: [.new], context: nil)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.title), options: [.new], context: nil)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.canGoBack), options: [.new], context: nil)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.canGoForward), options: [.new], context: nil)
    }

    deinit {
        webView.removeObserver(self, forKeyPath: #keyPath(WKWebView.estimatedProgress))
        webView.removeObserver(self, forKeyPath: #keyPath(WKWebView.title))
        webView.removeObserver(self, forKeyPath: #keyPath(WKWebView.canGoBack))
        webView.removeObserver(self, forKeyPath: #keyPath(WKWebView.canGoForward))
    }

    func load(_ url: URL) {
        errorMessage = nil
        currentURL = url
        progress = 0
        webView.load(URLRequest(url: url))
    }

    func reload() {
        if let currentURL {
            webView.reloadFromOrigin()
        } else {
            webView.reload()
        }
    }

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func stop() { webView.stopLoading() }
}

extension WebViewProvider: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        progress = 0
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        progress = 1
        pageTitle = webView.title ?? ""
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, error: Error) {
        errorMessage = error.localizedDescription
    }

    func webView(_ webView: WKWebView, didFailLoadWithError error: Error) {
        errorMessage = error.localizedDescription
    }

    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        // Let the remote service's own login/basic auth flow handle credentials.
        completionHandler(.performDefaultHandling, nil)
    }
}

extension WebViewProvider: WKUIDelegate {
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }
}

extension WebViewProvider {
    override func observeValue(forKeyPath keyPath: String?,
                               of object: Any?,
                               change: [NSKeyValueChangeKey: Any]?,
                               context: UnsafeMutableRawPointer?) {
        DispatchQueue.main.async {
            if keyPath == #keyPath(WKWebView.estimatedProgress) {
                self.progress = Double(self.webView.estimatedProgress)
            } else if keyPath == #keyPath(WKWebView.title) {
                self.pageTitle = self.webView.title ?? ""
            } else if keyPath == #keyPath(WKWebView.canGoBack) {
                self.canGoBack = self.webView.canGoBack
            } else if keyPath == #keyPath(WKWebView.canGoForward) {
                self.canGoForward = self.webView.canGoForward
            }
        }
    }
}

struct WebViewContainer: UIViewRepresentable {
    @ObservedObject var web: WebViewProvider
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        if web.currentURL == nil {
            web.load(url)
        }
        return web.webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        if web.currentURL != url {
            web.load(url)
        }
    }
}
