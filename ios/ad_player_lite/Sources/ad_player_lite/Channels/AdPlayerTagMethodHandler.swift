import Flutter
import AdPlayerLite

final class AdPlayerTagMethodHandler {
    private var registry: ControllerRegistry?
    private var messenger: FlutterBinaryMessenger?
    private var controller: AdPlayerController?
    private var channel: FlutterMethodChannel?
    // Callbacks to Dart controllers (e.g. onInterstitialDismissed) go on the
    // AdPlayerController channel, where AdPlayerController routes them by id.
    private var controllerChannel: FlutterMethodChannel?
    
    // MARK: - Registration
    func registerChannel(
        _ registrar: FlutterPluginRegistrar,
        registry: ControllerRegistry,
        messenger: FlutterBinaryMessenger
    ) {
        self.registry = registry
        self.messenger = messenger
        channel = FlutterMethodChannel(name: "com.adservrs.adplayer.lite/AdPlayerTag", binaryMessenger: messenger)
        channel?.setMethodCallHandler { [weak self] call, result in
            self?.handle(call, result: result)
        }
        controllerChannel = FlutterMethodChannel(name: "com.adservrs.adplayer.lite/AdPlayerController", binaryMessenger: messenger)
    }
    
    // MARK: - Handle method calls through channel
    private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "newInReadController":
            newInReadController(arguments: call.arguments, result: result)
        case "newInterstitialController":
            newInterstitialController(arguments: call.arguments, result: result)
        default:
            result(FlutterError.notImplemented(name: call.method))
        }
    }
    
    // MARK: - Create new 'in-read' controller object from registered tag
    private func newInReadController(arguments: Any?, result: @escaping FlutterResult) {
        guard let params = arguments as? [String: Any],
              let id = params["id"] as? String,
              let registry = registry
        else {
            result(FlutterError.missingArguments())
            return
        }
        guard let tag = registry.getTag(id) else {
            result(FlutterError.missingArguments())
            return
        }
        let preLoader = mapPreLoader(params["preLoader"] as? [String: Any])
        let macros = params["macros"] as? [String: String] ?? [:]
        let controller = tag.newInReadController { config in
            config.preLoader = preLoader
            config.macros = macros
        }
        let controllerId = registry.addController(.inRead(controller))
        result(controllerId)
    }
    
    // MARK: - Create new 'interstitial' controller
    private func newInterstitialController(arguments: Any?, result: @escaping FlutterResult) {
        guard let params = arguments as? [String: Any],
              let id = params["id"] as? String,
              let registry = registry
        else {
            result(FlutterError.missingArguments())
            return
        }
        guard let tag = registry.getTag(id) else {
            result(FlutterError.missingArguments())
            return
        }
        
        var controllerConfiguration = AdPlayerControllerConfiguration()
        controllerConfiguration.macros = params["macros"] as? [String: String] ?? [:]
        
        var controllerId: String?
        let controller = tag.newInterstitialController(
            configuration: mapConfig(params),
            controllerConfiguration: controllerConfiguration
        ) { [weak self] in
            if let id = controllerId {
                self?.controllerChannel?.invokeMethod("onInterstitialDismissed", arguments: ["id": id])
            }
        }
        controllerId = registry.addController(.interstitial(controller))
        result(controllerId)
    }
    
    // MARK: - Parse config received from flutter 'arguments'
    private func mapConfig(_ params: [String: Any]) -> AdPlayerInterstitialConfiguration? {
        guard let config = params["config"] as? [String: Any],
              let noAdTimeout = config["noAdTimeout"] as? Double,
              let showCloseButtonAfterAdDuration = config["showCloseButtonAfterAdDuration"] as? Bool
        else { return nil }
        
        let stalledVideoTimeout = config["stalledVideoTimeout"] as? Double
        
        let congiguration = AdPlayerInterstitialConfiguration(
            noAdTimeout: noAdTimeout,
            stalledVideoTimeout: stalledVideoTimeout,
            showCloseButtonAfterAdDuration: showCloseButtonAfterAdDuration
        )
        return congiguration
    }

    // MARK: - Parse pre-loader received from flutter 'arguments'
    private func mapPreLoader(_ map: [String: Any]?) -> AdPlayerPreLoader? {
        guard let map,
              map["type"] as? String == "imageUrl",
              let urlString = map["imageUrl"] as? String,
              let url = URL(string: urlString)
        else { return nil }

        let scaleType: AdPlayerScaleType
        switch map["scaleType"] as? String {
        case "fill": scaleType = .fill
        case "contain": scaleType = .contain
        default: scaleType = .cover
        }
        let onClick = (map["clickThroughUrl"] as? String)
            .flatMap { URL(string: $0) }
            .map { AdPlayerPreLoader.clickThroughUrl($0) }

        return .imageUrl(url, scaleType: scaleType, onClick: onClick)
    }
}
