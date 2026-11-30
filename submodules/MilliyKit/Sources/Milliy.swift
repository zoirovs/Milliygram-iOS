import Foundation
import UIKit
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext

/// Milliygram qo'shimchalari uchun kirish nuqtalari (ChatListController, Sozlamalar).
public enum Milliy {
    private static var sheetShown = false

    static func strings(_ context: AccountContext) -> MilliyStrings {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        return MilliyStrings(languageCode: presentationData.strings.baseLanguageCode)
    }

    /// Chatlar ro'yxati ko'ringanda: statistika, hudud oynasi, tugallanmagan kanal qo'shilishi.
    public static func chatListAppeared(context: AccountContext, controller: UIViewController) {
        MilliyStats.ping(context)
        MilliyData.resumeJoin(context)
        if MilliyData.district(context) != nil {
            return
        }
        if MilliyData.applyGlobalChoice(context) {
            MilliyStats.pingNow(context)
            return
        }
        let k = "milliy_region_asked_" + MilliyData.accountKey(context)
        if sheetShown || UserDefaults.standard.bool(forKey: k) {
            return
        }
        sheetShown = true
        Queue.mainQueue().after(1.5) {
            guard controller.view.window != nil else {
                sheetShown = false
                return
            }
            UserDefaults.standard.set(true, forKey: k)
            MilliyRegionSheet.present(context: context, from: controller, onClose: {
                sheetShown = false
            })
        }
    }

    /// Sozlamalardagi «Milliygram» bo'limi.
    public static func openSettings(context: AccountContext, from controller: UIViewController) {
        let settings = MilliySettingsController(context: context)
        let nav = UINavigationController(rootViewController: settings)
        controller.present(nav, animated: true)
    }

    public static var settingsTitle: String {
        return "Milliygram"
    }
}

/// Anonim foydalanish statistikasi: tasodifiy qurilma ID, versiya, hudud, rozilik. Kuniga bir marta.
enum MilliyStats {
    private static var deviceId: String {
        if let id = UserDefaults.standard.string(forKey: "milliy_stats_device") {
            return id
        }
        let id = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        UserDefaults.standard.set(id, forKey: "milliy_stats_device")
        return id
    }

    private static var today: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = TimeZone(secondsFromGMT: 5 * 3600)
        return f.string(from: Date())
    }

    static func ping(_ context: AccountContext) {
        if UserDefaults.standard.string(forKey: "milliy_stats_day") == today {
            return
        }
        pingNow(context)
    }

    static func pingNow(_ context: AccountContext) {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        var path = "ping?d=\(deviceId)&v=\(MilliyAPI.enc("ios-" + version))&a=1"
        if let district = MilliyData.district(context) {
            path += "&district=\(MilliyAPI.enc(district))&c=\(MilliyData.joinDeclined(context) ? 0 : 1)"
            if let mahalla = MilliyData.mahalla(context) {
                path += "&mahalla=\(MilliyAPI.enc(mahalla))"
            }
        }
        let day = today
        MilliyAPI.get(path) { data in
            if data != nil {
                UserDefaults.standard.set(day, forKey: "milliy_stats_day")
            }
        }
    }
}
