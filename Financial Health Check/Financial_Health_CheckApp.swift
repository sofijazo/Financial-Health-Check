//
//  Financial_Health_CheckApp.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//


//  entry point; we inject a manager here via AppConfiguration (to account for tests)
import SwiftUI

@main
struct Financial_Health_CheckApp: App {
    private let manager: HealthCheckManager

    init() {
        // create the manager once here so session state survives every ContentView redraw
        manager = AppConfiguration.makeHealthCheckManager()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(manager: manager)
        }
    }
}
