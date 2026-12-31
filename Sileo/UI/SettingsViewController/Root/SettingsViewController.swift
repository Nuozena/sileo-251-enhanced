//
//  SettingsViewController.swift
//  Sileo
//
//  Created by Skitty on 1/26/20.
//  Copyright © 2022 Sileo Team. All rights reserved.
//

import Alderis
import UIKit
import Evander

class SettingsViewController: BaseSettingsViewController, ThemeSelected {
    private var authenticatedProviders: [PaymentProvider] = Array()
    private var unauthenticatedProviders: [PaymentProvider] = Array()
    private var hasLoadedOnce: Bool = false
    private var observer: Any?
    public var themeExpanded = false
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    override init(style: UITableView.Style) {
        super.init(style: style)
    }
    
    deinit {
        guard let obs = observer else { return }
        NotificationCenter.default.removeObserver(obs)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        authenticatedProviders = Array()
        unauthenticatedProviders = Array()
        self.loadProviders()
        
        self.title = "Sileo"
        
        headerView = SettingsIconHeaderView()
        
        observer = NotificationCenter.default.addObserver(forName: NSNotification.Name(rawValue: PaymentProvider.listUpdateNotificationName),
                                                          object: nil,
                                                          queue: OperationQueue.main) { _ in
            self.loadProviders()
        }
        
        weak var weakSelf = self
        NotificationCenter.default.addObserver(weakSelf as Any,
                                               selector: #selector(updateSileoColors),
                                               name: SileoThemeManager.sileoChangedThemeNotification,
                                               object: nil)
    }
    
    override func updateSileoColors() {
        super.updateSileoColors()
        tableView.reloadData()
    }

    func loadProviders() {
        PaymentManager.shared.getAllPaymentProviders { providers in
            self.hasLoadedOnce = true
            
            self.authenticatedProviders = Array()
            self.unauthenticatedProviders = Array()

            for provider in providers {
                if provider.isAuthenticated {
                    self.authenticatedProviders.append(provider)
                } else {
                    self.unauthenticatedProviders.append(provider)
                }
            }
            
            DispatchQueue.main.async {
                self.tableView.reloadSections(IndexSet(integersIn: 0...0), with: UITableView.RowAnimation.automatic)
            }
        }
    }
}

extension SettingsViewController { // UITableViewDataSource
    override func numberOfSections(in tableView: UITableView) -> Int {
        4
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0: // Payment Providers section
            return authenticatedProviders.count + unauthenticatedProviders.count + (hasLoadedOnce ? 0 : 1)
        case 1: // Themes
            return 6
        case 2:
            return 17
        case 3: // About section
            return 5
        default:
            return 0
        }
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch indexPath.section {
        case 0: // Payment Providers section
            if indexPath.row < authenticatedProviders.count {
                // Authenticated Provider
                let style = UITableViewCell.CellStyle.subtitle
                let id = "PaymentProviderCellIdentifier"
                let cellClass = PaymentProviderTableViewCell.self
                let cell = self.reusableCell(withStyle: style, reuseIdentifier: id, cellClass: cellClass) as? PaymentProviderTableViewCell
                cell?.isAuthenticated = true
                cell?.provider = authenticatedProviders[indexPath.row]
                return cell ?? UITableViewCell()
            } else if indexPath.row - authenticatedProviders.count < unauthenticatedProviders.count {
                // Unauthenticated Provider
                let style = UITableViewCell.CellStyle.subtitle
                let id = "PaymentProviderCellIdentifier"
                let cellClass = PaymentProviderTableViewCell.self
                let cell = self.reusableCell(withStyle: style, reuseIdentifier: id, cellClass: cellClass) as? PaymentProviderTableViewCell
                cell?.provider = unauthenticatedProviders[indexPath.row - authenticatedProviders.count]
                return cell ?? UITableViewCell()
            } else if !hasLoadedOnce && (indexPath.row - authenticatedProviders.count - unauthenticatedProviders.count) == 0 {
                let style = UITableViewCell.CellStyle.subtitle
                let id = "LoadingCellIdentifier"
                let cellClass = SettingsLoadingTableViewCell.self
                return self.reusableCell(withStyle: style, reuseIdentifier: id, cellClass: cellClass)
            }
            return UITableViewCell()
        case 1: // Translation Credit Section OR Settings section
            switch indexPath.row {
            case 0:
                let cell = ThemePickerCell(style: .default, reuseIdentifier: "SettingsCellIdentifier")
                cell.values = SileoThemeManager.shared.themeList.map({ $0.name })
                cell.pickerView.selectRow(cell.values.firstIndex(of: SileoThemeManager.shared.currentTheme.name) ?? 0, inComponent: 0, animated: false)
                cell.callback = self
                cell.title.text = String(localizationKey: "Theme")
                cell.subtitle.text = cell.values[cell.pickerView.selectedRow(inComponent: 0)]
                cell.backgroundColor = .clear
                cell.title.textColor = .tintColor
                cell.subtitle.textColor = .tintColor
                cell.pickerView.textColor = .sileoLabel
                return cell
            case 1:
                let cell = SettingsColorTableViewCell()
                cell.textLabel?.text = String(localizationKey: "Tint_Color")
                return cell
            case 2:
                let cell = self.reusableCell(withStyle: .default, reuseIdentifier: "ResetTintCellIdentifier")
                cell.textLabel?.text = String(localizationKey: "Reset_Tint_Color")
                return cell
            case 3:
                let cell = self.reusableCell(withStyle: .default, reuseIdentifier: "AltIconCell")
                cell.textLabel?.text = String(localizationKey: "Alternate_Icon_Title")
                cell.accessoryType = .disclosureIndicator
                return cell
            case 4:
                let cell = self.reusableCell(withStyle: .default, reuseIdentifier: "CreateTheme")
                cell.textLabel?.text = String(localizationKey: "Manage_Themes")
                cell.accessoryType = .disclosureIndicator
                return cell
            case 5:
                let cell = self.reusableCell(withStyle: .default, reuseIdentifier: "ContrastCheckerCell")
                cell.textLabel?.text = "Contrast Checker"
                cell.accessoryType = .disclosureIndicator
                return cell
            default:
                fatalError("You done goofed")
            }
        case 2:
            // 2.5.7 多功能优化入口
            if indexPath.row >= 11 {
                let cell = self.reusableCell(withStyle: .default, reuseIdentifier: "EnhancedFeatureCell")
                switch indexPath.row {
                case 11: cell.textLabel?.text = String(localizationKey: "Translate_Descriptions")
                case 12: cell.textLabel?.text = String(localizationKey: "Ignored_Keywords")
                case 13: cell.textLabel?.text = "Install History"
                case 14: cell.textLabel?.text = String(localizationKey: "New_Tab")
                case 15: cell.textLabel?.text = "Cross-Architecture Browsing"
                default: cell.textLabel?.text = "Contrast Checker"
                }
                cell.accessoryType = .disclosureIndicator
                return cell
            }
            let cell = SettingsSwitchTableViewCell()
            switch indexPath.row {
            case 0:
                cell.amyPogLabel.text = String(localizationKey: "Swipe_Actions")
                cell.fallback = true
                cell.defaultKey = "SwipeActions"
            case 1:
                cell.amyPogLabel.text = String(localizationKey: "Show_Provisional")
                cell.fallback = true
                cell.defaultKey = "ShowProvisional"
            case 2:
                cell.amyPogLabel.text = String(localizationKey: "iCloud_Profile")
                cell.fallback = true
                cell.defaultKey = "iCloudProfile"
            case 3:
                cell.amyPogLabel.text = String(localizationKey: "Show_Ignored_Updates")
                cell.fallback = true
                cell.defaultKey = "ShowIgnoredUpdates"
            case 4:
                cell.amyPogLabel.text = String(localizationKey: "Auto_Refresh_Sources")
                cell.fallback = true
                cell.defaultKey = "AutoRefreshSources"
            case 5:
                cell.amyPogLabel.text = String(localizationKey: "Auto_Complete_Queue")
                cell.defaultKey = "AutoComplete"
            case 6:
                cell.amyPogLabel.text = String(localizationKey: "Show_Search_History")
                cell.defaultKey = "ShowSearchHistory"
                cell.fallback = true
            case 7:
                cell.amyPogLabel.text = String(localizationKey: "Auto_Show_Queue")
                cell.fallback = true
                cell.defaultKey = "UpgradeAllAutoQueue"
            case 8:
                cell.amyPogLabel.text = String(localizationKey: "Always_Show_Install_Log")
                cell.defaultKey = "AlwaysShowLog"
            case 9:
                cell.amyPogLabel.text = String(localizationKey: "Auto_Confirm_Upgrade_All_Shortcut")
                cell.defaultKey = "AutoConfirmUpgradeAllShortcut"
            case 10:
                cell.amyPogLabel.text = String(localizationKey: "Developer_Mode")
                cell.fallback = false
                cell.defaultKey = "DeveloperMode"
                cell.viewControllerForPresentation = self
            default:
                fatalError("You done goofed")
            }
            return cell
        case 3: // About section
            switch indexPath.row {
            case 0:
                let cell = self.reusableCell(withStyle: .value1, reuseIdentifier: "CacheSizeIdenitifer")
                cell.textLabel?.text = String(localizationKey: "Cache_Size")
                cell.detailTextLabel?.text = FileManager.default.sizeString(EvanderNetworking._cacheDirectory)
                return cell
            case 1:
                let cell: UITableViewCell = self.reusableCell(withStyle: UITableViewCell.CellStyle.default, reuseIdentifier: "LicenseCellIdentifier")
                cell.textLabel?.text = String(localizationKey: "Sileo_Team")
                cell.accessoryType = UITableViewCell.AccessoryType.disclosureIndicator
                return cell
            case 2:
                let cell: UITableViewCell = self.reusableCell(withStyle: UITableViewCell.CellStyle.default, reuseIdentifier: "LicenseCellIdentifier")
                cell.textLabel?.text = String(localizationKey: "Licenses_Page_Title")
                cell.accessoryType = UITableViewCell.AccessoryType.disclosureIndicator
                return cell
            case 3:
                let cell: UITableViewCell = self.reusableCell(withStyle: UITableViewCell.CellStyle.default, reuseIdentifier: "LicenseCellIdentifier")
                cell.textLabel?.text = String(localizationKey: "Language")
                cell.accessoryType = UITableViewCell.AccessoryType.disclosureIndicator
                return cell
            case 4:
                let cell = self.reusableCell(withStyle: .default, reuseIdentifier: "LicenseCellIdentifier")
                cell.textLabel?.text = String(localizationKey: "Canister_Policy")
                cell.accessoryType = .disclosureIndicator
                return cell
            default:
                fatalError("You done goofed")
            }
            
        default:
            return UITableViewCell()
        }
    }
        
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.row == 0 && indexPath.section == 1 {
            themeExpanded = !themeExpanded
            tableView.beginUpdates()
            tableView.endUpdates()
        }

        switch indexPath.section {
        case 0: // Payment Providers section
            if indexPath.row < authenticatedProviders.count {
                // Authenticated Provider
                let provider: PaymentProvider = authenticatedProviders[indexPath.row]
                let profileViewController: PaymentProfileViewController = PaymentProfileViewController(provider: provider)
                self.navigationController?.pushViewController(profileViewController, animated: true)
            } else if indexPath.row - authenticatedProviders.count < unauthenticatedProviders.count {
                // Unauthenticated Provider
                let provider: PaymentProvider = unauthenticatedProviders[indexPath.row - authenticatedProviders.count]
                PaymentAuthenticator.shared.authenticate(provider: provider, window: self.view.window) { error, _ in
                    if error != nil {
                        let title: String = String(localizationKey: "Provider_Auth_Fail.Title", type: .error)
                        self.present(PaymentError.alert(for: error, title: title), animated: true)
                    }
                }
            }
        case 1:
            switch indexPath.row {
            case 1: self.presentAlderis() // Tint color selector
            case 2: SileoThemeManager.shared.resetTintColor() // Tint color reset
            case 3:
#if targetEnvironment(macCatalyst)
                let errorVC = UIAlertController(title: "Not Supported", message: "Alternate Icons are currently not supported in macOS", preferredStyle: .alert)
                errorVC.addAction(UIAlertAction(title: "Ok", style: .cancel, handler: { _ in errorVC.dismiss(animated: true) }))
                self.present(errorVC, animated: true)
#else
                let altVC = AltIconTableViewController()
                self.navigationController?.pushViewController(altVC, animated: true)
#endif
            case 4:
                let menuSettingsVC = ThemesSectionViewController(style: .grouped)
                menuSettingsVC.settingsSender = self
                self.navigationController?.pushViewController(menuSettingsVC, animated: true)
            case 5:
                self.navigationController?.pushViewController(ContrastCheckerViewController(), animated: true)
            default: break
            }
        case 2:
            switch indexPath.row {
            case 11:
                self.navigationController?.pushViewController(TranslationSettingsViewController(style: .grouped), animated: true)
            case 12:
                self.navigationController?.pushViewController(IgnoredKeywordsViewController(style: .grouped), animated: true)
            case 13:
                self.navigationController?.pushViewController(InstallHistoryViewController(style: .plain), animated: true)
            case 14:
                self.navigationController?.pushViewController(NewTabHistoryViewController(style: .grouped), animated: true)
            case 15:
                self.navigationController?.pushViewController(ArchitectureSettingsViewController(style: .grouped), animated: true)
            default: break
            }
        case 3: // About section
            switch indexPath.row {
            case 0:
                self.cacheClear()
            case 1:
                let teamViewController: SileoTeamViewController = SileoTeamViewController()
                self.navigationController?.pushViewController(teamViewController, animated: true)
            case 2:
                let licensesViewController: LicensesTableViewController = LicensesTableViewController()
                self.navigationController?.pushViewController(licensesViewController, animated: true)
            case 3:
                let languageSelection = LanguageSelectionViewController(style: .grouped)
                self.navigationController?.pushViewController(languageSelection, animated: true)
            case 4:
                let vc = PrivacyViewController.viewController(privacyLink: canisterPrivacyPolicy)
                self.present(vc, animated: true)
            default: break
            }
        default:
            break
        }
        tableView.deselectRow(at: indexPath, animated: true)
    }
    
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 0: // Payment Providers section
            return String(localizationKey: "Settings_Payment_Provider_Heading")
        case 1:
            return String(localizationKey: "Theme_Settings")
        case 2: // Translation Credit Section OR Settings section
            return String(localizationKey: "Settings")
        case 3: // About section
            return String(localizationKey: "About")
        default:
            return nil
        }
    }
    
    private func cacheClear() {
        let alert = UIAlertController(title: String(localizationKey: "Clear_Cache"),
                                      message: String(format: String(localizationKey: "Clear_Cache_Message"), FileManager.default.sizeString(EvanderNetworking._cacheDirectory)),
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: String(localizationKey: "OK"), style: .destructive) { _ in
            EvanderNetworking.clearCache()
            self.tableView.reloadData()
        })
        alert.addAction(UIAlertAction(title: String(localizationKey: "Cancel"), style: .cancel))
        self.present(alert, animated: true)
    }
    
    private func presentAlderis() {
        if #available(iOS 14, *) {
            let colorPickerViewController = UIColorPickerViewController()
            colorPickerViewController.delegate = self
            colorPickerViewController.supportsAlpha = false
            colorPickerViewController.selectedColor = .tintColor
            self.present(colorPickerViewController, animated: true)
        } else {
            let colorPickerViewController = ColorPickerViewController()
            colorPickerViewController.delegate = self
            colorPickerViewController.configuration = ColorPickerConfiguration(color: .tintColor)
            if UIDevice.current.userInterfaceIdiom == .pad {
                if #available(iOS 13, *) {
                    colorPickerViewController.popoverPresentationController?.sourceView = self.navigationController?.view
                }
            }
            colorPickerViewController.modalPresentationStyle = .overFullScreen
            self.parent?.present(colorPickerViewController, animated: true, completion: nil)
        }
        
    }
    
    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if indexPath.row == 0 && indexPath.section == 1 {
            return !themeExpanded ? 44 : 160
        }
        
        let auth = authenticatedProviders.count
        let unauth = unauthenticatedProviders.count
        if indexPath.section == 0 && (indexPath.row < auth || indexPath.row - auth < unauth) {
            return 54
        }
        return super.tableView(tableView, heightForRowAt: indexPath)
    }
    
    func themeSelected(_ index: Int) {
        SileoThemeManager.shared.activate(theme: SileoThemeManager.shared.themeList[index])
    }

}

extension SettingsViewController: ColorPickerDelegate {
    func colorPicker(_ colorPicker: ColorPickerViewController, didSelect color: UIColor) {
        SileoThemeManager.shared.setTintColor(color)
    }
}

@available(iOS 14.0, *)
extension SettingsViewController: UIColorPickerViewControllerDelegate {

    func colorPickerViewControllerDidFinish(_ viewController: UIColorPickerViewController) {
        SileoThemeManager.shared.setTintColor(viewController.selectedColor)
    }
    
}

// MARK: - 2.5.7 多功能优化：纯代码通用设置列表基类
class EnhancedListViewController: UITableViewController {
    struct Row {
        enum Kind {
            case info
            case toggle(Bool)
            case action
            case input(String)
        }
        let title: String
        let detail: String
        let kind: Kind
        let onChange: ((Bool) -> Void)?
        let onTap: (() -> Void)?
        let onInput: ((String) -> Void)?

        init(title: String, detail: String = "", kind: Kind = .info,
             onChange: ((Bool) -> Void)? = nil,
             onTap: (() -> Void)? = nil,
             onInput: ((String) -> Void)? = nil) {
            self.title = title
            self.detail = detail
            self.kind = kind
            self.onChange = onChange
            self.onTap = onTap
            self.onInput = onInput
        }
    }

    private(set) var sections: [[Row]] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.cellLayoutMarginsFollowReadableWidth = true
        rebuild()
    }

    func buildSections() -> [[Row]] { [] }

    func rebuild() {
        sections = buildSections()
        tableView.reloadData()
    }

    override func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard sections.indices.contains(section) else { return 0 }
        return sections[section].count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        nil
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        nil
    }

    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        let row = sections[indexPath.section][indexPath.row]
        switch row.kind {
        case .info, .action: return row.detail.isEmpty ? 46 : 64
        default: return 52
        }
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let row = sections[indexPath.section][indexPath.row]
        let cell = UITableViewCell(style: row.detail.isEmpty ? .default : .subtitle, reuseIdentifier: nil)
        cell.textLabel?.text = String(localizationKey: row.title)
        cell.detailTextLabel?.text = row.detail.isEmpty ? nil : String(localizationKey: row.detail)
        cell.detailTextLabel?.numberOfLines = 0
        cell.selectionStyle = .none
        switch row.kind {
        case .info:
            cell.accessoryType = .none
        case .action:
            cell.accessoryType = .disclosureIndicator
            cell.selectionStyle = .default
        case .toggle(let value):
            let sw = UISwitch()
            sw.isOn = value
            sw.onTintColor = .tintColor
            sw.tag = indexPath.section * 1000 + indexPath.row
            sw.addTarget(self, action: #selector(switchChanged(_:)), for: .valueChanged)
            cell.accessoryView = sw
        case .input(let value):
            let field = UITextField(frame: CGRect(x: 0, y: 0, width: 180, height: 32))
            field.text = value
            field.placeholder = "API Key"
            field.isSecureTextEntry = true
            field.autocapitalizationType = .none
            field.autocorrectionType = .no
            field.borderStyle = .roundedRect
            field.tag = indexPath.section * 1000 + indexPath.row
            field.addTarget(self, action: #selector(inputChanged(_:)), for: .editingChanged)
            cell.accessoryView = field
            cell.selectionStyle = .none
        }
        return cell
    }

    @objc private func switchChanged(_ sender: UISwitch) {
        let section = sender.tag / 1000
        let rowIndex = sender.tag % 1000
        guard sections.indices.contains(section), sections[section].indices.contains(rowIndex) else { return }
        sections[section][rowIndex].onChange?(sender.isOn)
        rebuild()
    }

    @objc private func inputChanged(_ sender: UITextField) {
        let section = sender.tag / 1000
        let rowIndex = sender.tag % 1000
        guard sections.indices.contains(section), sections[section].indices.contains(rowIndex) else { return }
        sections[section][rowIndex].onInput?(sender.text ?? "")
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let row = sections[indexPath.section][indexPath.row]
        if case .action = row.kind {
            row.onTap?()
        }
    }
}

// MARK: - 2.5.7 描述翻译设置
final class TranslationSettingsViewController: EnhancedListViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Translate_Descriptions"
    }

    override func buildSections() -> [[Row]] {
        let m = TranslationManager.shared
        let provider = m.provider
        var sections: [[Row]] = []

        sections.append([
            Row(title: "Translation_Enabled", detail: "Translation_Header_Subtitle",
                kind: .toggle(m.enabled), onChange: { value in m.enabled = value })
        ])

        var providerRows: [Row] = []
        for item in TranslationManager.Provider.allCases {
            let selected = item == provider
            providerRows.append(Row(title: item.displayName,
                                    detail: selected ? "On" : "",
                                    kind: .action,
                                    onTap: { [weak self] in
                                        m.provider = item
                                        self?.rebuild()
                                    }))
        }
        sections.append(providerRows)

        var providerSection: [Row] = []
        switch provider {
        case .mymemory:
            providerSection.append(Row(title: "Translation_Free", detail: "Translation_MyMemory_Footer", kind: .info))
        case .google:
            providerSection.append(Row(title: "Translation_API_Key", detail: "Translation_Google_Footer",
                                       kind: .input(m.apiKey(for: .google)),
                                       onInput: { m.setAPIKey($0, for: .google) }))
        case .openai:
            providerSection.append(Row(title: "Translation_API_Key", detail: "Translation_OpenAI_Footer",
                                       kind: .input(m.apiKey(for: .openai)),
                                       onInput: { m.setAPIKey($0, for: .openai) }))
        case .gemini:
            providerSection.append(Row(title: "Translation_API_Key", detail: "Translation_Gemini_Footer",
                                       kind: .input(m.apiKey(for: .gemini)),
                                       onInput: { m.setAPIKey($0, for: .gemini) }))
            var modelRows: [Row] = []
            for model in TranslationManager.geminiModels {
                modelRows.append(Row(title: model, detail: model == m.geminiModel ? "On" : "", kind: .action, onTap: { [weak self] in
                    m.geminiModel = model
                    self?.rebuild()
                }))
            }
            sections.append(modelRows)
        }
        sections.append(providerSection)

        let cacheCount = "\(TranslationCache.shared.count)"
        sections.append([
            Row(title: String(format: String(localizationKey: "Clear_Translation_Cache_With_Count"), cacheCount),
                detail: "Clear_Translation_Cache_Message", kind: .action, onTap: { [weak self] in
                    TranslationCache.shared.clear()
                    self?.rebuild()
                }),
            Row(title: "Translation_Custom_Prompt", detail: "Translation_Custom_Prompt_Footer",
                kind: .action, onTap: { [weak self] in
                    let alert = UIAlertController(title: "Translation_Custom_Prompt",
                                                  message: "Translation_Custom_Prompt_Footer", preferredStyle: .alert)
                    alert.addTextField { field in
                        field.text = m.customPrompt
                        field.autocapitalizationType = .none
                    }
                    alert.addAction(UIAlertAction(title: "Translation_Reset_Prompt", style: .default) { _ in
                        m.customPrompt = TranslationManager.defaultPrompt
                        self?.rebuild()
                    })
                    alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
                    alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                        if let text = alert.textFields?.first?.text { m.customPrompt = text }
                        self?.rebuild()
                    })
                    self?.present(alert, animated: true)
                })
        ])
        return sections
    }
}

// MARK: - 2.5.7 忽略关键词过滤
final class IgnoredKeywordsViewController: EnhancedListViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Ignored_Keywords"
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(addKeyword))
    }

    override func buildSections() -> [[Row]] {
        let m = IgnoredKeywordsManager.shared
        var sections: [[Row]] = [[
            Row(title: "Enable_Filter", detail: "Ignored_Keywords_Description",
                kind: .toggle(m.enabled), onChange: { m.enabled = $0 }),
            Row(title: "Include_Description", kind: .toggle(m.includeDescription), onChange: { m.includeDescription = $0 })
        ]]
        var keywordRows: [Row] = []
        for keyword in m.keywords {
            keywordRows.append(Row(title: keyword, kind: .action, onTap: { [weak self] in
                self?.editKeyword(keyword)
            }))
        }
        sections.append(keywordRows.isEmpty ? [Row(title: "No_Keywords", detail: "Ignored_Keywords_Description", kind: .info)] : keywordRows)
        if !m.keywords.isEmpty {
            sections.append([Row(title: "Delete_All_Keywords", kind: .action, onTap: { [weak self] in
                let alert = UIAlertController(title: "Delete_All_Keywords", message: "Delete_All_Keywords_Confirm", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
                alert.addAction(UIAlertAction(title: "Delete_All", style: .destructive) { _ in
                    m.clear()
                    self?.rebuild()
                })
                self?.present(alert, animated: true)
            })])
        }
        return sections
    }

    @objc private func addKeyword() {
        let alert = UIAlertController(title: "Add_Ignored_Keyword", message: nil, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Keyword" }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Add", style: .default) { [weak self] _ in
            guard let text = alert.textFields?.first?.text else { return }
            IgnoredKeywordsManager.shared.add(text)
            self?.rebuild()
        })
        present(alert, animated: true)
    }

    private func editKeyword(_ keyword: String) {
        let alert = UIAlertController(title: "Edit_Keyword", message: keyword, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            guard let index = IgnoredKeywordsManager.shared.keywords.firstIndex(of: keyword) else { return }
            IgnoredKeywordsManager.shared.remove(at: index)
            self?.rebuild()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if UIDevice.current.userInterfaceIdiom == .pad {
            alert.popoverPresentationController?.sourceView = tableView
        }
        present(alert, animated: true)
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, indexPath.section == 1 else { return }
        let keyword = sections[1][indexPath.row].title
        guard let index = IgnoredKeywordsManager.shared.keywords.firstIndex(of: keyword) else { return }
        IgnoredKeywordsManager.shared.remove(at: index)
        rebuild()
    }
}

// MARK: - 2.5.7 安装历史
final class InstallHistoryViewController: UITableViewController {
    private var entries: [InstallHistoryEntry] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Install History"
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Clear", style: .plain, target: self, action: #selector(clearHistory))
        reloadEntries()
        NotificationCenter.default.addObserver(self, selector: #selector(reloadEntries),
                                               name: SileoEnhancedPrefs.installHistoryChanged, object: nil)
    }

    @objc private func reloadEntries() {
        entries = InstallHistoryManager.shared.entries.reversed()
        tableView.reloadData()
    }

    @objc private func clearHistory() {
        let alert = UIAlertController(title: "Clear History", message: "This will remove all history entries. This cannot be undone.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Clear", style: .destructive) { _ in
            InstallHistoryManager.shared.clear()
        })
        present(alert, animated: true)
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        entries.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        let entry = entries[indexPath.row]
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        cell.textLabel?.text = "\(entry.operation == "remove" ? "−" : "+") \(entry.name) (\(entry.version))"
        cell.detailTextLabel?.text = "\(formatter.string(from: entry.date)) • \(entry.id)\(entry.repo.isEmpty ? "" : " • \(entry.repo)")"
        cell.detailTextLabel?.numberOfLines = 0
        return cell
    }
}

// MARK: - 2.5.7 新标签页（最近新增 / 新源标记）
final class NewTabHistoryViewController: EnhancedListViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "New_Tab"
    }

    override func buildSections() -> [[Row]] {
        let source = InstallSourceManager.shared
        let recent = InstallHistoryManager.shared.recentPackageIDs()
        return [
            [
                Row(title: "New_Tab", detail: "Show New tab in tab bar (restart Sileo to apply)",
                    kind: .toggle(SileoEnhancedPrefs.bool("NewTabEnabled", fallback: true)),
                    onChange: { SileoEnhancedPrefs.set($0, "NewTabEnabled") }),
                Row(title: "Reset_New_Tab_History_On_Repo_Removal",
                    detail: "Reset_New_Tab_History_On_Repo_Removal_Subtitle",
                    kind: .toggle(source.resetOnRepoRemoval), onChange: { source.resetOnRepoRemoval = $0 }),
                Row(title: "Confirm_Reset_New_Tab_History_On_Repo_Removal",
                    detail: "Confirm_Reset_New_Tab_History_On_Repo_Removal_Subtitle",
                    kind: .toggle(source.confirmOnRepoRemoval), onChange: { source.confirmOnRepoRemoval = $0 })
            ],
            [
                Row(title: "New_Tab", detail: String(format: "Recently installed / updated packages: %d", recent.count), kind: .info)
            ]
        ]
    }
}

// MARK: - 2.5.7 跨架构浏览模式与徽章
final class ArchitectureSettingsViewController: EnhancedListViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Cross-Architecture Browsing"
    }

    override func buildSections() -> [[Row]] {
        let m = ArchitectureBrowsingManager.shared
        var modeRows: [Row] = []
        for mode in ArchitectureBrowsingMode.allCases {
            modeRows.append(Row(title: mode.displayName,
                                detail: mode == m.mode ? "On" : "",
                                kind: .action, onTap: { [weak self] in
                                    m.mode = mode
                                    PackageListManager.shared.installChange()
                                    self?.rebuild()
                                }))
        }
        return [
            modeRows,
            [
                Row(title: "Show_Dual_Arch_Badge", detail: "Show_Dual_Arch_Badge_Subtitle",
                    kind: .toggle(m.showDualArchBadge), onChange: { m.showDualArchBadge = $0 }),
                Row(title: "Show_Package_Count", detail: "Show_Package_Count_Subtitle",
                    kind: .toggle(m.showPackageCount), onChange: { m.showPackageCount = $0 }),
                Row(title: "Show_Source_Count", detail: "Show_Source_Count_Subtitle",
                    kind: .toggle(m.showSourceCount), onChange: { m.showSourceCount = $0 })
            ]
        ]
    }
}

// MARK: - 2.5.7 取色器与 WCAG 对比度检查
final class ContrastCheckerViewController: EnhancedListViewController, ColorPickerDelegate {
    private var selectedColor: UIColor = SileoThemeManager.shared.tintColor
    private var backgroundIsDark = UIColor.isDarkModeEnabled

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Contrast Checker"
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Contrast Checker", style: .plain, target: self, action: #selector(openPicker))
    }

    override func buildSections() -> [[Row]] {
        let bg: UIColor = backgroundIsDark ? UIColor(red: 28/255, green: 28/255, blue: 30/255, alpha: 1) : .white
        let ratio = selectedColor.contrastRatio(with: bg)
        let aa = ratio >= 4.5 ? "AA ✓" : "AA ✗"
        let aaa = ratio >= 7.0 ? "AAA ✓" : "AAA ✗"
        return [
            [
                Row(title: "Tint Color", detail: String(format: "Contrast ratio: %.2f:1", ratio), kind: .action, onTap: { [weak self] in self?.openPicker() }),
                Row(title: aa, detail: "Size 12 • Learn more about minimum (AA) and enhanced (AAA) contrast.", kind: .info),
                Row(title: aaa, detail: "Size 14 • Contrast ratios are a measure of how easily text and images can be read, especially by people with lower vision.", kind: .info)
            ],
            [
                Row(title: "Background", kind: .toggle(backgroundIsDark), onChange: { [weak self] in
                    self?.backgroundIsDark = $0
                })
            ],
            [
                Row(title: "Reset_Tint_Color", kind: .action, onTap: { [weak self] in
                    SileoThemeManager.shared.resetTintColor()
                    self?.selectedColor = SileoThemeManager.shared.tintColor
                    self?.rebuild()
                })
            ]
        ]
    }

    @objc private func openPicker() {
        if #available(iOS 14, *) {
            let picker = UIColorPickerViewController()
            picker.delegate = self
            picker.supportsAlpha = false
            picker.selectedColor = selectedColor
            present(picker, animated: true)
        } else {
            let picker = ColorPickerViewController()
            picker.delegate = self
            picker.configuration = ColorPickerConfiguration(color: selectedColor)
            picker.modalPresentationStyle = .overFullScreen
            present(picker, animated: true)
        }
    }

    func colorPicker(_ colorPicker: ColorPickerViewController, didSelect color: UIColor) {
        selectedColor = color
        SileoThemeManager.shared.setTintColor(color)
        rebuild()
    }
}

@available(iOS 14.0, *)
extension ContrastCheckerViewController: UIColorPickerViewControllerDelegate {
    func colorPickerViewControllerDidFinish(_ viewController: UIColorPickerViewController) {
        selectedColor = viewController.selectedColor
        SileoThemeManager.shared.setTintColor(selectedColor)
        rebuild()
    }
}

private extension UIColor {
    func contrastRatio(with other: UIColor) -> Double {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        if getRed(&r1, green: &g1, blue: &b1, alpha: &a1) != true {
            let c = cgColor.components ?? [0, 0, 0, 1]
            r1 = c.count > 2 ? c[0] : 0; g1 = c.count > 2 ? c[1] : 0; b1 = c.count > 2 ? c[2] : 0
        }
        if other.getRed(&r2, green: &g2, blue: &b2, alpha: &a2) != true {
            let c = other.cgColor.components ?? [1, 1, 1, 1]
            r2 = c.count > 2 ? c[0] : 1; g2 = c.count > 2 ? c[1] : 1; b2 = c.count > 2 ? c[2] : 1
        }
        func luminance(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> Double {
            func channel(_ c: CGFloat) -> Double {
                let v = Double(c)
                return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
        }
        let l1 = luminance(r1, g1, b1)
        let l2 = luminance(r2, g2, b2)
        let lighter = max(l1, l2)
        let darker = min(l1, l2)
        return (lighter + 0.05) / (darker + 0.05)
    }
}
