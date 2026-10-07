//
//  Financial_Health_CheckApp.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

@main
struct Financial_Health_CheckApp: App {
    private let manager: HealthCheckManager

    init() {
        manager = AppConfiguration.makeHealthCheckManager()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(manager: manager)
        }
    }
}
