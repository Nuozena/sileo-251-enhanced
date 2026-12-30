//
//  String+Utilities.swift
//  Sileo
//
//  Created by CoolStar on 6/23/19.
//  Copyright © 2022 Sileo Team. All rights reserved.
//

import Foundation

extension String {

    func trimmingLeadingWhitespace() -> String {
        self.replacingOccurrences(of: "^\\s+", with: "", options: .regularExpression)
    }

    func drop(prefix: String) -> Substring {
        guard hasPrefix(prefix) else { return Substring(self) }
        return dropFirst(prefix.count)
    }

}

// MARK: - 2.5.7 多功能优化：统一偏好层
// 偏好键与 Korboy 2.5.7 保持一致，便于沿用原有配置；不含任何死源检测或作者源逻辑。
enum SileoEnhancedPrefs {
    static let defaults = UserDefaults.standard

    static func bool(_ key: String, fallback: Bool = false) -> Bool {
        guard defaults.object(forKey: key) != nil else { return fallback }
        return defaults.bool(forKey: key)
    }

    static func string(_ key: String, fallback: String = "") -> String {
        defaults.string(forKey: key) ?? fallback
    }

    static func set(_ value: Bool, _ key: String) {
        defaults.set(value, forKey: key)
    }

    static func set(_ value: String, _ key: String) {
        defaults.set(value, forKey: key)
    }

    static let translationChanged = Notification.Name("SileoTranslationChanged")
    static let ignoredKeywordsChanged = Notification.Name("IgnoredKeywordsChanged")
    static let architectureBrowsingChanged = Notification.Name("SileoArchitectureBrowsingModeChanged")
    static let installHistoryChanged = Notification.Name("SileoInstallHistoryChanged")
}

// MARK: - 2.5.7 描述翻译缓存
final class TranslationCache {
    static let shared = TranslationCache()

    private let lock = NSLock()
    private var entries: [String: String] = [:]
    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        fileURL = dir.appendingPathComponent("translation_cache.json")
        load()
    }

    var count: Int {
        lock.lock(); defer { lock.unlock() }
        return entries.count
    }

    func get(_ key: String) -> String? {
        lock.lock(); defer { lock.unlock() }
        return entries[key]
    }

    func set(_ value: String, for key: String) {
        lock.lock()
        entries[key] = value
        let snapshot = entries
        lock.unlock()
        persist(snapshot)
    }

    func clear() {
        lock.lock()
        entries.removeAll()
        lock.unlock()
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: String] else { return }
        entries = dict
    }

    private func persist(_ dict: [String: String]) {
        guard let data = try? JSONSerialization.data(withJSONObject: dict, options: []) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

// MARK: - 2.5.7 描述翻译管理器（MyMemory / Google / OpenAI / Gemini）
final class TranslationManager {
    static let shared = TranslationManager()

    enum Provider: String, CaseIterable {
        case mymemory
        case google
        case openai
        case gemini

        var displayName: String {
            switch self {
            case .mymemory: return "MyMemory"
            case .google: return "Google Translate"
            case .openai: return "OpenAI (GPT-4o-mini)"
            case .gemini: return "Gemini"
            }
        }

        var needsAPIKey: Bool { self != .mymemory }
    }

    static let defaultPrompt = "Translate the following text to {language}. This is from a jailbroken iOS package manager (like Cydia/Sileo). Use standard jailbreak/iOS community terminology: "
    static let geminiModels = ["gemini-2.5-flash", "gemini-2.5-flash-lite", "gemini-2.5-pro", "gemini-3-flash-preview", "gemini-3-pro-preview"]

    var enabled: Bool {
        get { SileoEnhancedPrefs.bool("TranslationEnabled") }
        set {
            SileoEnhancedPrefs.set(newValue, "TranslationEnabled")
            NotificationCenter.default.post(name: SileoEnhancedPrefs.translationChanged, object: nil)
        }
    }

    var provider: Provider {
        get { Provider(rawValue: SileoEnhancedPrefs.string("TranslationProvider", fallback: "mymemory")) ?? .mymemory }
        set { SileoEnhancedPrefs.set(newValue.rawValue, "TranslationProvider") }
    }

    var customPrompt: String {
        get { SileoEnhancedPrefs.string("TranslationCustomPrompt", fallback: TranslationManager.defaultPrompt) }
        set { SileoEnhancedPrefs.set(newValue, "TranslationCustomPrompt") }
    }

    var geminiModel: String {
        get { SileoEnhancedPrefs.string("TranslationGeminiModel", fallback: "gemini-2.5-flash") }
        set { SileoEnhancedPrefs.set(newValue, "TranslationGeminiModel") }
    }

    func apiKey(for provider: Provider) -> String {
        let key: String
        switch provider {
        case .google: key = "SileoTranslationGoogleKey"
        case .openai: key = "SileoTranslationOpenAIKey"
        case .gemini: key = "SileoTranslationGeminiKey"
        case .mymemory: key = "TranslationAPIKey"
        }
        return SileoEnhancedPrefs.string(key)
    }

    func setAPIKey(_ value: String, for provider: Provider) {
        let key: String
        switch provider {
        case .google: key = "SileoTranslationGoogleKey"
        case .openai: key = "SileoTranslationOpenAIKey"
        case .gemini: key = "SileoTranslationGeminiKey"
        case .mymemory: key = "TranslationAPIKey"
        }
        SileoEnhancedPrefs.set(value, key)
    }

    var targetLanguage: String {
        let lang = Locale.current.languageCode ?? "en"
        switch lang {
        case "zh": return "zh-CN"
        case "pt": return "pt-BR"
        default: return lang
        }
    }

    private var session: URLSession {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        return URLSession(configuration: config)
    }

    func cacheKey(text: String, provider: Provider, language: String) -> String {
        var hash: UInt64 = 14695981039346656037
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        return "\(provider.rawValue)|\(language)|\(String(format: "%016llx", hash))"
    }

    func cached(text: String) -> String? {
        TranslationCache.shared.get(cacheKey(text: text, provider: provider, language: targetLanguage))
    }

    func translate(_ text: String, completion: @escaping (String?) -> Void) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { completion(nil); return }
        let provider = self.provider
        let language = targetLanguage
        let key = cacheKey(text: trimmed, provider: provider, language: language)
        if let cached = TranslationCache.shared.get(key) {
            completion(cached)
            return
        }
        guard let request = makeRequest(text: trimmed, provider: provider, language: language) else {
            completion(nil)
            return
        }
        session.dataTask(with: request) { data, _, error in
            guard error == nil, let data = data,
                  let result = self.parseResponse(data: data, provider: provider),
                  !result.isEmpty else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            TranslationCache.shared.set(result, for: key)
            DispatchQueue.main.async { completion(result) }
        }.resume()
    }

    private func makeRequest(text: String, provider: Provider, language: String) -> URLRequest? {
        switch provider {
        case .mymemory:
            var components = URLComponents(string: "https://api.mymemory.translated.net/get")!
            components.queryItems = [
                URLQueryItem(name: "q", value: text),
                URLQueryItem(name: "langpair", value: "en|\(language)")
            ]
            guard let url = components.url else { return nil }
            return URLRequest(url: url)

        case .google:
            guard let url = URL(string: "https://translation.googleapis.com/language/translate/v2?key=\(apiKey(for: .google).addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") else { return nil }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let body: [String: Any] = ["q": text, "source": "en", "target": language, "format": "text"]
            request.httpBody = try? JSONSerialization.data(withJSONObject: body)
            return request

        case .openai:
            guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else { return nil }
            let prompt = customPrompt.replacingOccurrences(of: "{language}", with: language)
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(apiKey(for: .openai))", forHTTPHeaderField: "Authorization")
            let body: [String: Any] = [
                "model": "gpt-4o-mini",
                "messages": [
                    ["role": "system", "content": "You are a translator."],
                    ["role": "user", "content": prompt + text]
                ],
                "temperature": 0.2
            ]
            request.httpBody = try? JSONSerialization.data(withJSONObject: body)
            return request

        case .gemini:
            let model = geminiModel
            guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey(for: .gemini).addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") else { return nil }
            let prompt = customPrompt.replacingOccurrences(of: "{language}", with: language)
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let body: [String: Any] = [
                "system_instruction": ["parts": [["text": "You are a translator."]]],
                "contents": [["parts": [["text": prompt + text]]]],
                "generationConfig": ["temperature": 0.2]
            ]
            request.httpBody = try? JSONSerialization.data(withJSONObject: body)
            return request
        }
    }

    private func parseResponse(data: Data, provider: Provider) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        switch provider {
        case .mymemory:
            guard let response = json["responseData"] as? [String: Any],
                  let translated = response["translatedText"] as? String else { return nil }
            return translated
                .replacingOccurrences(of: "&#39;", with: "'")
                .replacingOccurrences(of: "&quot;", with: "\"")
                .replacingOccurrences(of: "&amp;", with: "&")
        case .google:
            guard let dataObj = json["data"] as? [String: Any],
                  let translations = dataObj["translations"] as? [[String: Any]],
                  let first = translations.first,
                  let translated = first["translatedText"] as? String else { return nil }
            return translated
        case .openai:
            guard let choices = json["choices"] as? [[String: Any]],
                  let first = choices.first,
                  let message = first["message"] as? [String: Any],
                  let translated = message["content"] as? String else { return nil }
            return translated.trimmingCharacters(in: .whitespacesAndNewlines)
        case .gemini:
            guard let candidates = json["candidates"] as? [[String: Any]],
                  let first = candidates.first,
                  let content = first["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]],
                  let translated = parts.first?["text"] as? String else { return nil }
            return translated.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
}

