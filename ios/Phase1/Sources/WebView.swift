import SwiftUI
import WebKit

struct WebView: UIViewRepresentable {
    let url: URL
    let manager: CallInjectionManager

    func makeCoordinator() -> Coordinator {
        Coordinator(manager: manager)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let content = WKUserContentController()
        content.add(context.coordinator, name: "ylctSpeak")

        let bridge = """
        (function () {
          function post(text) {
            try { window.webkit.messageHandlers.ylctSpeak.postMessage(String(text)); } catch (e) {}
          }
          window.speak = function (text, recall) {
            try { if (!recall && window.pushHistory) window.pushHistory(text); } catch (e) {}
            post(text);
          };
          window.playLoud = function (text) { post(text); };
        })();
        """
        content.addUserScript(WKUserScript(source: bridge, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        config.userContentController = content

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        private let manager: CallInjectionManager

        init(manager: CallInjectionManager) {
            self.manager = manager
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "ylctSpeak", let text = message.body as? String else { return }
            Task { @MainActor in
                manager.speak(text)
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {}
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {}
    }
}
