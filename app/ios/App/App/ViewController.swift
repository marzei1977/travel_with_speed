import Capacitor

// Eigener Bridge-Controller, nur um Plugins aus dem App-Target anzumelden:
// `cap sync` kennt nur Plugins aus npm-Paketen. SceneDelegate setzt ihn ein
// (Main.storyboard verweist ebenfalls hierher, wird aber nicht benutzt).
class ViewController: CAPBridgeViewController {
    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(LiveAktivitaetPlugin())
        NSLog("LiveAktivitaet: Plugin angemeldet")
    }
}
