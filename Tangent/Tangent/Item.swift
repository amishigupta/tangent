//
//  Item.swift
//  Tangent
//
//  Created by Amishi Gupta on 11/19/26.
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
