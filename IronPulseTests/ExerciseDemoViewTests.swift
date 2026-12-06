import XCTest
@testable import IronPulse

final class ExerciseDemoViewTests: XCTestCase {
    func testConstruyeURLDePosicionFinal() {
        let start = URL(string: "https://example.com/exercises/Bench_Press/0.jpg")

        XCTAssertEqual(
            ExerciseDemoView.endPositionURL(for: start)?.absoluteString,
            "https://example.com/exercises/Bench_Press/1.jpg"
        )
    }

    func testNoInventaSegundaPosicionParaOtroFormato() {
        XCTAssertNil(ExerciseDemoView.endPositionURL(for: URL(string: "https://example.com/demo.gif")))
        XCTAssertNil(ExerciseDemoView.endPositionURL(for: nil))
    }
}
