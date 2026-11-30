import SwiftUI
import WebKit

/// Shows an idea's mind map. It loads the bundled mindmap.html page in a WKWebView
/// (a small built-in web browser) and hands it the idea's outline plus the links between ideas.
/// The page draws the map with D3 and handles pinch-to-zoom and panning.
struct MindMapView: UIViewRepresentable {
    let markdown: String
    let links: [MapLink]

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false   // the page does its own panning and zooming

        context.coordinator.webView = webView
        context.coordinator.payload = payload

        if let page = Bundle.main.url(forResource: "mindmap", withExtension: "html") {
            webView.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // Runs whenever the idea changes, so the map redraws when new memos come in.
        context.coordinator.payload = payload
        context.coordinator.render()
    }

    /// The data the page needs, in the shape renderMap() expects.
    private var payload: Payload {
        Payload(
            markdown: markdown,
            links: links.map { Payload.Link(from: $0.from, to: $0.to, label: $0.type.label) }
        )
    }

    struct Payload: Encodable, Equatable {
        struct Link: Encodable, Equatable {
            var from: String
            var to: String
            var label: String
        }
        var markdown: String
        var links: [Link]
    }

    /// Waits for the page to finish loading, then sends it the map data.
    final class Coordinator: NSObject, WKNavigationDelegate {
        weak var webView: WKWebView?
        var payload: Payload?
        private var pageLoaded = false
        private var renderedPayload: Payload?

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            pageLoaded = true
            render()
        }

        func render() {
            guard pageLoaded, let webView, let payload, payload != renderedPayload else { return }
            renderedPayload = payload
            // JSON is a text format JavaScript reads directly, so this passes the data in safely.
            guard let data = try? JSONEncoder().encode(payload),
                  let json = String(data: data, encoding: .utf8) else { return }
            webView.evaluateJavaScript("renderMap(\(json))")
        }
    }
}

#Preview {
    MindMapView(markdown: SampleData.porchLight.mapMarkdown, links: SampleData.porchLight.mapLinks)
}
