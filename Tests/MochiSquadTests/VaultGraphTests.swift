import CoreGraphics
import Foundation
import Testing
@testable import MochiSquad

/// The memory net (VaultGraphView): physics off the main thread and fast enough for 1,000 notes, a still layout for
/// Reduce Motion, and the dots reachable by keyboard and VoiceOver.
@MainActor @Suite(.serialized) struct VaultGraphTests {
    static let clock = ContinuousClock()

    static func ms(_ duration: Duration) -> Double {
        Double(duration.components.seconds) * 1000 + Double(duration.components.attoseconds) / 1e15
    }

    /// 1,000 notes in seven folders, each linked to the next and every tenth to a note further on, placed on a circle
    /// the way a first load places them.
    static func synthetic(_ count: Int = 1_000) -> (ids: [String], edges: [(String, String)], physics: GraphPhysics) {
        let ids = (0..<count).map { "Ordner \($0 % 7)/Notiz \($0).md" }
        var links = (1..<count).map { GraphLink(a: $0 - 1, b: $0) }
        links += stride(from: 0, to: count, by: 10).map { GraphLink(a: $0, b: ($0 * 7 + 13) % count) }
        let radius = 40 + Double(count).squareRoot() * 22
        let points = (0..<count).map { i -> CGPoint in
            let angle = Double(i) / Double(count) * 2 * .pi
            return CGPoint(x: cos(angle) * radius + Double(i % 17) - 8, y: sin(angle) * radius + Double(i % 13) - 6)
        }
        var degree = Array(repeating: 0, count: count)
        for link in links { degree[link.a] += 1; degree[link.b] += 1 }
        let physics = GraphPhysics(points: points, links: links, groups: (0..<count).map { $0 % 7 }, degree: degree, heat: 1)
        return (ids, links.map { (ids[$0.a], ids[$0.b]) }, physics)
    }

    @Test func oneStepForAThousandNotesStaysWithinBudget() {
        var physics = Self.synthetic().physics
        var times = [Double]()
        for _ in 0..<7 {
            let start = Self.clock.now
            physics.step()
            times.append(Self.ms(Self.clock.now - start))
        }
        let median = times.sorted()[times.count / 2]
        print("GRAPH-BENCH step_1000_ms median \(String(format: "%.1f", median)) all \(times.map { String(format: "%.1f", $0) })")
        // Before the fix one step took about 75 ms (debug) and ran on the main thread. 40 ms at a desk; shared CI runners
        // measured just over it (41 ms) on a debug build, so they get 60 ms, still clearly below the old step.
        let budget: Double = ProcessInfo.processInfo.environment["CI"] == nil ? 40 : 60
        #expect(median < budget)
    }

    @Test func stillLayoutForAThousandNotesIsQuickAndTheSameEveryTime() {
        let base = Self.synthetic().physics
        var first = base, second = base
        let start = Self.clock.now
        first.arrangeInGroups()
        let time = Self.ms(Self.clock.now - start)
        second.arrangeInGroups()
        print("GRAPH-BENCH still_layout_1000_ms \(String(format: "%.1f", time))")
        #expect(time < 300)
        #expect(first.x == second.x && first.y == second.y)
        #expect(!first.moving && first.heat == 0)
        let finite = first.x.allSatisfy { $0.isFinite } && first.y.allSatisfy { $0.isFinite }
        #expect(finite)
        // No two dots on top of each other: the sunflower keeps them apart, the ring keeps the groups apart.
        var closest = Double.infinity
        for i in 0..<first.count { for j in (i + 1)..<first.count {
            let dx = first.x[i] - first.x[j], dy = first.y[i] - first.y[j]
            closest = min(closest, (dx * dx + dy * dy).squareRoot())
        } }
        #expect(closest > 15)
    }

    @Test func theNetComesToRestAndStops() {
        var physics = Self.synthetic(300).physics
        var steps = 0
        while physics.moving, steps < 1_000 { physics.step(); steps += 1 }
        #expect(!physics.moving)
        #expect(steps <= 260)
        let finite = physics.x.allSatisfy { $0.isFinite }
        #expect(finite)
        // At rest a step changes nothing (the loop has nothing left to do).
        let before = physics.x
        if physics.moving { physics.step() }
        #expect(physics.x == before)
    }

    @Test func nearbyDotsArePushedApartExactlyAsBefore() {
        // Twenty dots within one cell: the grid compares them all exactly, as the old all-pairs loop did.
        let points = (0..<20).map { CGPoint(x: Double($0 % 5) * 12, y: Double($0 / 5) * 9) }
        var physics = GraphPhysics(points: points, links: [], groups: [], degree: [], heat: 1)
        physics.step()
        for i in 0..<20 {
            var fx = -Double(points[i].x) * GraphPhysics.gravity, fy = -Double(points[i].y) * GraphPhysics.gravity
            for j in 0..<20 where j != i {
                let dx = Double(points[i].x - points[j].x), dy = Double(points[i].y - points[j].y), d2 = dx * dx + dy * dy
                let d = d2.squareRoot()
                fx += dx / d * GraphPhysics.repel / d2; fy += dy / d * GraphPhysics.repel / d2
            }
            var vx = fx * 0.82, vy = fy * 0.82
            let speed = (vx * vx + vy * vy).squareRoot()
            if speed > 30 { vx *= 30 / speed; vy *= 30 / speed }
            #expect(abs(physics.x[i] - (Double(points[i].x) + vx)) < 1e-9)
            #expect(abs(physics.y[i] - (Double(points[i].y) + vy)) < 1e-9)
        }
    }

    @Test func twoDotsOnOneSpotMoveApart() {
        var physics = GraphPhysics(points: [.zero, .zero], links: [], groups: [], degree: [], heat: 1)
        physics.step()
        #expect(abs(physics.x[0] - physics.x[1]) > 1)
    }

    @Test func heldDotStaysWhereThePointerIs() {
        var physics = Self.synthetic(50).physics
        physics.hold(GraphHold(index: 3, x: 400, y: -300))
        for _ in 0..<5 { physics.step() }
        #expect(physics.x[3] == 400 && physics.y[3] == -300)
        #expect(physics.moving)
    }

    /// The main thread stays free while the net of 1,000 notes moves: a heartbeat on the main actor is never held up
    /// for long, because the steps run in the engine.
    @Test func mainThreadStaysFreeWhileTheNetMoves() async throws {
        let net = Self.synthetic()
        let sim = GraphSimulation()
        sim.load(ids: net.ids, edges: net.edges)
        // Three windows of half a second, the best one counts: other suites running beside this one hold the main actor
        // now and then, at random; a net that blocked it would do so in every window.
        var worst = Double.infinity
        for _ in 0..<3 {
            var window = 0.0
            let end = Self.clock.now + .milliseconds(500)
            while Self.clock.now < end {
                let before = Self.clock.now
                try await Task.sleep(for: .milliseconds(2))
                window = max(window, Self.ms(Self.clock.now - before) - 2)
            }
            worst = min(worst, window)
        }
        print("GRAPH-BENCH main_thread_worst_gap_ms \(String(format: "%.1f", worst)) steps \(sim.steps)")
        #expect(sim.steps > 10)
        // A frame is 16 ms; a debug build on a shared CI machine gets some room (before the fix a single step blocked
        // the main thread for about 75 ms in a debug build).
        #expect(worst < 40)
        sim.stop()
    }

    @Test func reduceMotionLaysOutOnceAndRests() async throws {
        let net = Self.synthetic()
        let sim = GraphSimulation()
        sim.still = true
        let start = Self.clock.now
        sim.load(ids: net.ids, edges: net.edges, folders: (0..<7).map { "Ordner \($0)" })
        let loadTime = Self.ms(Self.clock.now - start)
        while sim.moving, Self.clock.now - start < .seconds(5) { try await Task.sleep(for: .milliseconds(5)) }
        let ready = Self.ms(Self.clock.now - start)
        print("GRAPH-BENCH still_ready_1000_ms \(String(format: "%.1f", ready)) load_on_main_ms \(String(format: "%.1f", loadTime))")
        #expect(!sim.moving)
        #expect(ready < 2_000)
        #expect(sim.steps == 1)
        // Resting means resting: no further steps arrive.
        let tick = sim.tick
        try await Task.sleep(for: .milliseconds(150))
        #expect(sim.tick == tick)
    }

    @Test func aSmallNetSettlesAndTheLoopEnds() async throws {
        let net = Self.synthetic(40)
        let sim = GraphSimulation()
        sim.load(ids: net.ids, edges: net.edges)
        let start = Self.clock.now
        // Shared CI runners draw far fewer frames a second, and the net settles frame by frame: more time there.
        let limit: Duration = ProcessInfo.processInfo.environment["CI"] == nil ? .seconds(10) : .seconds(60)
        while sim.moving, Self.clock.now - start < limit { try await Task.sleep(for: .milliseconds(20)) }
        #expect(!sim.moving)
        let tick = sim.tick
        try await Task.sleep(for: .milliseconds(150))
        #expect(sim.tick == tick)
        #expect(sim.points.count == 40)
    }

    @Test func everyDotHasAnAccessibleNameAndDetail() async throws {
        let sim = GraphSimulation()
        sim.still = true
        sim.load(ids: ["Shop/Preise.md", "Blog/Anfang.md", "?Ideen"], edges: [("Shop/Preise.md", "Blog/Anfang.md"), ("Blog/Anfang.md", "?Ideen")],
                 folders: ["Blog", "Shop"])
        let start = Self.clock.now
        while sim.moving || sim.map.dots.first?.name != "Anfang", Self.clock.now - start < .seconds(5) { try await Task.sleep(for: .milliseconds(5)) }
        let dots = sim.map.dots
        #expect(dots.map(\.name) == ["Anfang", "Ideen", "Preise"])
        #expect(dots.map(\.isNote) == [true, false, true])
        #expect(dots[0].detail == GraphSimulation.detail(of: "Blog/Anfang.md", links: 2))
        #expect(dots[0].detail.hasPrefix("Blog") && dots[0].detail.contains("2"))
        #expect(dots[1].detail.contains("1"))
        // The places VoiceOver gets are those of the drawn dots.
        for dot in dots { #expect(sim.position(of: dot.id) == dot.point) }
    }

    @Test func arrowKeysGoToTheNearestDotInThatDirection() {
        // A plus sign around the middle, and one dot far off to the upper right.
        let points = [CGPoint(x: 0, y: 0), CGPoint(x: 50, y: 0), CGPoint(x: -50, y: 0), CGPoint(x: 0, y: -50), CGPoint(x: 0, y: 50),
                      CGPoint(x: 200, y: -200)]
        #expect(GraphSimulation.nearest(from: 0, toward: CGVector(dx: 1, dy: 0), among: points) == 1)
        #expect(GraphSimulation.nearest(from: 0, toward: CGVector(dx: -1, dy: 0), among: points) == 2)
        #expect(GraphSimulation.nearest(from: 0, toward: CGVector(dx: 0, dy: -1), among: points) == 3)
        #expect(GraphSimulation.nearest(from: 0, toward: CGVector(dx: 0, dy: 1), among: points) == 4)
        #expect(GraphSimulation.nearest(from: 2, toward: CGVector(dx: -1, dy: 0), among: points) == nil)
        #expect(GraphSimulation.nearest(from: 1, toward: CGVector(dx: 1, dy: 0), among: points) == 5)
    }
}
