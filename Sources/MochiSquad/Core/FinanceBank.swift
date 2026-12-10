import Foundation
import Security

/// The bank connection of the app "Finances": the user's own account through Enable Banking (PSD2, read only), and
/// statements from a CSV export (Revolut and the usual German bank formats) as the way without a connection.
///
/// Enable Banking's free mode is for one's own accounts: the user registers an application of their own at
/// enablebanking.com and gives Mochi its id and private key. The key lies in the macOS keychain only. Mochi has no
/// server: the bank sends the browser back to the registered address, which hands the code to the app
/// (mochisquad://bank?code=…), or the user pastes that address into the app.

// MARK: - Keychain

enum BankKeychain {
    /// One entry per app copy: a test copy never sees the key of the real app.
    private static var service: String { "dev.mochisquad.finance.enablebanking." + (Bundle.main.bundleIdentifier ?? "app") }

    static func save(_ value: String, account: String) -> Bool {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account]
        SecItemDelete(base as CFDictionary)
        var add = base
        add[kSecValueData as String] = Data(value.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
    }

    static func load(account: String) -> String? {
        if let value = read(service: service, account: account) { return value }
        // The first build kept the key under one name for every copy: move it to this copy's own entry.
        guard Bundle.main.bundleIdentifier == "dev.mochisquad.app", let old = read(service: legacyService, account: account) else { return nil }
        if save(old, account: account) {
            SecItemDelete([kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: legacyService, kSecAttrAccount as String: account] as CFDictionary)
        }
        return old
    }

    private static let legacyService = "dev.mochisquad.finance.enablebanking"

    private static func read(service: String, account: String) -> String? {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account,
                                    kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func remove(account: String) {
        SecItemDelete([kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account] as CFDictionary)
    }
}

// MARK: - Signing

enum BankKey {
    enum Problem: Error { case notAKey, unsupported }

    /// An RSA private key from PEM text: PKCS#1 ("RSA PRIVATE KEY") or PKCS#8 ("PRIVATE KEY", as the browser makes it).
    static func privateKey(pem: String) throws -> SecKey {
        let body = pem.components(separatedBy: .newlines).filter { !$0.hasPrefix("-----") }.joined()
        guard pem.contains("PRIVATE KEY"), var der = Data(base64Encoded: body) else { throw Problem.notAKey }
        if !pem.contains("RSA PRIVATE KEY") {
            guard let inner = pkcs1(fromPKCS8: der) else { throw Problem.unsupported }
            der = inner
        }
        let attributes: [String: Any] = [kSecAttrKeyType as String: kSecAttrKeyTypeRSA, kSecAttrKeyClass as String: kSecAttrKeyClassPrivate]
        var error: Unmanaged<CFError>?
        guard let key = SecKeyCreateWithData(der as CFData, attributes as CFDictionary, &error) else { throw Problem.notAKey }
        return key
    }

    /// PKCS#8 wraps the PKCS#1 key: SEQUENCE { INTEGER version, SEQUENCE algorithm, OCTET STRING key }.
    static func pkcs1(fromPKCS8 der: Data) -> Data? {
        let bytes = [UInt8](der)
        var index = 0
        func length() -> Int? {
            guard index < bytes.count else { return nil }
            let first = Int(bytes[index]); index += 1
            if first < 0x80 { return first }
            let count = first & 0x7F
            guard count <= 4, index + count <= bytes.count else { return nil }
            var value = 0
            for _ in 0..<count { value = value << 8 | Int(bytes[index]); index += 1 }
            return value
        }
        func element(_ tag: UInt8) -> Range<Int>? {
            guard index < bytes.count, bytes[index] == tag else { return nil }
            index += 1
            guard let size = length(), index + size <= bytes.count else { return nil }
            let range = index..<(index + size)
            return range
        }
        guard element(0x30) != nil else { return nil }                       // outer SEQUENCE: step inside
        guard let version = element(0x02) else { return nil }; index = version.upperBound
        guard let algorithm = element(0x30) else { return nil }; index = algorithm.upperBound
        guard let key = element(0x04) else { return nil }
        return Data(bytes[key])
    }

    /// The JWT Enable Banking wants: RS256, kid = application id, valid for at most a day.
    static func jwt(appID: String, key: SecKey, now: Date = Date(), lifetime: TimeInterval = 3600) throws -> String {
        func encode(_ object: [String: Any]) throws -> String {
            base64url(try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
        }
        let iat = Int(now.timeIntervalSince1970)
        let head = try encode(["typ": "JWT", "alg": "RS256", "kid": appID])
        let body = try encode(["iss": "enablebanking.com", "aud": "api.enablebanking.com", "iat": iat, "exp": iat + Int(min(lifetime, 86_000))])
        let input = Data((head + "." + body).utf8)
        var error: Unmanaged<CFError>?
        guard let signature = SecKeyCreateSignature(key, .rsaSignatureMessagePKCS1v15SHA256, input as CFData, &error) as Data? else { throw Problem.notAKey }
        return head + "." + body + "." + base64url(signature)
    }

    static func base64url(_ data: Data) -> String {
        data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
}

// MARK: - The connection

/// What the app remembers of the bank connections (no secrets: the key is in the keychain). Several banks can be
/// connected at once, each with its own consent; all of them go through the user's one Enable Banking application.
struct BankLink: Codable, Equatable {
    struct Account: Codable, Equatable, Identifiable {
        var uid: String
        var iban: String?
        var name: String?
        var currency: String?
        var balance: Cents?
        var id: String { uid }
    }

    /// One bank: its consent (session) and accounts.
    struct Connection: Codable, Equatable, Identifiable {
        var id = UUID()
        /// The bank as Enable Banking names it ("Revolut") and its country.
        var bank: String
        var country: String
        var session: String
        var accounts: [Account] = []
        /// Until when the bank's consent lasts; afterwards the user logs in once more.
        var validUntil: Date?
        var lastSync: Date?
        var lastError: String?

        var active: Bool { (validUntil ?? .distantFuture) > Date() }
        var expiresSoon: Bool { guard let validUntil else { return false }; return validUntil.timeIntervalSinceNow < 14 * 86_400 }
    }

    var appID = ""
    var connections: [Connection] = []
    /// The login in progress: its `state` (to check the answer belongs to it) and the bank it is for.
    var pendingState: String?
    var pendingBank: String?
    var pendingCountry: String?
    var lastError: String?

    var connected: Bool { connections.contains(where: \.active) }
    var expiresSoon: Bool { connections.contains(where: \.expiresSoon) }
    var lastSync: Date? { connections.compactMap(\.lastSync).max() }
    /// "Revolut" or "Revolut, ING" for the overview.
    var names: String { connections.map(\.bank).joined(separator: ", ") }

    /// Where the bank sends the browser back to; registered in the user's Enable Banking application.
    static let redirect = "https://mochi-squad.com/bank/"

    init() {}

    private enum Keys: String, CodingKey {
        case appID, connections, pendingState, pendingBank, pendingCountry, lastError
        // The first version kept one bank at the top level.
        case bank, country, session, accounts, validUntil, lastSync
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        appID = try c.decodeIfPresent(String.self, forKey: .appID) ?? ""
        connections = try c.decodeIfPresent([Connection].self, forKey: .connections) ?? []
        pendingState = try c.decodeIfPresent(String.self, forKey: .pendingState)
        pendingBank = try c.decodeIfPresent(String.self, forKey: .pendingBank)
        pendingCountry = try c.decodeIfPresent(String.self, forKey: .pendingCountry)
        lastError = try c.decodeIfPresent(String.self, forKey: .lastError)
        if connections.isEmpty, let session = try c.decodeIfPresent(String.self, forKey: .session) {
            connections = [Connection(bank: try c.decodeIfPresent(String.self, forKey: .bank) ?? "Bank",
                                      country: try c.decodeIfPresent(String.self, forKey: .country) ?? "DE", session: session,
                                      accounts: try c.decodeIfPresent([Account].self, forKey: .accounts) ?? [],
                                      validUntil: try c.decodeIfPresent(Date.self, forKey: .validUntil),
                                      lastSync: try c.decodeIfPresent(Date.self, forKey: .lastSync))]
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(appID, forKey: .appID)
        try c.encode(connections, forKey: .connections)
        try c.encodeIfPresent(pendingState, forKey: .pendingState)
        try c.encodeIfPresent(pendingBank, forKey: .pendingBank)
        try c.encodeIfPresent(pendingCountry, forKey: .pendingCountry)
        try c.encodeIfPresent(lastError, forKey: .lastError)
    }
}

/// A bank Enable Banking offers, for the picker.
struct BankInfo: Identifiable, Equatable {
    var name: String
    var country: String
    var logo: URL?
    var maxSeconds: Int?
    var id: String { country + "/" + name }
}

enum EnableBanking {
    static let base = URL(string: "https://api.enablebanking.com")!

    enum Failure: LocalizedError {
        case noKey, http(Int, String), answer
        var errorDescription: String? {
            switch self {
            case .noKey: return t("The application's key is missing or not readable.", "Der Schlüssel der Anwendung fehlt oder ist nicht lesbar.")
            case let .http(code, text): return "Enable Banking \(code): " + String(text.prefix(200))
            case .answer: return t("Enable Banking sent an answer Mochi could not read.", "Enable Banking hat eine Antwort geschickt, die Mochi nicht lesen konnte.")
            }
        }
    }

    static func call(_ path: String, method: String = "GET", body: [String: Any]? = nil, query: [URLQueryItem] = [], appID: String) async throws -> [String: Any] {
        guard let pem = BankKeychain.load(account: "key"), let key = try? BankKey.privateKey(pem: pem) else { throw Failure.noKey }
        var components = URLComponents(url: base.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty { components.queryItems = query }
        var request = URLRequest(url: components.url!)
        request.httpMethod = method
        request.timeoutInterval = 40
        request.setValue("Bearer " + (try BankKey.jwt(appID: appID, key: key)), forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw Failure.http(code, String(data: data, encoding: .utf8) ?? "") }
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw Failure.answer }
        return object
    }

    /// The banks of a country with their exact names and how long a consent may last (seconds).
    static func banks(country: String, appID: String) async throws -> [BankInfo] {
        let answer = try await call("aspsps", query: [.init(name: "country", value: country), .init(name: "psu_type", value: "personal")], appID: appID)
        return (answer["aspsps"] as? [[String: Any]] ?? []).compactMap { bank in
            guard let name = bank["name"] as? String else { return nil }
            return BankInfo(name: name, country: bank["country"] as? String ?? country,
                            logo: (bank["logo"] as? String).flatMap(URL.init(string:)), maxSeconds: bank["maximum_consent_validity"] as? Int)
        }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Starts a login at the bank; returns the address to open in the browser and the state to expect back.
    static func startLogin(bank: String, country: String, appID: String, days: Int) async throws -> (url: URL, state: String, validUntil: Date) {
        var seconds = days * 86_400
        if let max = try? await banks(country: country, appID: appID).first(where: { $0.name.lowercased() == bank.lowercased() })?.maxSeconds { seconds = min(seconds, max - 600) }
        let until = Date().addingTimeInterval(Double(seconds))
        let state = UUID().uuidString
        let answer = try await call("auth", method: "POST", body: [
            "access": ["valid_until": ISO8601DateFormatter().string(from: until), "balances": true, "transactions": true],
            "aspsp": ["name": bank, "country": country],
            "state": state, "redirect_url": BankLink.redirect, "psu_type": "personal",
        ], appID: appID)
        guard let text = answer["url"] as? String, let url = URL(string: text) else { throw Failure.answer }
        return (url, state, until)
    }

    /// Turns the code from the bank's redirect into a session with its accounts.
    static func finishLogin(code: String, appID: String) async throws -> (session: String, accounts: [BankLink.Account], validUntil: Date?) {
        let answer = try await call("sessions", method: "POST", body: ["code": code], appID: appID)
        guard let session = answer["session_id"] as? String else { throw Failure.answer }
        let accounts = (answer["accounts"] as? [[String: Any]] ?? []).compactMap { account -> BankLink.Account? in
            guard let uid = account["uid"] as? String else { return nil }
            return BankLink.Account(uid: uid, iban: (account["account_id"] as? [String: Any])?["iban"] as? String,
                                    name: account["name"] as? String, currency: account["currency"] as? String)
        }
        let until = ((answer["access"] as? [String: Any])?["valid_until"] as? String).flatMap { ISO8601DateFormatter.flexible($0) }
        return (session, accounts, until)
    }

    static func balance(account: String, appID: String) async throws -> Cents? {
        let answer = try await call("accounts/\(account)/balances", appID: appID)
        let balances = answer["balances"] as? [[String: Any]] ?? []
        let preferred = balances.first { ["CLAV", "ITAV", "ITBD", "CLBD", "XPCD"].contains($0["balance_type"] as? String ?? "") } ?? balances.first
        return ((preferred?["balance_amount"] as? [String: Any])?["amount"] as? String).flatMap(Money.cents)
    }

    /// Booked transactions since `from`, every page.
    static func transactions(account: String, from: Date, appID: String) async throws -> [BankTransaction] {
        var found = [BankTransaction](), key: String?
        let day = from.local()
        for _ in 0..<40 {
            var query = [URLQueryItem(name: "date_from", value: day)]
            if let key { query.append(.init(name: "continuation_key", value: key)) }
            let answer = try await call("accounts/\(account)/transactions", query: query, appID: appID)
            found += (answer["transactions"] as? [[String: Any]] ?? []).compactMap(BankTransaction.init(api:))
            key = answer["continuation_key"] as? String
            if key == nil { break }
        }
        return found
    }
}

extension ISO8601DateFormatter {
    static func flexible(_ text: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: text) { return date }
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: text) ?? JobApplicationStore.date(String(text.prefix(19)))
    }
}

// MARK: - Transactions from the bank or a CSV export

struct BankTransaction: Equatable {
    /// Stable per account: Enable Banking's entry_reference, or a hash of date, amount and text.
    var reference: String
    var date: Date
    /// Signed: money in is positive.
    var amount: Cents
    var currency: String
    var counterpart: String
    var text: String
    /// What the bank calls the kind (Revolut: TOPUP, EXCHANGE, TRANSFER, CARD_PAYMENT).
    var type: String?
    /// A statement row's reference as earlier versions made it (from the raw date cell), to recognise rows imported then.
    var legacyReference: String?

    init(reference: String, date: Date, amount: Cents, currency: String, counterpart: String, text: String, type: String? = nil) {
        self.reference = reference; self.date = date; self.amount = amount; self.currency = currency
        self.counterpart = counterpart; self.text = text; self.type = type
    }

    init?(api: [String: Any]) {
        guard (api["status"] as? String ?? "BOOK") == "BOOK",
              let money = api["transaction_amount"] as? [String: Any], let value = (money["amount"] as? String).flatMap(Money.cents),
              let dateText = (api["booking_date"] ?? api["value_date"] ?? api["transaction_date"]) as? String,
              let date = JobApplicationStore.date(dateText) else { return nil }
        let credit = (api["credit_debit_indicator"] as? String) == "CRDT"
        amount = credit ? abs(value) : -abs(value)
        currency = money["currency"] as? String ?? "EUR"
        self.date = date
        let party = (credit ? api["debtor"] : api["creditor"]) as? [String: Any]
        let remittance = (api["remittance_information"] as? [String] ?? []).joined(separator: " ")
        counterpart = (party?["name"] as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        text = remittance
        let fallback = [dateText, String(amount), counterpart, remittance].joined(separator: "|")
        reference = (api["entry_reference"] as? String) ?? (api["transaction_id"] as? String) ?? BankTransaction.hash(fallback)
    }

    static func hash(_ text: String) -> String {
        var value: UInt64 = 0xcbf29ce484222325
        for byte in text.utf8 { value = (value ^ UInt64(byte)) &* 0x100000001b3 }
        return String(value, radix: 16)
    }

    /// Own transfers that are neither income nor spending.
    var isInternal: Bool {
        let kind = (type ?? "").uppercased()
        let words = (counterpart + " " + text).lowercased()
        return ["TOPUP", "EXCHANGE"].contains(kind) || words.contains("savings vault") || words.contains("pocket") || words.contains("to eur")
            || words.contains("sparkonto") || words.hasPrefix("exchanged to") || words.contains("umbuchung")
    }

    var title: String {
        let name = counterpart.isEmpty ? text : counterpart
        let cleaned = name.replacingOccurrences(of: #"^(?i)(card payment|kartenzahlung|payment from|transfer (to|from))\s*:?\s*"#, with: "", options: .regularExpression)
        return String((cleaned.isEmpty ? name : cleaned).prefix(80)).trimmingCharacters(in: .whitespaces)
    }
}

/// Reads bank statement exports: Revolut ("Type,Product,Started Date,Completed Date,Description,Amount,Fee,Currency,State,Balance")
/// and the usual German formats (Buchungstag; Betrag; Empfänger/Auftraggeber; Verwendungszweck).
enum StatementCSV {
    static func parse(_ text: String) -> [BankTransaction] {
        var lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        // German banks put a few lines of account data above the table: start at the first line that looks like a header.
        if let header = lines.firstIndex(where: { line in let l = line.lowercased(); return (l.contains("datum") || l.contains("date") || l.contains("buchungstag")) && (l.contains("betrag") || l.contains("amount")) }) {
            lines = Array(lines[header...])
        }
        guard let first = lines.first else { return [] }
        let separator: Character = first.filter { $0 == ";" }.count > first.filter { $0 == "," }.count ? ";" : (first.contains("\t") ? "\t" : ",")
        let header = split(first, separator).map { $0.lowercased().trimmingCharacters(in: .whitespaces) }
        func column(_ names: [String]) -> Int? {
            for name in names { if let index = header.firstIndex(where: { $0 == name }) { return index } }
            for name in names { if let index = header.firstIndex(where: { $0.hasPrefix(name) }) { return index } }
            return nil
        }
        let date = column(["completed date", "buchungstag", "buchungsdatum", "date", "datum", "started date", "valuta", "wertstellung"])
        let amount = column(["amount", "betrag (€)", "betrag (eur)", "betrag", "umsatz"])
        let fee = column(["fee"])
        let currency = column(["currency", "währung", "waehrung"])
        let state = column(["state", "status"])
        let type = column(["type", "umsatzart", "buchungstext"])
        let name = column(["description", "zahlungsempfänger", "empfänger", "beguenstigter/zahlungspflichtiger", "begünstigter/zahlungspflichtiger", "name zahlungsbeteiligter", "auftraggeber", "name", "payee"])
        let purpose = column(["verwendungszweck", "reference", "purpose", "buchungstext"])
        guard let date, let amount else { return [] }
        // Equal rows in one file (two coffees for 3,50 € on one day) are two payments: each gets its own reference.
        var seen = [String: Int]()
        return lines.dropFirst().compactMap { line in
            let cells = split(line, separator)
            func cell(_ index: Int?) -> String { index.flatMap { $0 < cells.count ? cells[$0].trimmingCharacters(in: .whitespaces) : nil } ?? "" }
            if let state, !cell(state).isEmpty, !["completed", "gebucht", "booked"].contains(cell(state).lowercased()) { return nil }
            guard let when = JobApplicationStore.date(String(cell(date).prefix(19))) ?? JobApplicationStore.date(String(cell(date).prefix(10))),
                  var value = Money.cents(cell(amount)) else { return nil }
            // Earlier versions lost a minus behind the number ("84,00-") and their references carry that amount.
            let signFirst = cell(amount).first { $0.isNumber || $0 == "-" || $0 == "−" }
            var oldValue = value < 0 && signFirst != "-" && signFirst != "−" ? -value : value
            if let fee, let charge = Money.cents(cell(fee)) { value -= abs(charge); oldValue -= abs(charge) }
            let counterpart = cell(name), text = cell(purpose) == counterpart ? "" : cell(purpose)
            // The reference uses the date as read ("2024-01-15"), not the cell ("15.01.24"), plus which equal row this is.
            let base = [when.local(), String(value), counterpart, text].joined(separator: "|")
            let occurrence = (seen[base] ?? 0) + 1
            seen[base] = occurrence
            var item = BankTransaction(reference: BankTransaction.hash(occurrence == 1 ? base : base + "|#\(occurrence)"),
                                       date: when, amount: value, currency: cell(currency).isEmpty ? "EUR" : cell(currency).uppercased(),
                                       counterpart: counterpart, text: text, type: cell(type))
            // Earlier versions kept only the first of equal rows, under a reference made from the raw date cell.
            if occurrence == 1, !cell(amount).contains("(") {
                item.legacyReference = BankTransaction.hash([cell(date), String(oldValue), counterpart, text].joined(separator: "|"))
            }
            return item
        }
    }

    /// Splits one CSV line, honouring quotes.
    static func split(_ line: String, _ separator: Character) -> [String] {
        var cells = [String](), current = "", quoted = false
        var iterator = line.makeIterator()
        while let char = iterator.next() {
            if char == "\"" { quoted.toggle(); continue }
            if char == separator, !quoted { cells.append(current); current = ""; continue }
            current.append(char)
        }
        cells.append(current)
        return cells
    }
}

// MARK: - The store's side

extension FinanceStore {
    var bankFile: URL { folder.appendingPathComponent("bank.json") }

    /// Takes transactions in: new ones become bookings, known ones are left alone, and a booking that came from a
    /// receipt with the same amount within a few days is joined with its transaction instead of counted twice. A
    /// statement row and the bank connection's transaction for the same payment become one booking, in either order.
    @discardableResult
    func importTransactions(_ items: [BankTransaction], account: String, source: String) -> (new: Int, joined: Int) {
        var fresh = 0, joined = 0
        var all = entries
        let fromStatement = Self.isStatementAccount(account)
        // Bookings this import already stands for, so two equal payments never both land on one booking.
        var taken = Set<UUID>()
        for item in items where item.amount != 0 {
            let key = "bank-\(account)-\(item.reference)"
            if let index = all.firstIndex(where: { $0.key == key }) { taken.insert(all[index].id); continue }
            let kind: FinanceEntry.Kind = item.amount > 0 ? .income : .expense
            if let legacy = item.legacyReference.map({ "bank-\(account)-\($0)" }), let index = all.firstIndex(where: { $0.key == legacy }) {
                // Imported by an earlier version: the same row, from now on under its new key.
                all[index].key = key
                if all[index].kind != kind {
                    // Read as money in back then ("84,00-"): now the right way round.
                    all[index].kind = kind
                    if all[index].category.isIncome != (kind == .income) {
                        all[index].category = kind == .income ? .otherIncome : FinanceCategory.fromText(item.counterpart + " " + item.text)
                    }
                }
                taken.insert(all[index].id)
                continue
            }
            if let index = Self.otherSourceMatch(in: all, item: item, fromStatement: fromStatement, taken: taken) {
                taken.insert(all[index].id)
                // A statement row the bank connection already brought: nothing to add. A bank transaction a statement
                // already brought: the booking stays and goes on under the bank's key.
                if !fromStatement {
                    all[index].key = key
                    all[index].date = item.date
                    all[index].via = source
                }
                continue
            }
            if let index = Self.receiptMatch(in: all, amount: abs(item.amount), kind: kind, date: item.date) {
                all[index].key = key
                all[index].date = item.date
                all[index].via = source
                joined += 1
                continue
            }
            var entry = FinanceEntry(kind: kind, title: item.title.isEmpty ? t("Bank transaction", "Bankumsatz") : item.title,
                                     amount: abs(item.amount), date: item.date)
            entry.key = key
            entry.currency = item.currency
            entry.via = source
            if !item.text.isEmpty, item.text != entry.title { entry.note = String(item.text.prefix(300)) }
            let words = item.counterpart + " " + item.text
            entry.category = item.isInternal ? .transfer
                : kind == .income ? (words.lowercased().contains("gehalt") || words.lowercased().contains("salary") || words.lowercased().contains("lohn") ? .salary
                                     : words.lowercased().contains("erstattung") || words.lowercased().contains("refund") ? .refund : .otherIncome)
                : (Self.remembered(in: all, title: entry.title) ?? FinanceCategory.fromText(words))
            all.append(entry)
            fresh += 1
        }
        replaceEntries(all)
        return (fresh, joined)
    }

    /// A booking from a receipt (no bank key yet) with this amount and direction, within six days.
    nonisolated static func receiptMatch(in entries: [FinanceEntry], amount: Cents, kind: FinanceEntry.Kind, date: Date) -> Int? {
        entries.indices.filter { index in
            let e = entries[index]
            return e.document != nil && !(e.key ?? "").hasPrefix("bank-") && e.amount == amount && e.kind == kind && abs(e.date.timeIntervalSince(date)) <= 6 * 86_400
        }.min { abs(entries[$0].date.timeIntervalSince(date)) < abs(entries[$1].date.timeIntervalSince(date)) }
    }

    /// Statement exports (CSV) are imported under these accounts; everything else is the bank connection.
    nonisolated static func isStatementAccount(_ account: String) -> Bool { account == "csv" || account == "revolut-csv" }
    nonisolated static func isStatementKey(_ key: String) -> Bool { key.hasPrefix("bank-csv-") || key.hasPrefix("bank-revolut-csv-") }

    /// The same payment from the other way in: for a statement row, a booking the bank connection brought; for a bank
    /// transaction, a booking from a statement. Same currency, direction and amount, booked within a day of each other,
    /// and payee names that fit. Two transactions of the bank connection are never taken for one.
    nonisolated static func otherSourceMatch(in entries: [FinanceEntry], item: BankTransaction, fromStatement: Bool, taken: Set<UUID>,
                                             calendar: Calendar = .current) -> Int? {
        let kind: FinanceEntry.Kind = item.amount > 0 ? .income : .expense
        let day = calendar.startOfDay(for: item.date)
        return entries.indices.filter { index in
            let e = entries[index]
            guard let key = e.key, key.hasPrefix("bank-"), isStatementKey(key) != fromStatement, !taken.contains(e.id),
                  currencyCode(e.currency) == currencyCode(item.currency), e.kind == kind, e.amount == abs(item.amount) else { return false }
            let apart = calendar.dateComponents([.day], from: calendar.startOfDay(for: e.date), to: day).day ?? .max
            return abs(apart) <= 1 && samePayee(e.title, item.title)
        }.min { abs(entries[$0].date.timeIntervalSince(item.date)) < abs(entries[$1].date.timeIntervalSince(item.date)) }
    }

    /// Whether two payee names can be the same ("REWE Markt GmbH 1234" and "Rewe"); a missing name fits any.
    nonisolated static func samePayee(_ a: String, _ b: String) -> Bool {
        let filler: Set<String> = ["gmbh", "card", "payment", "kartenzahlung", "sepa", "lastschrift", "ueberweisung", "überweisung", "und", "and",
                                   "from", "von", "www", "com", "bank", "transaction", "bankumsatz"]
        func words(_ text: String) -> Set<String> {
            Set(text.lowercased().components(separatedBy: CharacterSet.letters.inverted).filter { $0.count >= 3 && !filler.contains($0) })
        }
        let x = words(a), y = words(b)
        if x.isEmpty || y.isEmpty { return true }
        if !x.isDisjoint(with: y) { return true }
        let joinedA = x.sorted().joined(), joinedB = y.sorted().joined()
        return x.contains { joinedB.contains($0) } || y.contains { joinedA.contains($0) }
    }

    /// A bank booking without a receipt that a new receipt belongs to.
    nonisolated static func bankMatch(in entries: [FinanceEntry], amount: Cents, kind: FinanceEntry.Kind, date: Date) -> Int? {
        entries.indices.filter { index in
            let e = entries[index]
            return e.document == nil && (e.key ?? "").hasPrefix("bank-") && e.amount == amount && e.kind == kind && abs(e.date.timeIntervalSince(date)) <= 6 * 86_400
        }.min { abs(entries[$0].date.timeIntervalSince(date)) < abs(entries[$1].date.timeIntervalSince(date)) }
    }

    /// The category the user (or Mochi) gave the same payee before: learned like Actual's payee rules.
    nonisolated static func remembered(in entries: [FinanceEntry], title: String) -> FinanceCategory? {
        let wanted = title.lowercased()
        return entries.last { $0.title.lowercased() == wanted && $0.category != .other && $0.category != .transfer }?.category
    }

    /// Reads a statement export (CSV) and takes its transactions in.
    func importStatement(_ file: URL) -> (new: Int, joined: Int)? {
        guard let data = AppPaths.readSmallFile(file, limit: 20_000_000, follow: true) else { return nil }
        let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) ?? ""
        let items = StatementCSV.parse(text)
        guard !items.isEmpty else { return nil }
        let account = file.lastPathComponent.lowercased().contains("revolut") || text.contains("Started Date") ? "revolut-csv" : "csv"
        return importTransactions(items, account: account, source: account == "revolut-csv" ? "Revolut" : "CSV")
    }
}

/// The live connections' state and work, for the page.
@MainActor final class BankConnection: ObservableObject {
    static let shared = BankConnection()

    @Published private(set) var link: BankLink
    @Published private(set) var busy = false
    /// The banks of the country picked in the page, from Enable Banking.
    @Published private(set) var catalog: [BankInfo] = []
    @Published private(set) var catalogCountry: String?
    private let store: FinanceStore

    init(store: FinanceStore? = nil) {
        let store = store ?? .shared
        self.store = store
        link = JSONFile.load(BankLink.self, from: store.bankFile) ?? BankLink()
    }

    /// Test copies can show the connected page with sample data (MOCHI_BANK_DEMO), without any key.
    var hasKey: Bool { BankKeychain.load(account: "key") != nil || (TestHook.enabled && ProcessInfo.processInfo.environment["MOCHI_BANK_DEMO"] != nil) }
    var ready: Bool { hasKey && !link.appID.isEmpty }

    private func save() { try? JSONFile.save(link, to: store.bankFile) }

    /// Keeps the application id and the private key (the key into the keychain). False if the key is not usable.
    func setUp(appID: String, pem: String) -> Bool {
        guard (try? BankKey.privateKey(pem: pem)) != nil, BankKeychain.save(pem, account: "key") else { return false }
        link.appID = appID.trimmingCharacters(in: .whitespacesAndNewlines)
        link.lastError = nil
        save()
        return true
    }

    /// Loads the banks of a country for the picker.
    func loadCatalog(country: String) async {
        guard ready, catalogCountry != country else { return }
        catalogCountry = country
        do {
            catalog = try await EnableBanking.banks(country: country, appID: link.appID)
            link.lastError = nil
        } catch {
            catalog = []
            catalogCountry = nil
            link.lastError = error.localizedDescription
        }
        save()
    }

    /// Opens the bank's login in the browser. `bank` is the exact name from the catalog, or a name to look up.
    func connect(bank: String, country: String, open: (URL) -> Void) async {
        busy = true; defer { busy = false }
        do {
            var name = bank, land = country
            if !catalog.contains(where: { $0.name == bank && $0.country == country }) {
                // A typed or remembered name: find it as Enable Banking lists it ("Revolut" may sit under another country).
                for place in [country] + ["DE", "LT", "IE", "GB"].filter({ $0 != country }) {
                    let banks = (try? await EnableBanking.banks(country: place, appID: link.appID)) ?? []
                    if let hit = banks.first(where: { $0.name.lowercased() == bank.lowercased() })
                        ?? banks.first(where: { $0.name.lowercased().contains(bank.lowercased()) }) {
                        name = hit.name; land = place
                        break
                    }
                }
            }
            let login = try await EnableBanking.startLogin(bank: name, country: land, appID: link.appID, days: 180)
            link.pendingState = login.state
            link.pendingBank = name
            link.pendingCountry = land
            link.lastError = nil
            save()
            open(login.url)
        } catch {
            link.lastError = error.localizedDescription; save()
        }
    }

    /// The bank's answer: mochisquad://bank?code=…&state=… or the pasted address of the redirect page.
    @discardableResult
    func finish(_ address: String) async -> Bool {
        guard let parts = URLComponents(string: address.trimmingCharacters(in: .whitespacesAndNewlines)) else { return false }
        let value = { (name: String) in parts.queryItems?.first { $0.name == name }?.value }
        if let problem = value("error") { link.lastError = value("error_description") ?? problem; save(); return false }
        guard let code = value("code"), let expected = link.pendingState, value("state") == expected else {
            link.lastError = t("This answer does not belong to the last login. Please connect again.", "Diese Antwort gehört nicht zum letzten Login. Bitte verbinde noch einmal.")
            save(); return false
        }
        busy = true
        do {
            let session = try await EnableBanking.finishLogin(code: code, appID: link.appID)
            let bank = link.pendingBank ?? "Bank", country = link.pendingCountry ?? "DE"
            var connection = BankLink.Connection(bank: bank, country: country, session: session.session, accounts: session.accounts,
                                                 validUntil: session.validUntil)
            // Logging in again at a bank renews it: the new consent takes the old one's place.
            if let index = link.connections.firstIndex(where: { $0.bank == bank && $0.country == country }) {
                connection.id = link.connections[index].id
                connection.lastSync = link.connections[index].lastSync
                let old = link.connections[index].session
                let appID = link.appID
                if old != connection.session { Task { _ = try? await EnableBanking.call("sessions/\(old)", method: "DELETE", appID: appID) } }
                link.connections[index] = connection
            } else {
                link.connections.append(connection)
            }
            link.pendingState = nil; link.pendingBank = nil; link.pendingCountry = nil
            link.lastError = nil
            save()
            busy = false
            await sync(connection.id, full: connection.lastSync == nil)
            return true
        } catch {
            busy = false
            link.lastError = error.localizedDescription; save(); return false
        }
    }

    /// Fetches what is new at every bank: the last 90 days the first time, afterwards from a few days before the
    /// last sync. Banks allow only a few unattended fetches a day, so automatic syncs keep six hours apart.
    func sync(full: Bool = false, automatic: Bool = false) async {
        for connection in link.connections where connection.active {
            if automatic, let last = connection.lastSync, Date().timeIntervalSince(last) < 6 * 3600 { continue }
            await sync(connection.id, full: full)
        }
    }

    func sync(_ id: UUID, full: Bool = false) async {
        guard !busy, let index = link.connections.firstIndex(where: { $0.id == id }), link.connections[index].active else { return }
        busy = true; defer { busy = false }
        let connection = link.connections[index]
        let from = full || connection.lastSync == nil ? Date().addingTimeInterval(-90 * 86_400) : (connection.lastSync ?? Date()).addingTimeInterval(-4 * 86_400)
        var accounts = connection.accounts
        do {
            for account in accounts.indices {
                let items = try await EnableBanking.transactions(account: accounts[account].uid, from: from, appID: link.appID)
                store.importTransactions(items, account: accounts[account].uid, source: connection.bank)
                accounts[account].balance = try? await EnableBanking.balance(account: accounts[account].uid, appID: link.appID)
            }
            guard let now = link.connections.firstIndex(where: { $0.id == id }) else { return }
            link.connections[now].accounts = accounts
            link.connections[now].lastSync = Date()
            link.connections[now].lastError = nil
        } catch {
            if let now = link.connections.firstIndex(where: { $0.id == id }) { link.connections[now].lastError = error.localizedDescription }
        }
        save()
    }

    /// Ends one bank's connection (its bookings stay).
    func disconnect(_ id: UUID) {
        guard let index = link.connections.firstIndex(where: { $0.id == id }) else { return }
        let session = link.connections[index].session, appID = link.appID
        Task { _ = try? await EnableBanking.call("sessions/\(session)", method: "DELETE", appID: appID) }
        link.connections.remove(at: index)
        save()
    }

    /// Ends every connection and forgets the application key.
    func forgetAll() {
        for connection in link.connections { disconnect(connection.id) }
        BankKeychain.remove(account: "key")
        link = BankLink()
        catalog = []; catalogCountry = nil
        save()
    }
}
