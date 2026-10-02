//
//  Item.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
