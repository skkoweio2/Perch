import Foundation

enum PerchShortcutStore {
    private static let defaultsKey = "perch.appShortcuts"

    static func load() -> [String: KeyCombination] {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let raw = try? JSONDecoder().decode([String: KeyCombination].self, from: data)
        else {
            return [:]
        }
        return raw
    }

    static func save(_ shortcuts: [String: KeyCombination]) {
        guard let data = try? JSONEncoder().encode(shortcuts) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }
}
