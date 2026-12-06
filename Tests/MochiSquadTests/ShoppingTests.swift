import Foundation
import Testing
@testable import MochiSquad

/// The Mochi app "Shopping": prices as agents write them, one entry per product page, alerts and searches.
@MainActor struct ShoppingTests {
    private func store() -> ShoppingStore {
        ShoppingStore(folder: FileManager.default.temporaryDirectory.appendingPathComponent("shop-" + UUID().uuidString, isDirectory: true))
    }

    @Test func pricesAsWrittenBecomeNumbers() {
        #expect(ShoppingStore.number(249) == 249)
        #expect(ShoppingStore.number("249,99") == 249.99)
        #expect(ShoppingStore.number("249.99") == 249.99)
        #expect(ShoppingStore.number("1.299,00 €") == 1299)
        #expect(ShoppingStore.number("€1,299.00") == 1299)
        #expect(ShoppingStore.number("1.299") == 1299)
        #expect(ShoppingStore.number("-") == nil)
        #expect(ShoppingStore.number(NSNull()) == nil)
    }

    @Test func trackingParametersDoNotMakeANewProduct() {
        #expect(ShoppingStore.same("https://www.shop.de/p/123?utm_source=x&ref=abc#top", "https://shop.de/p/123/"))
        #expect(!ShoppingStore.same("https://shop.de/p/123?variant=2", "https://shop.de/p/123?variant=3"))
    }

    @Test func theSameLinkUpdatesOneEntryAndKeepsTheHistory() {
        let store = store()
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        _ = store.record(["link": "https://shop.de/p/1", "title": "Lamp", "price": "129,00", "shipping": 4.99, "target_price": 120], now: start)
        _ = store.record(["link": "https://shop.de/p/1?utm_campaign=x", "price": 110], now: start.addingTimeInterval(86_400))
        #expect(store.items.count == 1)
        let item = store.items[0]
        #expect(item.title == "Lamp")
        #expect(item.history.map(\.price) == [133.99, 114.99])
        #expect(item.targetReached)
        #expect(item.reached != nil)
        #expect(item.lowest == 114.99)
    }

    @Test func aTargetCanBeClearedAndAnEntryRemoved() {
        let store = store()
        _ = store.record(["link": "https://shop.de/p/2", "title": "Chair", "price": 300, "target_price": 250])
        _ = store.record(["link": "https://shop.de/p/2", "target_price": NSNull()])
        #expect(store.items.first?.target == nil)
        _ = store.record(["link": "https://shop.de/p/2", "remove": true])
        #expect(store.items.isEmpty)
    }

    @Test func aNewEntryNeedsALinkAndATitle() {
        let store = store()
        if case .success = store.record(["title": "No link", "price": 10]) { Issue.record("saved without a link") }
        if case .success = store.record(["link": "https://shop.de/p/3", "price": 10]) { Issue.record("saved without a title") }
        #expect(store.items.isEmpty)
    }

    @Test func aSearchKeepsTheOrderAndOnlyCountsWorkingCoupons() {
        let store = store()
        let result = store.saveSearch(query: "Headphones", note: "-", offers: [
            ["title": "A", "merchant": "One", "price": 229, "shipping": 0, "coupon": "WINTER15", "coupon_saving": 15, "coupon_state": "works", "link": "https://one.de/a"],
            ["title": "B", "merchant": "Two", "price": "239,00", "shipping": "4,99", "coupon": "NEU10", "coupon_saving": 10, "coupon_state": "failed"],
            ["title": "no price", "merchant": "Three"],
        ])
        guard case .success(let search) = result else { Issue.record("not saved"); return }
        #expect(search.note == nil)
        #expect(search.offers.map(\.title) == ["A", "B"])
        #expect(search.offers[0].total == 214)
        #expect(search.offers[1].total == 243.99)
        // Asked again the same day: the newer answer replaces the older one.
        _ = store.saveSearch(query: "headphones", note: nil, offers: [["title": "C", "merchant": "One", "price": 199]])
        #expect(store.searches.count == 1)
        // An option put on the watchlist is found again, not doubled.
        let first = store.watch(search.offers[0])
        #expect(store.watch(search.offers[0]).id == first.id)
        #expect(store.isWatched(search.offers[0]))
    }

    @Test func thePlanOnlyTakesHoursTheRoutineKnows() {
        var plan = PriceCheckPlan(active: true, hours: 5)
        plan.clamp()
        #expect(Routine.hourChoices.contains(plan.hours))
    }

    @Test func thePictureComesFromTheProductPage() {
        let page = URL(string: "https://shop.de/p/lamp")!
        let html = """
        <html><head><meta content="/img/lamp-og.jpg?w=1200&amp;q=80" property="og:image">
        <script type="application/ld+json">{"@graph":[{"@type":"Product","name":"Lamp","image":["https://cdn.shop.de/lamp-1.jpg"]}]}</script>
        </head></html>
        """
        #expect(ProductImages.pictures(in: html, page: page).map(\.absoluteString)
                == ["https://shop.de/img/lamp-og.jpg?w=1200&q=80", "https://cdn.shop.de/lamp-1.jpg"])
    }

    @Test func picturesAreNeverFetchedFromThisMacOrTheLocalNetwork() {
        for bad in ["http://localhost:8080/a.jpg", "http://127.0.0.1/a.jpg", "http://192.168.1.4/a.jpg", "http://10.0.0.2/x",
                    "http://printer.local/x", "file:///etc/hosts", "http://intranet/x", "http://[::1]/x"] {
            #expect(!ProductImages.allowed(URL(string: bad)!), "\(bad)")
        }
        #expect(ProductImages.allowed(URL(string: "https://cdn.shop.de/lamp.jpg")!))
    }
}
