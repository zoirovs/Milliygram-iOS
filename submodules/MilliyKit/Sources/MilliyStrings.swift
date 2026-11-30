import Foundation

/// Milliygram qo'shimcha matnlari: o'zbek (lotin/kirill), rus, ingliz.
enum MilliyLang {
    case uz, uzCyrl, ru, en
}

struct MilliyStrings {
    let lang: MilliyLang

    init(languageCode: String) {
        let code = languageCode.lowercased()
        if code.hasPrefix("uz") && (code.contains("cyr") || code.contains("cyrl")) {
            self.lang = .uzCyrl
        } else if code.hasPrefix("uz") {
            self.lang = .uz
        } else if code.hasPrefix("ru") || code.hasPrefix("be") || code.hasPrefix("uk") || code.hasPrefix("kk") {
            self.lang = .ru
        } else {
            self.lang = .en
        }
    }

    private func t(_ uz: String, _ ru: String, _ en: String) -> String {
        switch self.lang {
        case .uz: return uz
        case .uzCyrl: return MilliyTranslit.toCyrillic(uz)
        case .ru: return ru
        case .en: return en
        }
    }

    /// Joy nomlari (viloyat, tuman, mahalla) — kirill rejimida o'giriladi.
    func place(_ s: String) -> String {
        return self.lang == .uzCyrl ? MilliyTranslit.toCyrillic(s) : s
    }

    var chooseRegion: String { t("Viloyatingizni tanlang", "Выберите область", "Choose your region") }
    var chooseDistrict: String { t("Tumaningizni tanlang", "Выберите район", "Choose your district") }
    var chooseMahalla: String { t("Mahallangizni tanlang", "Выберите махаллю", "Choose your neighbourhood") }
    var searchDistrict: String { t("Tuman yoki shahar nomi", "Район или город", "District or city") }
    var searchMahalla: String { t("Mahalla nomi", "Название махалли", "Neighbourhood name") }
    var mahallaSkip: String { t("Mahallam roʻyxatda yoʻq", "Моей махалли нет в списке", "My neighbourhood isn't listed") }
    var notFound: String { t("Hech narsa topilmadi", "Ничего не найдено", "Nothing found") }
    var offerTitle: String { t("Hududingiz kanallari", "Каналы вашего региона", "Channels of your area") }
    var offerText: String { t("Qiziqarli va hududingizga oid kanallarga obuna boʻlishni istasangiz «Ruxsat berish» tugmasini bosing.", "Если хотите подписаться на интересные каналы вашего региона, нажмите «Разрешить».", "If you'd like to subscribe to interesting channels about your area, tap “Allow”.") }
    var offerYes: String { t("Ruxsat berish", "Разрешить", "Allow") }
    var offerNo: String { t("Yoʻq", "Нет", "No") }
    var cancel: String { t("Bekor qilish", "Отмена", "Cancel") }
    var back: String { t("Orqaga", "Назад", "Back") }
    var done: String { t("Tayyor", "Готово", "Done") }
    var saved: String { t("Hudud saqlandi", "Регион сохранён", "Area saved") }

    var settingsTitle: String { "Milliygram" }
    var myRegion: String { t("Hududim", "Мой регион", "My area") }
    var notChosen: String { t("Tanlanmagan", "Не выбран", "Not chosen") }
    var hideAds: String { t("Reklamani yashirish", "Скрывать рекламу", "Hide ads") }
    var hideAdsInfo: String { t("Kanallardagi homiylik xabarlari koʻrsatilmaydi.", "Спонсорские сообщения в каналах не показываются.", "Sponsored messages in channels are not shown.") }
    var aboutHeader: String { t("Ilova haqida", "О приложении", "About") }
    var privacy: String { t("Maxfiylik siyosati", "Политика конфиденциальности", "Privacy policy") }
    var website: String { t("Rasmiy sayt", "Официальный сайт", "Official website") }
    var aboutText: String { t("Milliygram — Telegram API asosidagi norasmiy mustaqil mijoz. Hudud tanlovi anonim statistikada (qurilma tasodifiy ID) ishlatiladi; telefon raqami va ism yuborilmaydi.", "Milliygram — неофициальный независимый клиент на основе Telegram API. Выбранный регион используется в анонимной статистике (случайный ID устройства); номер телефона и имя не отправляются.", "Milliygram is an unofficial independent client built on the Telegram API. Your chosen area is used in anonymous statistics (a random device ID); your phone number and name are never sent.") }
}
