import DeskTapCore
import Foundation
import Testing
@testable import MochiSquad

/// Desk taps: what the settings keep, the calibration on Holo's classifier, and the actions' inputs.
@MainActor @Suite struct DeskTapTests {
    /// A tap of one zone: four features clustered around the zone's own centre, with a little scatter.
    private func tap(_ zone: DeskZone, _ n: Int) -> TapFeatureVector {
        let centre = Double(zone.rawValue) * 3
        let wobble = Double(n % 5) * 0.08 - 0.16
        let quality = SignalQuality(signalToNoiseDB: 24, peakAmplitude: 0.08, rmsAmplitude: 0.02, clippingFraction: 0,
                                    noiseFloorRMS: 0.001, durationMilliseconds: 90)
        return TapFeatureVector(strategy: .passive, names: ["a", "b", "c", "d"],
                                values: [centre + wobble, -centre + wobble * 2, Double(zone.column) * 5 + wobble, Double(zone.row) * 4 - wobble],
                                quality: quality)
    }

    @Test func calibrationGoesAroundTheMacBookAndLearnsTheZones() throws {
        var run = DeskTapCalibration()
        #expect(run.zone == .leftTop)
        for zone in DeskZone.calibrationOrder {
            for n in 0..<DeskTapCalibration.tapsPerZone {
                #expect(run.zone == zone)
                run.samples.append(LabeledTap(zone: zone, feature: tap(zone, n)))
            }
        }
        #expect(run.done && run.total == DeskTapCalibration.needed)
        let (classifier, accuracy) = try run.train()
        #expect(accuracy > 0.9)
        for zone in DeskZone.allCases { #expect(classifier.predict(tap(zone, 2)).zone == zone) }
    }

    @Test func settingsKeepTheirActionsAndClassifier() throws {
        var config = DeskTapConfig()
        #expect(config.action(for: .leftBottom).kind == .dictate)
        #expect(!config.calibrated)
        config.set(DeskTapAction(kind: .website, value: "mochisquad.dev"), for: .rightTop)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("desk-\(UUID().uuidString).json")
        try JSONFile.save(config, to: file)
        let back = try #require(JSONFile.load(DeskTapConfig.self, from: file))
        #expect(back == config)
        #expect(back.action(for: .rightTop).value == "mochisquad.dev")
    }

    @Test func actionsNeedTheirTarget() {
        #expect(!DeskTapAction(kind: .none).isSet)
        #expect(DeskTapAction(kind: .look).isSet)
        #expect(!DeskTapAction(kind: .app).isSet)
        #expect(!DeskTapAction(kind: .shortcut, value: "  ").isSet)
        #expect(DeskTapAction(kind: .routine, value: "ab12cd34").isSet)
    }

    @Test func websitesAreOnlyWebAddresses() {
        #expect(DeskTapCenter.webAddress("example.com")?.absoluteString == "https://example.com")
        #expect(DeskTapCenter.webAddress("http://example.com/a")?.scheme == "http")
        #expect(DeskTapCenter.webAddress("file:///etc/passwd") == nil)
        #expect(DeskTapCenter.webAddress("javascript:alert(1)") == nil)
        #expect(DeskTapCenter.webAddress("two words") == nil)
    }
}
