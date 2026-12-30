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

import Alamofire
import Foundation

public enum HemlockError: Error {
    case sessionExpired
    case notImplemented
    case unexpectedNetworkResponse(String)
    case serverError(String)
    case internalError(String)
    case shouldNotHappen(String)
}

extension HemlockError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .sessionExpired:
            return "Session expired"
        case .notImplemented:
            return "Not implemented yet"
        case .unexpectedNetworkResponse(let reason):
            return "Unexpected network response: \(reason)"
        case .serverError(let reason):
            return "Internal Server Error: \(reason)"
        case .internalError(let reason):
            return "Internal Error: \(reason)"
        case .shouldNotHappen(let reason):
            return reason
        }
    }
}

func isSessionExpired(error: Error) -> Bool {
    if let gatewayError = error as? GatewayError {
        switch gatewayError {
        case .event(let ilsevent, let textcode, _, _):
            return ((ilsevent as? Int) == 1001 || (textcode == "NO_SESSION"))
        default:
            return false
        }
    } else if let err = error as? HemlockError {
        switch err {
        case .sessionExpired:
            return true
        default:
            return false
        }
    }
    return false
}

/// Returns true if the error (or any error it wraps) indicates the server
/// is unreachable: device offline, connection refused or blocked, timeout, or DNS failure.
func isServerOffline(error: Error) -> Bool {
    // TODO: Call this function through a service layer interface (App.svc.x)
    if GatewayResponse.isGatewayServerOffline(error: error) {
        return true
    }

    let offlineCodes: Set<Int> = [
        NSURLErrorNotConnectedToInternet,
        NSURLErrorCannotConnectToHost,
        NSURLErrorTimedOut,
        NSURLErrorCannotFindHost,
        NSURLErrorDNSLookupFailed,
        NSURLErrorNetworkConnectionLost,
        NSURLErrorDataNotAllowed,
        NSURLErrorInternationalRoamingOff,
    ]

    var current: Error? = error
    var depth = 0
    while let err = current, depth < 10 {
        let ns = err as NSError
        if ns.domain == NSURLErrorDomain && offlineCodes.contains(ns.code) {
            return true
        }
        // Unwrap Alamofire's wrapper, then any NSUnderlyingError
        if let afError = err as? AFError, let underlying = afError.underlyingError {
            current = underlying
        } else {
            current = ns.userInfo[NSUnderlyingErrorKey] as? Error
        }
        depth += 1
    }
    return false
}
