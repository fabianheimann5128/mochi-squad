import Foundation
import Security
import Testing
@testable import MochiSquad

/// The app "Finance": money parsing, reading receipts on the Mac, statements, the bank join, Mochi's answers and the
/// bank key. Stores live in scratch folders; nothing reaches a bank.
@MainActor @Suite struct FinanceTests {
    private func scratch() throws -> URL {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("finance-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    private func day(_ text: String) -> Date { JobApplicationStore.date(text)! }

    @Test func amountsInEveryCommonWriting() {
        #expect(Money.cents("39,95") == 3995)
        #expect(Money.cents("39.95") == 3995)
        #expect(Money.cents("1.234,56 €") == 123_456)
        #expect(Money.cents("1,234.56") == 123_456)
        #expect(Money.cents("EUR 12") == 1200)
        #expect(Money.cents("-8.50") == -850)
        #expect(Money.cents("1.000") == 100_000, "a dot with three digits after it groups thousands")
        #expect(Money.cents("abc") == nil)
    }

    @Test func aReceiptIsReadOnTheMac() {
        let text = """
        Telekom Deutschland GmbH
        Landgrabenweg 151, 53227 Bonn
        Rechnung
        Rechnungsnummer: 4012-7781-22
        Rechnungsdatum: 03.11.2026
        MagentaZuhause L, monatlich
        Nettobetrag 33,57 €
        MwSt 19 % 6,38 €
        Rechnungsbetrag 39,95 €
        """
        let guess = ReceiptGuess.parse(text)
        #expect(guess.amount == 3995, "the total, not the net amount or the tax")
        #expect(guess.title == "Telekom Deutschland GmbH")
        #expect(guess.invoiceNumber == "4012-7781-22")
        #expect(guess.category == .phone)
        #expect(guess.interval == .monthly)
        #expect(Calendar.current.component(.day, from: guess.date!) == 3)
    }

    @Test func aRevolutStatementBecomesBookings() {
        let csv = """
        Type,Product,Started Date,Completed Date,Description,Amount,Fee,Currency,State,Balance
        CARD_PAYMENT,Current,2026-11-02 12:01:10,2026-11-03 09:00:00,Rewe,-23.40,0.00,EUR,COMPLETED,976.60
        TOPUP,Current,2026-11-01 08:00:00,2026-11-01 08:00:01,Top-Up by *1234,1000.00,0.00,EUR,COMPLETED,1000.00
        CARD_PAYMENT,Current,2026-11-04 10:00:00,,Netflix,-13.99,0.00,EUR,PENDING,
        """
        let items = StatementCSV.parse(csv)
        #expect(items.count == 2, "pending rows wait until they are booked")
        #expect(items.first?.amount == -2340)
        #expect(items.first?.counterpart == "Rewe")
        #expect(items.last?.isInternal == true, "a top-up is the user's own money, not income")
    }

    @Test func aGermanBankExportIsReadToo() {
        let csv = """
        Kontonummer;DE00 1234
        ;
        Buchungstag;Valuta;Auftraggeber/Empfänger;Verwendungszweck;Betrag (€)
        05.11.2026;05.11.2026;Stadtwerke;Abschlag November;-84,00
        28.10.2026;28.10.2026;Muster GmbH;Gehalt Oktober;2.450,00
        """
        let items = StatementCSV.parse(csv)
        #expect(items.count == 2)
        #expect(items.map(\.amount) == [-8400, 245_000])
    }

    @Test func aBankTransactionJoinsItsReceiptInsteadOfCountingTwice() throws {
        let store = FinanceStore(folder: try scratch())
        var fromReceipt = FinanceEntry(title: "Telekom", amount: 3995, date: day("2026-11-03"), category: .phone)
        fromReceipt.document = UUID()
        store.save(fromReceipt)
        let bank = BankTransaction(reference: "r1", date: day("2026-11-05"), amount: -3995, currency: "EUR", counterpart: "TELEKOM DEUTSCHLAND", text: "")
        let first = store.importTransactions([bank], account: "acc", source: "Revolut")
        #expect(first.new == 0 && first.joined == 1)
        #expect(store.entries.count == 1)
        #expect(store.entries[0].key == "bank-acc-r1")
        let again = store.importTransactions([bank], account: "acc", source: "Revolut")
        #expect(again.new == 0 && again.joined == 0, "a transaction already known is left alone")
        #expect(store.month(day("2026-11-10")).expense == 3995)
    }

    @Test func ownTransfersAreNotSpending() throws {
        let store = FinanceStore(folder: try scratch())
        store.importTransactions([BankTransaction(reference: "x", date: day("2026-11-02"), amount: -50_000, currency: "EUR", counterpart: "", text: "To Savings vault", type: "TRANSFER")],
                                 account: "acc", source: "Revolut")
        #expect(store.entries.first?.category == .transfer)
        #expect(store.month(day("2026-11-10")).expense == 0)
    }

    @Test func mochisAnswerFilesTheReceiptAndFindsTheSubscription() throws {
        let folder = try scratch()
        let store = FinanceStore(folder: folder)
        let source = folder.appendingPathComponent("invoice.pdf")
        try Data("%PDF-1.4".utf8).write(to: source)
        let id = UUID()
        store.loadSample([], [], [FinanceDocument(id: id, original: "invoice.pdf", file: "2026/x.pdf", added: Date())])
        try FileManager.default.createDirectory(at: store.filesFolder.appendingPathComponent("2026"), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: source, to: store.filesFolder.appendingPathComponent("2026/x.pdf"))
        let result = store.record(["document": id.uuidString, "kind": "expense", "title": "Netflix", "amount": "13.99", "date": "2026-11-15",
                                   "category": "media", "recurring": "monthly", "confidence": "high"])
        guard case .success = result else { Issue.record("not recorded"); return }
        let document = try #require(store.documents.first)
        #expect(document.status == .done)
        #expect(document.file.hasPrefix("2026/2026-11-15 Netflix"), "the file is named after what it is")
        #expect(FileManager.default.fileExists(atPath: store.fileURL(document).path))
        let subscription = try #require(store.subscriptions.first)
        #expect(subscription.name == "Netflix" && subscription.amount == 1399 && subscription.interval == .monthly)
        #expect(Calendar.current.component(.month, from: subscription.next) == 12)
    }

    @Test func aSubscriptionFromTheChat() throws {
        let store = FinanceStore(folder: try scratch())
        _ = store.record(["kind": "subscription", "title": "Spotify", "amount": "10,99", "recurring": "monthly", "cancel_by": "2027-01-31"])
        #expect(store.subscriptionsPerMonth == 1099)
        _ = store.record(["kind": "subscription", "title": "spotify", "amount": "131.88", "recurring": "yearly"])
        #expect(store.subscriptions.count == 1, "the same name changes the subscription")
        #expect(store.subscriptionsPerMonth == 1099)
    }

    @Test func aPKCS8KeySignsAJWT() throws {
        // Make a key as a browser would (PKCS#8 PEM) and check the token's parts.
        let attributes: [String: Any] = [kSecAttrKeyType as String: kSecAttrKeyTypeRSA, kSecAttrKeySizeInBits as String: 2048]
        let key = try #require(SecKeyCreateRandomKey(attributes as CFDictionary, nil))
        let pkcs1 = try #require(SecKeyCopyExternalRepresentation(key, nil) as Data?)
        // PKCS#8 = SEQUENCE { INTEGER 0, SEQUENCE { rsaEncryption OID, NULL }, OCTET STRING pkcs1 }
        func length(_ n: Int) -> [UInt8] { n < 128 ? [UInt8(n)] : n < 256 ? [0x81, UInt8(n)] : [0x82, UInt8(n >> 8), UInt8(n & 0xFF)] }
        let algorithm: [UInt8] = [0x30, 0x0D, 0x06, 0x09, 0x2A, 0x86, 0x48, 0x86, 0xF7, 0x0D, 0x01, 0x01, 0x01, 0x05, 0x00]
        let octet = [0x04] + length(pkcs1.count) + [UInt8](pkcs1)
        let body: [UInt8] = [0x02, 0x01, 0x00] + algorithm + octet
        let der = Data([0x30] + length(body.count) + body)
        let pem = "-----BEGIN PRIVATE KEY-----\n" + der.base64EncodedString(options: .lineLength64Characters) + "\n-----END PRIVATE KEY-----\n"
        let restored = try BankKey.privateKey(pem: pem)
        let token = try BankKey.jwt(appID: "app-123", key: restored, now: Date(timeIntervalSince1970: 1_800_000_000))
        let parts = token.split(separator: ".")
        #expect(parts.count == 3)
        func decode(_ part: Substring) throws -> [String: Any] {
            var text = part.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
            while text.count % 4 != 0 { text += "=" }
            return try #require(try JSONSerialization.jsonObject(with: Data(base64Encoded: text)!) as? [String: Any])
        }
        let head = try decode(parts[0]), claims = try decode(parts[1])
        #expect(head["alg"] as? String == "RS256" && head["kid"] as? String == "app-123")
        #expect(claims["aud"] as? String == "api.enablebanking.com")
        #expect((claims["exp"] as? Int ?? 0) - (claims["iat"] as? Int ?? 0) <= 86_400)
        // The signature verifies with the public key.
        let signed = Data((parts[0] + "." + parts[1]).utf8)
        var signature = parts[2].replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while signature.count % 4 != 0 { signature += "=" }
        let publicKey = try #require(SecKeyCopyPublicKey(restored))
        #expect(SecKeyVerifySignature(publicKey, .rsaSignatureMessagePKCS1v15SHA256, signed as CFData, Data(base64Encoded: signature)! as CFData, nil))
    }

    @Test func theRedirectAnswerMustBelongToTheLogin() async throws {
        let store = FinanceStore(folder: try scratch())
        let bank = BankConnection(store: store)
        // No login pending with this state: refused before anything is sent.
        let ok = await bank.finish("https://mochi-squad.com/bank/?code=abc&state=foreign")
        #expect(ok == false)
        #expect(bank.link.connections.isEmpty)
        let refused = await bank.finish("https://mochi-squad.com/bank/?error=access_denied&error_description=Cancelled")
        #expect(refused == false)
        #expect(bank.link.lastError == "Cancelled")
    }

    @Test func theFirstBankFormatBecomesOneConnection() throws {
        let old = #"{"appID":"a","bank":"Revolut","country":"LT","session":"s1","accounts":[{"uid":"u1","currency":"EUR"}],"validUntil":"2027-05-30T10:00:00Z"}"#
        let link = try JSONFile.decoder.decode(BankLink.self, from: Data(old.utf8))
        #expect(link.connections.count == 1)
        #expect(link.connections.first?.bank == "Revolut" && link.connections.first?.country == "LT")
        #expect(link.connected)
        let again = try JSONFile.decoder.decode(BankLink.self, from: JSONFile.encoder.encode(link))
        #expect(again == link)
    }
}
