//
//  OneBoxApp.swift
//  OneBox
//
//  Created by Aryan singh on 26/03/26.
//

import SwiftUI

@main
struct OneBoxApp: App {
    @StateObject private var sessionState = SessionState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(sessionState)
        }
    }
}
