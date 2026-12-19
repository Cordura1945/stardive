import XCTest
@testable import Stardive

final class VeniceModelTests: XCTestCase {
    func testOnlyOnlineVisionModelsAreListed() throws {
        let sample = #"""
        {"data":[
          {"id":"vision","model_spec":{"name":"Vision","capabilities":{"supportsVision":true}}},
          {"id":"text","model_spec":{"capabilities":{"supportsVision":false}}},
          {"id":"offline","model_spec":{"offline":true,"capabilities":{"supportsVision":true}}}
        ]}
        """#
        XCTAssertEqual(try VeniceModel.parse(Data(sample.utf8)), [VeniceModel(id: "vision", name: "Vision")])
    }
}
