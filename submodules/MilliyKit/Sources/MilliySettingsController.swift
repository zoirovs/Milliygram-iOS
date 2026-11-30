import Foundation
import UIKit
import AccountContext

/// Sozlamalar → Milliygram: hudud, reklamani yashirish, ilova haqida.
final class MilliySettingsController: UITableViewController {
    private let context: AccountContext
    private let strings: MilliyStrings

    init(context: AccountContext) {
        self.context = context
        self.strings = Milliy.strings(context)
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = self.strings.settingsTitle
        self.navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(self.close))
        self.tableView.register(UITableViewCell.self, forCellReuseIdentifier: "c")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.tableView.reloadData()
    }

    @objc private func close() {
        self.dismiss(animated: true)
    }

    override func numberOfSections(in tableView: UITableView) -> Int {
        return 3
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return section == 2 ? 2 : 1
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return section == 2 ? self.strings.aboutHeader : nil
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        switch section {
        case 1: return self.strings.hideAdsInfo
        case 2: return self.strings.aboutText
        default: return nil
        }
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
        let s = self.strings
        switch (indexPath.section, indexPath.row) {
        case (0, _):
            cell.textLabel?.text = s.myRegion
            var value = MilliyData.districtName(self.context).map { s.place($0) } ?? s.notChosen
            if let m = MilliyData.mahalla(self.context) {
                value += " · " + s.place(m)
            }
            cell.detailTextLabel?.text = value
            cell.detailTextLabel?.numberOfLines = 2
            cell.accessoryType = .disclosureIndicator
            cell.imageView?.image = UIImage(systemName: "mappin.circle.fill")
        case (1, _):
            cell.textLabel?.text = s.hideAds
            cell.imageView?.image = UIImage(systemName: "eye.slash.fill")
            let toggle = UISwitch()
            toggle.isOn = MilliyData.hideAds
            toggle.addAction(UIAction { action in
                MilliyData.hideAds = (action.sender as? UISwitch)?.isOn ?? true
            }, for: .valueChanged)
            cell.accessoryView = toggle
            cell.selectionStyle = .none
        case (2, 0):
            cell.textLabel?.text = s.privacy
            cell.imageView?.image = UIImage(systemName: "hand.raised.fill")
            cell.accessoryType = .disclosureIndicator
        default:
            cell.textLabel?.text = s.website
            cell.detailTextLabel?.text = "milliygram.cyberhimoya.uz"
            cell.imageView?.image = UIImage(systemName: "globe")
            cell.accessoryType = .disclosureIndicator
        }
        cell.imageView?.tintColor = UIColor(red: 0.114, green: 0.514, blue: 0.745, alpha: 1.0)
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch (indexPath.section, indexPath.row) {
        case (0, _):
            MilliyRegionSheet.present(context: self.context, from: self, onClose: { [weak self] in
                self?.tableView.reloadData()
            })
        case (2, 0):
            if let url = URL(string: "https://milliygram.cyberhimoya.uz/maxfiylik") {
                UIApplication.shared.open(url)
            }
        case (2, 1):
            if let url = URL(string: "https://milliygram.cyberhimoya.uz") {
                UIApplication.shared.open(url)
            }
        default:
            break
        }
    }
}
