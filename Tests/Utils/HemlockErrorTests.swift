//
//  Copyright (c) 2026 Kenneth H. Cox
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, see <https://www.gnu.org/licenses/>.

import XCTest
@testable import Hemlock

/// This class exists to evaluate random questions relating to Swift.
/// The error messages are better here than in the Swift playground.
class HemlockErrorTests: XCTestCase {

    // Test that HemlockError can override the localizedDescription by conforming to LocalizedError
    func testHemlockError() {
        let err = HemlockError.unexpectedNetworkResponse("because")
        let desc = err.errorDescription
        print("desc: \(desc ?? "")")
        XCTAssertEqual("Unexpected network response: because", desc)

        let baseError = err as Error
        let baseDesc = baseError.localizedDescription
        print("base: \(baseDesc)")
        XCTAssertEqual("Unexpected network response: because", baseDesc)
    }

    func test_isSessionExpiredError() {
        let unexpectedError = HemlockError.unexpectedNetworkResponse("because")
        XCTAssertFalse(isSessionExpired(error: unexpectedError))

        let serverError = HemlockError.serverError("because")
        XCTAssertFalse(isSessionExpired(error: serverError))

        let hemlockSessionExpiredError = HemlockError.sessionExpired
        XCTAssertTrue(isSessionExpired(error: hemlockSessionExpiredError))

        let gwerr = GatewayError.event(ilsevent: 1001, textcode: "NO_SESSION", desc: "Login session has timed out or does not exist", failpart: nil)
        XCTAssertTrue(isSessionExpired(error: gwerr))
    }

    func test_isServerOffline() {
        let offlineErrors: [URLError.Code] = [
            .notConnectedToInternet,
            .cannotConnectToHost,
            .timedOut,
            .cannotFindHost,
            .dnsLookupFailed,
            .networkConnectionLost,
            .dataNotAllowed,
            .internationalRoamingOff,
        ]
        for code in offlineErrors {
            let err = URLError(code)
            XCTAssertTrue(isServerOffline(error: err), "code \(code.rawValue)")
        }

        // The same error as it arrives via Alamofire-style NSError bridging
        let nsErr = NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotConnectToHost, userInfo: [
            NSLocalizedDescriptionKey: "Could not connect to the server.",
        ])
        XCTAssertTrue(isServerOffline(error: nsErr))

        XCTAssertFalse(isServerOffline(error: HemlockError.serverError("because")))
    }
}
