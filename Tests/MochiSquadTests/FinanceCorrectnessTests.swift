import Foundation
import Testing
@testable import MochiSquad

/// Finance numbers that must be right: two-digit years in bank exports, equal rows in one statement, a statement and the
/// bank connection bringing the same payment, foreign currencies in the totals, a minus behind the number, and
/// subscriptions at the end of a month or every two weeks. Stores live in scratch folders; nothing reaches a bank.
@MainActor @Suite struct FinanceCorrectnessTests {
    private func scratch() throws -> URL {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("finance-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    private func day(_ text: String) -> Date { JobApplicationStore.date(text)! }

    private func parts(_ date: Date) -> [Int] {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return [c.year ?? 0, c.month ?? 0, c.day ?? 0]
    }

    // MARK: Dates

    @Test func twoDigitYearsMeanThisCentury() throws {
        #expect(parts(try #require(JobApplicationStore.date("15.01.24"))) == [2024, 1, 15], "DKB and Sparkasse write dd.MM.yy")
        #expect(parts(try #require(JobApplicationStore.date("5.1.24"))) == [2024, 1, 5])
        #expect(parts(try #require(JobApplicationStore.date("31.12.99"))) == [2099, 12, 31])
        // The four-digit writings still work, and none of them swallows a two-digit year.
        #expect(parts(try #require(JobApplicationStore.date("2026-11-03"))) == [2026, 11, 3])
        #expect(parts(try #require(JobApplicationStore.date("05.11.2026"))) == [2026, 11, 5])
        #expect(parts(try #require(JobApplicationStore.date("05.11.2026 14:30"))) == [2026, 11, 5])
        #expect(parts(try #require(JobApplicationStore.date("2026-11-03T10:15:00"))) == [2026, 11, 3])
        #expect(JobApplicationStore.date("2026-11-03T10:15:00Z") != nil)
        #expect(JobApplicationStore.date("31.02.24") == nil, "a day that does not exist is not rolled over")
        // Slashes and dashes, as earlier versions read them too.
        #expect(parts(try #require(JobApplicationStore.date("15/01/2024"))) == [2024, 1, 15])
        #expect(parts(try #require(JobApplicationStore.date("15-01-2024"))) == [2024, 1, 15])
        #expect(parts(try #require(JobApplicationStore.date("15/01/24"))) == [2024, 1, 15])
        #expect(parts(try #require(JobApplicationStore.date("2024/01/15"))) == [2024, 1, 15])
        #expect(JobApplicationStore.date("not a date") == nil)
    }

    @Test func aDKBExportWithTwoDigitYearsLandsInTheRightMonth() throws {
        let csv = """
        "Girokonto";"DE00 1234"
        "Buchungsdatum";"Wertstellung";"Status";"Zahlungspflichtige*r";"Zahlungsempfänger*in";"Verwendungszweck";"Umsatztyp";"Betrag (€)"
        "15.01.24";"15.01.24";"Gebucht";"Max Muster";"REWE Markt GmbH";"Einkauf";"Ausgang";"-23,40"
        """
        let items = StatementCSV.parse(csv)
        #expect(items.count == 1)
        #expect(parts(try #require(items.first).date) == [2024, 1, 15])
        let store = FinanceStore(folder: try scratch())
        store.importTransactions(items, account: "csv", source: "CSV")
        #expect(store.month(day("2024-01-20")).expense == 2340)
    }

    @Test func datesReadAsTheYear15AreRepairedOnceOnLoad() throws {
        let folder = try scratch()
        let csv = """
        Buchungstag;Wertstellung;Empfänger;Verwendungszweck;Betrag
        15.01.24;15.01.24;Stadtwerke;Abschlag;-84,00
        """
        let item = try #require(StatementCSV.parse(csv).first)
        // What earlier versions stored: "15.01.24" read as yyyy-MM-dd (the year 15, 24 January), under the old key.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        let broken = try #require(gregorian.date(from: DateComponents(year: 15, month: 1, day: 24)))
        var old = FinanceEntry(title: "Stadtwerke", amount: 8400, date: broken, category: .utilities)
        old.key = "bank-csv-" + (item.legacyReference ?? "")
        var subscription = FinanceSubscription(name: "Stadtwerke", amount: 8400, next: broken)
        subscription.since = broken
        try JSONFile.save([old], to: folder.appendingPathComponent("entries.json"))
        try JSONFile.save([subscription], to: folder.appendingPathComponent("subscriptions.json"))

        let store = FinanceStore(folder: folder)
        #expect(parts(store.entries[0].date) == [2024, 1, 15])
        #expect(parts(store.subscriptions[0].next) == [2024, 1, 15])
        #expect(parts(try #require(store.subscriptions[0].since)) == [2024, 1, 15])
        #expect(store.month(day("2024-01-20")).expense == 8400, "the booking shows up in its month")

        // Saved, and a second load changes nothing.
        let again = FinanceStore(folder: folder)
        #expect(again.entries == store.entries)
        #expect(again.subscriptions == store.subscriptions)
        var copy = again.entries, subs = again.subscriptions
        #expect(FinanceStore.repairYears(&copy, &subs) == false)

        // Importing the same file again does not add the booking a second time.
        let result = again.importTransactions(StatementCSV.parse(csv), account: "csv", source: "CSV")
        #expect(result.new == 0)
        #expect(again.entries.count == 1)
    }

    @Test func aRowReadAsMoneyInByAnEarlierVersionIsTurnedAround() throws {
        let csv = """
        Buchungstag;Empfänger;Verwendungszweck;Betrag
        05.11.2026;Stadtwerke;Abschlag;84,00-
        """
        let item = try #require(StatementCSV.parse(csv).first)
        // Earlier versions lost the minus behind the number: money in, under a key with the positive amount.
        var old = FinanceEntry(kind: .income, title: "Stadtwerke", amount: 8400, date: day("2026-11-05"), category: .otherIncome)
        old.key = "bank-csv-" + BankTransaction.hash(["05.11.2026", "8400", "Stadtwerke", "Abschlag"].joined(separator: "|"))
        #expect(item.legacyReference.map { "bank-csv-" + $0 } == old.key)
        let folder = try scratch()
        try JSONFile.save([old], to: folder.appendingPathComponent("entries.json"))
        let store = FinanceStore(folder: folder)
        #expect(store.importTransactions(StatementCSV.parse(csv), account: "csv", source: "CSV").new == 0)
        #expect(store.entries.count == 1)
        #expect(store.entries[0].kind == .expense)
        #expect(!store.entries[0].category.isIncome)
    }

    // MARK: Equal rows, statement and bank

    @Test func equalRowsInOneStatementAreAllKept() throws {
        let csv = """
        Buchungstag;Empfänger;Verwendungszweck;Betrag
        05.11.2026;Bäckerei Kamps;Kartenzahlung;-3,50
        05.11.2026;Bäckerei Kamps;Kartenzahlung;-3,50
        05.11.2026;Bäckerei Kamps;Kartenzahlung;-3,50
        """
        let items = StatementCSV.parse(csv)
        #expect(Set(items.map(\.reference)).count == 3, "each equal row has its own reference")
        let store = FinanceStore(folder: try scratch())
        #expect(store.importTransactions(items, account: "csv", source: "CSV").new == 3)
        #expect(store.month(day("2026-11-10")).expense == 1050)
        #expect(store.importTransactions(StatementCSV.parse(csv), account: "csv", source: "CSV").new == 0, "importing the file again adds nothing")
        #expect(store.entries.count == 3)
    }

    @Test func aStatementAndThenTheBankCountAPaymentOnce() throws {
        let store = FinanceStore(folder: try scratch())
        let csv = """
        Buchungstag;Empfänger;Verwendungszweck;Betrag
        03.11.2026;REWE;Einkauf;-23,40
        03.11.2026;Telekom;Rechnung;-39,95
        """
        #expect(store.importTransactions(StatementCSV.parse(csv), account: "csv", source: "CSV").new == 2)
        let bank = [
            BankTransaction(reference: "r1", date: day("2026-11-04"), amount: -2340, currency: "EUR", counterpart: "REWE Markt GmbH", text: "Einkauf"),
            BankTransaction(reference: "r2", date: day("2026-11-05"), amount: -1000, currency: "EUR", counterpart: "Kino", text: ""),
        ]
        #expect(store.importTransactions(bank, account: "uid-1", source: "Revolut").new == 1, "only the cinema is new")
        #expect(store.entries.count == 3)
        #expect(store.entries.contains { $0.key == "bank-uid-1-r1" }, "the statement's booking goes on under the bank's key")
        #expect(store.month(day("2026-11-10")).expense == 2340 + 3995 + 1000)
        // Both again, in any order: still nothing new.
        #expect(store.importTransactions(bank, account: "uid-1", source: "Revolut").new == 0)
        #expect(store.importTransactions(StatementCSV.parse(csv), account: "csv", source: "CSV").new == 0)
        #expect(store.entries.count == 3)
    }

    @Test func theBankAndThenAStatementCountAPaymentOnce() throws {
        let store = FinanceStore(folder: try scratch())
        let bank = [BankTransaction(reference: "r1", date: day("2026-11-04"), amount: -2340, currency: "EUR", counterpart: "REWE Markt GmbH", text: "")]
        #expect(store.importTransactions(bank, account: "uid-1", source: "Revolut").new == 1)
        let csv = """
        Buchungstag;Empfänger;Verwendungszweck;Betrag
        03.11.2026;Rewe;Einkauf;-23,40
        03.11.2026;Rewe;Einkauf;-23,40
        """
        #expect(store.importTransactions(StatementCSV.parse(csv), account: "csv", source: "CSV").new == 1,
                "one row is the bank's payment, the equal second one is a payment of its own")
        #expect(store.importTransactions(StatementCSV.parse(csv), account: "csv", source: "CSV").new == 0)
        #expect(store.entries.count == 2)
        #expect(store.month(day("2026-11-10")).expense == 4680)
    }

    @Test func aStatementRowFarApartOrForSomeoneElseStaysItsOwn() throws {
        let store = FinanceStore(folder: try scratch())
        store.importTransactions([BankTransaction(reference: "r1", date: day("2026-11-04"), amount: -2340, currency: "EUR", counterpart: "REWE", text: "")],
                                 account: "uid-1", source: "Revolut")
        let csv = """
        Buchungstag;Empfänger;Verwendungszweck;Betrag;Währung
        07.11.2026;REWE;Einkauf;-23,40;EUR
        04.11.2026;Aral Tankstelle;Tanken;-23,40;EUR
        04.11.2026;REWE;Einkauf;-23,40;USD
        """
        #expect(store.importTransactions(StatementCSV.parse(csv), account: "csv", source: "CSV").new == 3,
                "three days later, another payee, another currency: three payments of their own")
    }

    @Test func twoEqualBankTransactionsAreNeverMerged() throws {
        let store = FinanceStore(folder: try scratch())
        let bank = [
            BankTransaction(reference: "a", date: day("2026-11-04"), amount: -350, currency: "EUR", counterpart: "Bäckerei", text: ""),
            BankTransaction(reference: "b", date: day("2026-11-04"), amount: -350, currency: "EUR", counterpart: "Bäckerei", text: ""),
        ]
        #expect(store.importTransactions(bank, account: "uid-1", source: "Revolut").new == 2)
        #expect(store.importTransactions([BankTransaction(reference: "c", date: day("2026-11-05"), amount: -350, currency: "EUR", counterpart: "Bäckerei", text: "")],
                                         account: "uid-2", source: "ING").new == 1)
        #expect(store.entries.count == 3)
    }

    @Test func payeeNamesThatFit() {
        #expect(FinanceStore.samePayee("REWE Markt GmbH", "Rewe"))
        #expect(FinanceStore.samePayee("", "Netflix"))
        #expect(FinanceStore.samePayee("Bankumsatz", "Netflix"), "a booking without a name fits any")
        #expect(!FinanceStore.samePayee("Aral Tankstelle", "REWE"))
    }

    // MARK: Currencies

    @Test func foreignCurrenciesAreNotAddedToTheTotals() throws {
        let store = FinanceStore(folder: try scratch())
        let csv = """
        Type,Product,Started Date,Completed Date,Description,Amount,Fee,Currency,State,Balance
        CARD_PAYMENT,Current,2026-11-02 12:01:10,2026-11-03 09:00:00,Rewe,-23.40,0.00,EUR,COMPLETED,976.60
        CARD_PAYMENT,Current,2026-11-04 12:01:10,2026-11-05 09:00:00,Starbucks NYC,-100.00,0.00,USD,COMPLETED,0
        CARD_PAYMENT,Current,2026-11-06 12:01:10,2026-11-07 09:00:00,Uber NYC,-40.00,0.00,USD,COMPLETED,0
        CARD_PAYMENT,Current,2026-11-06 12:01:10,2026-11-07 09:00:00,Pret,-10.00,0.00,GBP,COMPLETED,0
        """
        store.importTransactions(StatementCSV.parse(csv), account: "revolut-csv", source: "Revolut")
        #expect(store.entries.count == 4, "foreign bookings stay in the list")
        let november = day("2026-11-15")
        #expect(store.month(november).expense == 2340, "100 USD are not 100 €")
        #expect(store.spending(in: november).map(\.amount).reduce(0, +) == 2340)
        #expect(store.notCounted(inMonth: november) == ["USD": 2, "GBP": 1])
        let hint = try #require(FinanceStore.notCountedHint(store.notCounted(inMonth: november)))
        #expect(hint.contains("2") && hint.contains("USD") && hint.contains("GBP"))
        #expect(FinanceStore.notCountedHint([:]) == nil)
        var euroSign = FinanceEntry(title: "Bäcker", amount: 500, date: day("2026-11-10"))
        euroSign.currency = "€"
        store.save(euroSign)
        #expect(store.month(november).expense == 2840, "a booking written in € is in euros")
        #expect(store.notCounted(inMonth: november) == ["USD": 2, "GBP": 1])
        store.removeEntry(euroSign.id)

        var netflix = FinanceSubscription(name: "Netflix", amount: 1399, next: november)
        netflix.currency = "EUR"
        var hbo = FinanceSubscription(name: "HBO", amount: 999, next: november)
        hbo.currency = "USD"
        store.save(netflix); store.save(hbo)
        #expect(store.subscriptionsPerMonth == 1399)
        #expect(store.subscriptionsNotCounted == ["USD": 1])

        let analysis = FinanceAnalysis.Numbers(store: store, months: 3, now: november)
        #expect(analysis.spent == 2340)
        #expect(analysis.notCounted == ["USD": 2, "GBP": 1])

        // What Mochi reads says which currency the totals are in and what was left out.
        let overview = store.overview(month: november)
        #expect(overview["totals_currency"] as? String == "EUR")
        #expect((overview["not_counted"] as? [[String: Any]])?.count == 2)
        #expect((overview["totals_note"] as? String)?.contains("USD") == true)
        let search = store.search(words: nil, category: nil, from: nil, to: nil)
        #expect(search["totals_currency"] as? String == "EUR")
        #expect((search["spent"] as? String) == Money.text(2340, "EUR"))
    }

    // MARK: Amounts and subscriptions

    @Test func aMinusBehindTheNumberIsNegative() {
        #expect(Money.cents("1.234,56-") == -123_456)
        #expect(Money.cents("12,50-") == -1250)
        #expect(Money.cents("(12.50)") == -1250)
        #expect(Money.cents("12,50") == 1250)
        #expect(Money.cents("+12,50") == 1250)
        #expect(Money.cents("-") == nil)
        let csv = """
        Buchungstag;Empfänger;Verwendungszweck;Betrag
        05.11.2026;Stadtwerke;Abschlag;84,00-
        """
        #expect(StatementCSV.parse(csv).first?.amount == -8400)
    }

    @Test func aSubscriptionAtTheEndOfTheMonthKeepsItsDay() {
        let calendar = Calendar.current
        let subscription = FinanceSubscription(name: "Miete", amount: 90_000, next: day("2026-01-31"))
        #expect(parts(subscription.upcoming(from: day("2026-02-10"), calendar: calendar)) == [2026, 2, 28])
        #expect(parts(subscription.upcoming(from: day("2026-03-15"), calendar: calendar)) == [2026, 3, 31], "not stuck on the 28th after February")
        #expect(parts(subscription.upcoming(from: day("2026-05-01"), calendar: calendar)) == [2026, 5, 31])
        #expect(parts(subscription.upcoming(from: day("2026-01-10"), calendar: calendar)) == [2026, 1, 31])
    }

    @Test func everyTwoWeeksIsNotEveryWeek() {
        typealias Interval = FinanceSubscription.Interval
        for text in ["biweekly", "bi-weekly", "alle 2 Wochen", "zweiwöchentlich", "every 2 weeks", "14-tägig"] {
            #expect(Interval.guess(text) == .biweekly, "\(text)")
        }
        #expect(Interval.guess("weekly") == .weekly)
        #expect(Interval.guess("wöchentlich") == .weekly)
        #expect(Interval.guess("monatlich") == .monthly)
        let cleaning = FinanceSubscription(name: "Putzhilfe", amount: 6000, interval: .biweekly, next: day("2026-11-02"))
        #expect(cleaning.monthly == 13_000, "26 payments a year, not 52")
        #expect(parts(cleaning.upcoming(from: day("2026-11-03"))) == [2026, 11, 16])
    }
}
