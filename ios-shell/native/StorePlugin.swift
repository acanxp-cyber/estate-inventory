
/* ===== 本地 StoreKit 2 插件（构建时追加到 AppDelegate.swift，避免改 pbxproj） ===== */
import Foundation
import StoreKit
import Capacitor

@objc(StorePlugin)
public class StorePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "StorePlugin"
    public let jsName = "Store"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "getProduct", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "purchase", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "restore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "entitlement", returnType: CAPPluginReturnPromise)
    ]

    private let productId = "com.acanxp.estateinv.pro"

    private func hasEntitlement() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == productId, t.revocationDate == nil {
                return true
            }
        }
        return false
    }

    @objc func getProduct(_ call: CAPPluginCall) {
        Task {
            do {
                let products = try await Product.products(for: [self.productId])
                guard let p = products.first else {
                    call.resolve(["available": false])
                    return
                }
                call.resolve([
                    "available": true,
                    "id": p.id,
                    "price": p.displayPrice,
                    "title": p.displayName
                ])
            } catch {
                call.reject("getProduct failed: \(error.localizedDescription)")
            }
        }
    }

    @objc func entitlement(_ call: CAPPluginCall) {
        Task {
            let active = await self.hasEntitlement()
            call.resolve(["active": active])
        }
    }

    @objc func purchase(_ call: CAPPluginCall) {
        Task {
            do {
                let products = try await Product.products(for: [self.productId])
                guard let p = products.first else {
                    call.resolve(["active": false, "error": "no_product"])
                    return
                }
                let result = try await p.purchase()
                switch result {
                case .success(let verification):
                    if case .verified(let t) = verification {
                        await t.finish()
                        call.resolve(["active": true])
                    } else {
                        call.resolve(["active": false, "error": "unverified"])
                    }
                case .userCancelled:
                    call.resolve(["active": false, "error": "cancelled"])
                case .pending:
                    call.resolve(["active": false, "error": "pending"])
                @unknown default:
                    call.resolve(["active": false, "error": "unknown"])
                }
            } catch {
                call.reject("purchase failed: \(error.localizedDescription)")
            }
        }
    }

    @objc func restore(_ call: CAPPluginCall) {
        Task {
            do { try await AppStore.sync() } catch { }
            let active = await self.hasEntitlement()
            call.resolve(["active": active])
        }
    }
}

class MainViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(StorePlugin())
    }
}
