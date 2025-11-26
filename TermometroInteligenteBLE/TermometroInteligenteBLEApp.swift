//
//  TermometroInteligenteBLEApp.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 10/21/25.
//

import SwiftUI
import UserNotifications

@main
struct TermometroInteligenteBLEApp: App {
    // CORREGIR: Usar el shared instance en lugar de crear nueva instancia
    @StateObject private var coreDataManager = CoreDataManager.shared
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, coreDataManager.container.viewContext)
                .environmentObject(coreDataManager) // ← ESTA es la instancia compartida
                .onAppear {
                    requestNotificationPermission()
                }
        }
    }
    
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("✅ Permiso para notificaciones concedido")
            } else if let error = error {
                print("❌ Error en permiso de notificaciones: \(error.localizedDescription)")
            }
        }
    }
}
