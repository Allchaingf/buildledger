//
//  AppSettings.swift
//  BuildLedger
//
//  App-wide preferences (theme, units, currency, notifications). Injected as an
//  EnvironmentObject and held as a @StateObject by the App so changing the theme
//  re-renders the whole app immediately. Every value is mirrored to UserDefaults.
//

import SwiftUI
import Combine

final class AppSettings: ObservableObject {

    // MARK: Keys
    private enum K {
        static let theme = "settings.theme"
        static let units = "settings.units"
        static let currency = "settings.currency"
        static let notifications = "settings.notifications"
        static let projectType = "settings.projectType"
        static let budgetMode = "settings.budgetMode"
        static let projectName = "settings.projectName"
    }

    private let defaults = UserDefaults.standard

    // MARK: Published, each persists on change

    @Published var theme: AppTheme {
        didSet { defaults.set(theme.rawValue, forKey: K.theme) }
    }
    @Published var units: UnitSystem {
        didSet { defaults.set(units.rawValue, forKey: K.units) }
    }
    @Published var currencyCode: String {
        didSet { defaults.set(currencyCode, forKey: K.currency) }
    }
    @Published var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: K.notifications) }
    }
    @Published var projectType: ProjectType {
        didSet { defaults.set(projectType.rawValue, forKey: K.projectType) }
    }
    @Published var budgetMode: BudgetMode {
        didSet { defaults.set(budgetMode.rawValue, forKey: K.budgetMode) }
    }
    @Published var projectName: String {
        didSet { defaults.set(projectName, forKey: K.projectName) }
    }

    init() {
        theme = AppTheme(rawValue: defaults.string(forKey: K.theme) ?? "") ?? .system
        units = UnitSystem(rawValue: defaults.string(forKey: K.units) ?? "") ?? .metric
        currencyCode = defaults.string(forKey: K.currency) ?? "USD"
        notificationsEnabled = defaults.object(forKey: K.notifications) as? Bool ?? false
        projectType = ProjectType(rawValue: defaults.string(forKey: K.projectType) ?? "") ?? .renovation
        budgetMode = BudgetMode(rawValue: defaults.string(forKey: K.budgetMode) ?? "") ?? .byRoom
        projectName = defaults.string(forKey: K.projectName) ?? "My Build"
    }

    // MARK: Currency formatting

    static let currencies = ["USD", "EUR", "GBP", "PLN", "CAD", "AUD", "UAH"]

    var currencySymbol: String {
        switch currencyCode {
        case "USD", "CAD", "AUD": return "$"
        case "EUR": return "€"
        case "GBP": return "£"
        case "PLN": return "zł"
        case "UAH": return "₴"
        default:    return currencyCode + " "
        }
    }

    func money(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = value.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 2
        let number = formatter.string(from: NSNumber(value: value)) ?? "0"
        if currencyCode == "PLN" { return "\(number) zł" }
        return "\(currencySymbol)\(number)"
    }
}
