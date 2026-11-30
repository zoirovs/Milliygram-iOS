import Foundation
import UIKit
import AccountContext

/// Hudud tanlash: pastdan chiqadigan oyna (orqa fon xiralashadi).
/// Viloyat → tuman → mahalla → «Ruxsat berish» / «Yoʻq».
final class MilliyRegionSheet: NSObject, UIAdaptivePresentationControllerDelegate {
    private static var current: MilliyRegionSheet?

    let context: AccountContext
    let strings: MilliyStrings
    let onClose: () -> Void
    weak var nav: UINavigationController?

    var districtCode = ""
    var districtName = ""
    var mahalla: String?

    private init(context: AccountContext, onClose: @escaping () -> Void) {
        self.context = context
        self.strings = Milliy.strings(context)
        self.onClose = onClose
        super.init()
    }

    static func present(context: AccountContext, from controller: UIViewController, onClose: @escaping () -> Void = {}) {
        if current != nil {
            return
        }
        let sheet = MilliyRegionSheet(context: context, onClose: onClose)
        current = sheet
        let root = MilliyPlaceListController(sheet: sheet, step: .region)
        let nav = UINavigationController(rootViewController: root)
        nav.modalPresentationStyle = .pageSheet
        if let sp = nav.sheetPresentationController {
            sp.detents = [.medium(), .large()]
            sp.prefersGrabberVisible = true
            sp.preferredCornerRadius = 16
        }
        nav.presentationController?.delegate = sheet
        sheet.nav = nav
        controller.present(nav, animated: true)
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        self.finish()
    }

    private func finish() {
        if MilliyRegionSheet.current === self {
            MilliyRegionSheet.current = nil
            self.onClose()
        }
    }

    func pickRegion(_ region: MilliyRegion) {
        let list = MilliyPlaceListController(sheet: self, step: .district(region))
        self.nav?.pushViewController(list, animated: true)
    }

    func pickDistrict(_ region: MilliyRegion, _ district: MilliyDistrict) {
        self.districtCode = district.code
        self.districtName = region.name + ", " + district.name
        self.mahalla = nil
        if MilliyData.mahallas(district.code).isEmpty {
            self.showOffer()
        } else {
            self.nav?.pushViewController(MilliyPlaceListController(sheet: self, step: .mahalla(district.code)), animated: true)
        }
    }

    func pickMahalla(_ name: String?) {
        self.mahalla = name
        self.showOffer()
    }

    private func showOffer() {
        self.nav?.pushViewController(MilliyOfferController(sheet: self), animated: true)
    }

    func apply(join: Bool) {
        MilliyData.save(self.context, code: self.districtCode, name: self.districtName, mahalla: self.mahalla, join: join)
        MilliyStats.pingNow(self.context)
        self.nav?.dismiss(animated: true)
        self.finish()
    }
}

private enum MilliyPlaceStep {
    case region
    case district(MilliyRegion)
    case mahalla(String)
}

private final class MilliyPlaceListController: UITableViewController, UISearchResultsUpdating {
    private enum Row {
        case region(MilliyRegion)
        case district(MilliyRegion, MilliyDistrict)
        case mahalla(String)
        case skip
        case empty
    }

    private let sheet: MilliyRegionSheet
    private let step: MilliyPlaceStep
    private var rows: [Row] = []
    private let search = UISearchController(searchResultsController: nil)

    init(sheet: MilliyRegionSheet, step: MilliyPlaceStep) {
        self.sheet = sheet
        self.step = step
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let s = self.sheet.strings
        self.tableView.register(UITableViewCell.self, forCellReuseIdentifier: "c")
        self.tableView.keyboardDismissMode = .onDrag
        switch self.step {
        case .region:
            self.title = s.chooseRegion
            self.navigationItem.leftBarButtonItem = UIBarButtonItem(title: s.cancel, style: .plain, target: self, action: #selector(self.cancel))
            self.search.searchBar.placeholder = s.searchDistrict
        case let .district(region):
            self.title = s.chooseDistrict
            self.navigationItem.prompt = nil
            self.search.searchBar.placeholder = s.place(region.name)
        case .mahalla:
            self.title = s.chooseMahalla
            self.search.searchBar.placeholder = s.searchMahalla
        }
        self.search.obscuresBackgroundDuringPresentation = false
        self.search.searchResultsUpdater = self
        self.navigationItem.searchController = self.search
        self.navigationItem.hidesSearchBarWhenScrolling = false
        self.definesPresentationContext = true
        self.reload(query: "")
    }

    @objc private func cancel() {
        let presentationController = self.navigationController?.presentationController
        self.dismiss(animated: true)
        if let presentationController = presentationController {
            self.sheet.presentationControllerDidDismiss(presentationController)
        }
    }

    func updateSearchResults(for searchController: UISearchController) {
        self.reload(query: searchController.searchBar.text ?? "")
    }

    private func reload(query: String) {
        let q = MilliyData.searchKey(query)
        var rows: [Row] = []
        switch self.step {
        case .region:
            if q.isEmpty {
                rows = MilliyData.regions.map { .region($0) }
            } else {
                for r in MilliyData.regions {
                    if MilliyData.searchKey(r.name).contains(q) {
                        rows.append(.region(r))
                    }
                }
                for r in MilliyData.regions {
                    for d in r.districts where MilliyData.searchKey(d.name).contains(q) {
                        rows.append(.district(r, d))
                    }
                }
            }
        case let .district(region):
            rows = region.districts.filter { q.isEmpty || MilliyData.searchKey($0.name).contains(q) }.map { .district(region, $0) }
        case let .mahalla(code):
            rows = MilliyData.mahallas(code).filter { q.isEmpty || MilliyData.searchKey($0).contains(q) }.map { .mahalla($0) }
            rows.append(.skip)
        }
        if rows.isEmpty {
            rows = [.empty]
        }
        self.rows = rows
        self.tableView.reloadData()
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.rows.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "c", for: indexPath)
        let s = self.sheet.strings
        var config = cell.defaultContentConfiguration()
        cell.accessoryType = .none
        cell.selectionStyle = .default
        switch self.rows[indexPath.row] {
        case let .region(r):
            config.text = s.place(r.name)
            cell.accessoryType = .disclosureIndicator
        case let .district(r, d):
            config.text = s.place(d.name)
            if case .region = self.step {
                config.secondaryText = s.place(r.name)
            }
            cell.accessoryType = .disclosureIndicator
        case let .mahalla(name):
            config.text = s.place(name)
        case .skip:
            config.text = s.mahallaSkip
            config.textProperties.color = .systemBlue
        case .empty:
            config.text = s.notFound
            config.textProperties.color = .secondaryLabel
            cell.selectionStyle = .none
        }
        cell.contentConfiguration = config
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        self.search.searchBar.resignFirstResponder()
        switch self.rows[indexPath.row] {
        case let .region(r):
            self.sheet.pickRegion(r)
        case let .district(r, d):
            self.sheet.pickDistrict(r, d)
        case let .mahalla(name):
            self.sheet.pickMahalla(name)
        case .skip:
            self.sheet.pickMahalla(nil)
        case .empty:
            break
        }
    }
}

/// So'nggi qadam: katta «Ruxsat berish» va kichik oddiy «Yoʻq».
private final class MilliyOfferController: UIViewController {
    private let sheet: MilliyRegionSheet

    init(sheet: MilliyRegionSheet) {
        self.sheet = sheet
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let s = self.sheet.strings
        self.view.backgroundColor = .systemGroupedBackground

        let icon = UIImageView(image: UIImage(systemName: "mappin.and.ellipse"))
        icon.tintColor = UIColor(red: 0.114, green: 0.514, blue: 0.745, alpha: 1.0)
        icon.contentMode = .scaleAspectFit
        icon.heightAnchor.constraint(equalToConstant: 64).isActive = true

        let title = UILabel()
        title.text = s.offerTitle
        title.font = .systemFont(ofSize: 22, weight: .bold)
        title.textAlignment = .center
        title.numberOfLines = 0

        let place = UILabel()
        var placeText = s.place(self.sheet.districtName)
        if let m = self.sheet.mahalla {
            placeText += "\n" + s.place(m)
        }
        place.text = placeText
        place.font = .systemFont(ofSize: 15)
        place.textColor = .secondaryLabel
        place.textAlignment = .center
        place.numberOfLines = 0

        let text = UILabel()
        text.text = s.offerText
        text.font = .systemFont(ofSize: 17)
        text.textAlignment = .center
        text.numberOfLines = 0

        var yesConfig = UIButton.Configuration.filled()
        yesConfig.title = s.offerYes
        yesConfig.cornerStyle = .large
        yesConfig.baseBackgroundColor = UIColor(red: 0.114, green: 0.514, blue: 0.745, alpha: 1.0)
        yesConfig.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { a in
            var a = a
            a.font = .systemFont(ofSize: 18, weight: .semibold)
            return a
        }
        let yes = UIButton(configuration: yesConfig, primaryAction: UIAction { [weak self] _ in
            self?.sheet.apply(join: true)
        })
        yes.heightAnchor.constraint(equalToConstant: 54).isActive = true

        var noConfig = UIButton.Configuration.plain()
        noConfig.title = s.offerNo
        noConfig.baseForegroundColor = .secondaryLabel
        let no = UIButton(configuration: noConfig, primaryAction: UIAction { [weak self] _ in
            self?.sheet.apply(join: false)
        })

        let stack = UIStackView(arrangedSubviews: [icon, title, place, text, yes, no])
        stack.axis = .vertical
        stack.spacing = 14
        stack.setCustomSpacing(28, after: text)
        stack.setCustomSpacing(6, after: yes)
        stack.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: self.view.layoutMarginsGuide.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: self.view.layoutMarginsGuide.trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.topAnchor, constant: 16)
        ])
    }
}
