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

import CFNetwork
import Foundation

/// Returns true if it appears the device is connected to a VPN
///
/// This is a heuristic, looking for network interfaces that are commonly used by VPNs.
func isVPNConnected() -> Bool {
    guard let settings = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any],
          let scoped = settings["__SCOPED__"] as? [String: Any] else {
        return false
    }
    let prefixes = ["tap", "tun", "utun", "ppp", "ipsec"]
    for key in scoped.keys {
        if prefixes.contains(where: { key.hasPrefix($0) }) {
            return true
        }
    }
    return false
}
