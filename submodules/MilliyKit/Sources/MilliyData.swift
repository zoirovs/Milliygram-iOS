import Foundation
import SwiftSignalKit
import TelegramCore
import AccountContext

struct MilliyDistrict {
    let code: String
    let name: String
}

struct MilliyRegion {
    let slug: String
    let name: String
    let districts: [MilliyDistrict]
}

/// Hudud ma'lumotlari va akkaunt bo'yicha saqlanadigan tanlov (UserDefaults).
enum MilliyData {
    private static let defaults = UserDefaults.standard

    // MARK: - Ilova ichidagi ro'yxatlar (Telegram/Telegram-iOS/Milliy/*.json)

    private static func bundleJSON(_ name: String) -> Any? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"), let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONSerialization.jsonObject(with: data)
    }

    static let regions: [MilliyRegion] = {
        guard let list = bundleJSON("milliy_regions") as? [[String: Any]] else {
            return []
        }
        return list.map { r in
            let districts = (r["districts"] as? [[String: Any]] ?? []).map { d in
                MilliyDistrict(code: d["code"] as? String ?? "", name: d["name"] as? String ?? "")
            }
            return MilliyRegion(slug: r["slug"] as? String ?? "", name: r["name"] as? String ?? "", districts: districts)
        }
    }()

    private static let mahallaMap: [String: [String]] = {
        return bundleJSON("milliy_mahallas") as? [String: [String]] ?? [:]
    }()

    static func mahallas(_ districtCode: String) -> [String] {
        return mahallaMap[districtCode] ?? []
    }

    // MARK: - Qidiruv kaliti (u/o, a/o, x/h, ye/e va tutuq belgilariga chidamli)

    static func searchKey(_ s: String) -> String {
        var t = s.lowercased()
        for a in ["ʻ", "ʼ", "'", "‘", "’", "`"] {
            t = t.replacingOccurrences(of: a, with: "")
        }
        t = t.replacingOccurrences(of: " mfy", with: "")
        t = t.replacingOccurrences(of: "ye", with: "e")
        t = t.replacingOccurrences(of: "x", with: "h")
        t = t.replacingOccurrences(of: "u", with: "o")
        t = t.replacingOccurrences(of: "a", with: "o")
        return t.trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Akkaunt bo'yicha tanlov

    static func accountKey(_ context: AccountContext) -> String {
        return "\(context.account.peerId)"
    }

    static func district(_ context: AccountContext) -> String? {
        return defaults.string(forKey: "milliy_district_" + accountKey(context))
    }

    static func districtName(_ context: AccountContext) -> String? {
        return defaults.string(forKey: "milliy_district_name_" + accountKey(context))
    }

    static func mahalla(_ context: AccountContext) -> String? {
        return defaults.string(forKey: "milliy_mahalla_" + accountKey(context))
    }

    static func joinDeclined(_ context: AccountContext) -> Bool {
        return defaults.bool(forKey: "milliy_join_declined_" + accountKey(context))
    }

    static func save(_ context: AccountContext, code: String, name: String, mahalla: String?, join: Bool) {
        let k = accountKey(context)
        defaults.set(code, forKey: "milliy_district_" + k)
        defaults.set(name, forKey: "milliy_district_name_" + k)
        if let mahalla = mahalla {
            defaults.set(mahalla, forKey: "milliy_mahalla_" + k)
        } else {
            defaults.removeObject(forKey: "milliy_mahalla_" + k)
        }
        defaults.set(!join, forKey: "milliy_join_declined_" + k)
        if defaults.string(forKey: "milliy_g_district") == nil {
            defaults.set(code, forKey: "milliy_g_district")
            defaults.set(name, forKey: "milliy_g_district_name")
            defaults.set(mahalla, forKey: "milliy_g_mahalla")
            defaults.set(join, forKey: "milliy_g_join")
        }
        if join {
            defaults.set(true, forKey: "milliy_join_sync_" + k)
            resumeJoin(context)
        }
    }

    /// Birinchi akkauntdagi tanlov keyingi akkauntlarga jim qo'llanadi. Qo'llangan bo'lsa true.
    static func applyGlobalChoice(_ context: AccountContext) -> Bool {
        guard district(context) == nil, let code = defaults.string(forKey: "milliy_g_district") else {
            return false
        }
        save(context, code: code, name: defaults.string(forKey: "milliy_g_district_name") ?? code, mahalla: defaults.string(forKey: "milliy_g_mahalla"), join: defaults.bool(forKey: "milliy_g_join"))
        return true
    }

    static var hideAds: Bool {
        get {
            return defaults.object(forKey: "milliy_hide_ads") == nil || defaults.bool(forKey: "milliy_hide_ads")
        }
        set {
            defaults.set(newValue, forKey: "milliy_hide_ads")
        }
    }

    // MARK: - Hudud kanallariga qo'shilish

    private static var joining = Set<String>()
    private static let joinDisposables = DisposableSet()

    /// Tugallanmagan ishni davom ettiradi. Bir marta taklif qilingan kanalga qayta qo'shmaydi.
    static func resumeJoin(_ context: AccountContext) {
        let k = accountKey(context)
        if joining.contains(k) {
            return
        }
        if defaults.bool(forKey: "milliy_join_sync_" + k) {
            guard let code = district(context) else {
                defaults.removeObject(forKey: "milliy_join_sync_" + k)
                return
            }
            joining.insert(k)
            MilliyAPI.get("channels?district=" + MilliyAPI.enc(code)) { data in
                guard let data = data, let list = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else {
                    joining.remove(k)
                    return
                }
                var offered = Set(defaults.stringArray(forKey: "milliy_offered_" + k) ?? [])
                var pending = defaults.stringArray(forKey: "milliy_join_pending_" + k) ?? []
                for item in list {
                    guard let username = (item["username"] as? String)?.lowercased(), !username.isEmpty, !offered.contains(username) else {
                        continue
                    }
                    offered.insert(username)
                    pending.append(username)
                }
                defaults.set(Array(offered), forKey: "milliy_offered_" + k)
                defaults.set(pending, forKey: "milliy_join_pending_" + k)
                defaults.removeObject(forKey: "milliy_join_sync_" + k)
                joinNext(context)
            }
        } else if !(defaults.stringArray(forKey: "milliy_join_pending_" + k) ?? []).isEmpty {
            joining.insert(k)
            joinNext(context)
        }
    }

    private static func joinNext(_ context: AccountContext) {
        let k = accountKey(context)
        var pending = defaults.stringArray(forKey: "milliy_join_pending_" + k) ?? []
        guard let username = pending.first else {
            joining.remove(k)
            if defaults.bool(forKey: "milliy_join_sync_" + k) {
                resumeJoin(context)
            }
            return
        }
        let signal = context.engine.peers.resolvePeerByName(name: username, referrer: nil)
        |> mapToSignal { result -> Signal<EnginePeer?, NoError> in
            guard case let .result(peer) = result else {
                return .complete()
            }
            return .single(peer)
        }
        |> take(1)
        |> timeout(20.0, queue: Queue.mainQueue(), alternate: .single(nil))
        |> deliverOnMainQueue
        joinDisposables.add(signal.startStrict(next: { peer in
            pending.removeAll(where: { $0 == username })
            defaults.set(pending, forKey: "milliy_join_pending_" + k)
            if let peer = peer, case let .channel(channel) = peer, channel.participationStatus != .member, channel.participationStatus != .kicked {
                joinDisposables.add(context.engine.peers.joinChannel(peerId: peer.id, hash: nil).startStrict(error: { _ in }))
            }
            Queue.mainQueue().after(1.5) {
                joinNext(context)
            }
        }))
    }
}
