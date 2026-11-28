import UIKit
import WebKit

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = ViewController()
        window?.makeKeyAndVisible()
        return true
    }
}

class ViewController: UIViewController, WKUIDelegate, PHPickerViewControllerDelegate {

    private var webView: WKWebView!
    private var pickCallback: (([URL]?) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 238/255, green: 241/255, blue: 245/255, alpha: 1)

        let configuration = WKWebViewConfiguration()
        webView = WKWebView(frame: view.bounds, configuration: configuration)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.uiDelegate = self
        view.addSubview(webView)

        // 加载内嵌的识别页面（file:// 协议 → 页面自动启用 jsQR 离线引擎）
        if let url = Bundle.main.url(forResource: "qrweb", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: Bundle.main.resourceURL ?? url.deletingLastPathComponent())
        }
    }

    // 支持 <input type="file">：弹出系统相册选择器
    func webView(_ webView: WKWebView,
                 runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping ([URL]?) -> Void) {
        var config = PHPickerConfiguration()
        config.filter = .images
        if #available(iOS 15.0, *) {
            config.selectionLimit = parameters.allowsMultipleSelection ? 0 : 1
        } else {
            config.selectionLimit = 1
        }
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        pickCallback = completionHandler
        present(picker, animated: true)
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        let callback = pickCallback
        pickCallback = nil
        picker.dismiss(animated: true)

        guard let provider = results.first?.itemProvider,
              provider.canLoadObject(ofClass: UIImage.self) else {
            callback?(nil)
            return
        }
        provider.loadObject(ofClass: UIImage.self) { object, _ in
            DispatchQueue.main.async {
                guard let image = object as? UIImage else { callback?(nil); return }
                let tmp = FileManager.default.temporaryDirectory
                    .appendingPathComponent("pick-\(UUID().uuidString).png")
                guard let data = image.pngData(), (try? data.write(to: tmp)) != nil else {
                    callback?(nil)
                    return
                }
                callback?([tmp])
            }
        }
    }
}
