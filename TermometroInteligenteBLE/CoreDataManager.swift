//
//  CoreDataManager.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 10/21/25.
//

import CoreData
import SwiftUI
import UserNotifications

class CoreDataManager: ObservableObject {
    // SINGLETON compartido - TODAS las vistas usan esta misma instancia
    static let shared = CoreDataManager()
    
    let container: NSPersistentContainer
    
    @Published var savedUsers: [User] = []
    @Published var savedDevices: [BLEDevice] = []
    @Published var savedReadings: [TemperatureReading] = []
    @Published var dataWasCleared: Bool = false
    
    // INIT privado para evitar crear otras instancias
    private init() {
        container = NSPersistentContainer(name: "TermometroInteligenteBLE")
        container.loadPersistentStores { (description, error) in
            if let error = error {
                print("❌ Error loading Core Data: \(error.localizedDescription)")
                return
            }
            print("✅ Core Data loaded successfully")
            
            // Cargar datos después de que Core Data esté listo
            DispatchQueue.main.async {
                self.fetchAllData()
                // ✅ CORREGIDO: Solo crear usuario básico, NO datos de muestra
                self.setupDefaultUserOnly()
            }
        }
    }
    
    // MARK: - Fetch Methods
    func fetchAllData() {
        fetchUsers()
        fetchDevices()
        fetchReadings()
        print("📊 Todos los datos cargados - Usuarios: \(savedUsers.count), Dispositivos: \(savedDevices.count), Lecturas: \(savedReadings.count)")
    }
    
    func fetchUsers() {
        let request: NSFetchRequest<User> = User.fetchRequest()
        
        do {
            savedUsers = try container.viewContext.fetch(request)
            print("✅ Usuarios cargados: \(savedUsers.count)")
        } catch let error {
            print("❌ Error fetching users: \(error.localizedDescription)")
        }
    }
    
    func fetchDevices() {
        let request: NSFetchRequest<BLEDevice> = BLEDevice.fetchRequest()
        
        do {
            savedDevices = try container.viewContext.fetch(request)
            print("✅ Dispositivos cargados: \(savedDevices.count)")
        } catch let error {
            print("❌ Error fetching devices: \(error.localizedDescription)")
        }
    }
    
    func fetchReadings() {
        let request: NSFetchRequest<TemperatureReading> = TemperatureReading.fetchRequest()
        let sort = NSSortDescriptor(key: "timestamp", ascending: false)
        request.sortDescriptors = [sort]
        
        do {
            savedReadings = try container.viewContext.fetch(request)
            print("✅ Lecturas cargadas: \(savedReadings.count)")
        } catch let error {
            print("❌ Error fetching readings: \(error.localizedDescription)")
        }
    }
    
    // MARK: - User Operations (CORREGIDAS)
    
    // ✅ CORREGIDO: Solo crea usuario, NO datos de muestra
    private func setupDefaultUserOnly() {
        if savedUsers.isEmpty {
            print("🔄 setupDefaultUserOnly(): Creando usuario...")
            saveUser(
                name: "Usuario Demo",
                email: "demo@termometro.com",
                location: "San Salvador",
                preferredUnit: "C",
                alertEnabled: true,
                alertThreshold: 30.0
            )
            print("✅ Usuario demo creado (SOLO usuario, sin datos de muestra)")
            
            // ⚠️ TEMPORAL: Verificar si hay datos después de crear usuario
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                print("🔍 VERIFICACIÓN 1s después de crear usuario:")
                self.verifyDatabaseState()
            }
        } else {
            print("✅ Usuario ya existe, no se crearon datos automáticamente")
        }
    }
    
    // ✅ FUNCIÓN ORIGINAL (pero ahora solo se llama manualmente)
    func setupDefaultUserIfNeeded() {
        if savedUsers.isEmpty {
            saveUser(
                name: "Usuario Demo",
                email: "demo@termometro.com",
                location: "San Salvador",
                preferredUnit: "C",
                alertEnabled: true,
                alertThreshold: 30.0
            )
            print("✅ Usuario demo creado automáticamente")
        }
    }
    
    func saveUser(name: String, email: String, location: String, preferredUnit: String, alertEnabled: Bool, alertThreshold: Double) {
        let context = container.viewContext
        let user = User(context: context)
        user.id = UUID()
        user.name = name
        user.email = email
        user.location = location
        user.preferredUnit = preferredUnit
        user.alertEnabled = alertEnabled
        user.alertThreshold = alertThreshold
        
        saveContext()
        fetchUsers()
    }
    
    func updateUserSettings(alertEnabled: Bool, alertThreshold: Double, preferredUnit: String) {
        guard let user = savedUsers.first else { return }
        
        user.alertEnabled = alertEnabled
        user.alertThreshold = alertThreshold
        user.preferredUnit = preferredUnit
        
        saveContext()
        fetchUsers()
    }
    
    // MARK: - Device Operations (Datos de prueba - SOLO MANUAL)
    
    func addSampleDevices() {
        print("🔄 addSampleDevices() LLAMADO MANUALMENTE")
        
        let context = container.viewContext
        
        // Crear dispositivo 1
        let device1 = BLEDevice(context: context)
        device1.id = UUID()
        device1.name = "Termómetro Living Room"
        device1.uuid = "SIM-001"
        device1.lastSeen = Date()
        device1.isConnected = false
        device1.readingInterval = 5
        
        // Crear dispositivo 2
        let device2 = BLEDevice(context: context)
        device2.id = UUID()
        device2.name = "Termómetro Cocina"
        device2.uuid = "SIM-002"
        device2.lastSeen = Date().addingTimeInterval(-3600)
        device2.isConnected = false
        device2.readingInterval = 10
        
        // Asignar al usuario si existe
        if let user = savedUsers.first {
            device1.user = user
            device2.user = user
        }
        
        saveContext()
        fetchDevices()
        
        // Agregar lecturas de muestra
        addSampleReadings()
        
        print("✅ Dispositivos demo agregados MANUALMENTE: 2 dispositivos creados")
    }
    
    // MARK: - Temperature Reading Operations
    func addSampleReadings() {
        print("🔄 addSampleReadings() LLAMADO MANUALMENTE")
        
        guard let device = savedDevices.first else {
            print("❌ No hay dispositivos para agregar lecturas")
            return
        }
        
        let context = container.viewContext
        
        // Crear 10 lecturas de ejemplo
        for i in 0..<10 {
            let reading = TemperatureReading(context: context)
            reading.id = UUID()
            reading.value = Double.random(in: 22.0...28.0)
            reading.unit = "C"
            reading.timestamp = Date().addingTimeInterval(Double(-i * 1800)) // 30 minutos atrás
            reading.batteryLevel = Int16.random(in: 80...100)
            reading.device = device
        }
        
        saveContext()
        fetchReadings()
        print("✅ Lecturas demo agregadas: 10 lecturas creadas")
    }
    
    func addNewReading(value: Double, unit: String, device: BLEDevice, batteryLevel: Int? = nil) {
        let context = container.viewContext
        let reading = TemperatureReading(context: context)
        reading.id = UUID()
        reading.value = value
        reading.unit = unit
        reading.timestamp = Date()
        reading.batteryLevel = Int16(batteryLevel ?? 100)
        reading.device = device
        
        // Actualizar último visto del dispositivo
        device.lastSeen = Date()
        
        saveContext()
        fetchReadings()
        
        // Verificar alertas
        checkAlerts(temperature: value, unit: unit)
        
        print("✅ Nueva lectura agregada: \(value)°\(unit)")
    }
    
    // MARK: - Delete Methods (MEJORADAS Y CON DEBUGGING)
    func deleteAllData() {
        print("🔍 ===== INICIANDO deleteAllData() =====")
        print("📍 Llamado desde: \(Thread.isMainThread ? "Main Thread" : "Background Thread")")
        
        let context = container.viewContext
        
        // VERIFICAR ANTES de borrar
        print("📊 ESTADO ANTES DE BORRAR:")
        verifyDatabaseState()
        
        // VERIFICACIÓN EXTRA - Qué estamos borrando exactamente
        print("📋 DETALLE DE DATOS A BORRAR:")
        for device in savedDevices {
            print("   - Dispositivo: \(device.name ?? "Sin nombre") - \(device.uuid ?? "Sin UUID")")
        }
        
        if savedReadings.count > 0 {
            print("   - Total lecturas: \(savedReadings.count)")
            print("   - Primera lectura: \(savedReadings.first?.value ?? 0)°\(savedReadings.first?.unit ?? "C") - \(savedReadings.first?.timestamp ?? Date())")
            print("   - Última lectura: \(savedReadings.last?.value ?? 0)°\(savedReadings.last?.unit ?? "C") - \(savedReadings.last?.timestamp ?? Date())")
        }
        
        do {
            // MÉTODO 1: Borrado individual (más confiable para debugging)
            print("🔄 Usando método de borrado individual...")
            
            // BORRAR LECTURAS
            let readingsRequest: NSFetchRequest<TemperatureReading> = TemperatureReading.fetchRequest()
            let readings = try context.fetch(readingsRequest)
            print("🗑️ Encontradas \(readings.count) lecturas para borrar")
            
            for (index, reading) in readings.enumerated() {
                context.delete(reading)
                if index < 5 { // Log solo las primeras para no saturar
                    print("   - Borrando lectura: \(reading.value)°\(reading.unit ?? "C") - \(reading.timestamp ?? Date())")
                }
            }
            if readings.count > 5 {
                print("   - ... y \(readings.count - 5) lecturas más")
            }
            
            // BORRAR DISPOSITIVOS
            let devicesRequest: NSFetchRequest<BLEDevice> = BLEDevice.fetchRequest()
            let devices = try context.fetch(devicesRequest)
            print("🗑️ Encontrados \(devices.count) dispositivos para borrar")
            
            for device in devices {
                context.delete(device)
                print("   - Borrando dispositivo: \(device.name ?? "Sin nombre") - \(device.uuid ?? "Sin UUID")")
            }
            
            // GUARDAR CAMBIOS
            print("💾 Guardando contexto...")
            try context.save()
            print("✅ Contexto guardado exitosamente")
            
            // ACTUALIZAR INTERFAZ Y NOTIFICAR
            DispatchQueue.main.async {
                print("🔄 Actualizando interfaz de usuario...")
                
                // 1. Limpiar arrays en memoria
                self.savedReadings.removeAll()
                self.savedDevices.removeAll()
                
                // 2. Forzar notificación a TODAS las vistas
                self.objectWillChange.send()
                
                // 3. Recargar datos desde la base de datos
                self.fetchReadings()
                self.fetchDevices()
                self.fetchUsers()
                
                // 4. Notificar que los datos fueron borrados
                self.dataWasCleared.toggle()
                
                // VERIFICAR DESPUÉS de borrar
                print("📊 ESTADO DESPUÉS DE BORRAR:")
                self.verifyDatabaseState()
                
                // 5. Crear usuario demo automáticamente (SOLO usuario)
                self.setupDefaultUserOnly()
                
                print("🎉 ===== deleteAllData() COMPLETADO =====")
            }
            
        } catch {
            print("❌ ERROR en deleteAllData(): \(error)")
            print("❌ Detalles: \(error.localizedDescription)")
            
            // Intentar método alternativo
            deleteAllDataAlternative()
        }
    }
    
    // Método alternativo usando Batch Delete (más rápido)
    private func deleteAllDataAlternative() {
        print("🔄 Intentando método alternativo (Batch Delete)...")
        
        let context = container.viewContext
        
        do {
            // BORRAR LECTURAS con Batch Delete
            let readingsRequest: NSFetchRequest<NSFetchRequestResult> = TemperatureReading.fetchRequest()
            let batchDeleteRequest1 = NSBatchDeleteRequest(fetchRequest: readingsRequest)
            batchDeleteRequest1.resultType = .resultTypeCount
            
            if let result1 = try context.execute(batchDeleteRequest1) as? NSBatchDeleteResult {
                print("🗑️ Batch delete - Lecturas eliminadas: \(result1.result ?? 0)")
            }
            
            // BORRAR DISPOSITIVOS con Batch Delete
            let devicesRequest: NSFetchRequest<NSFetchRequestResult> = BLEDevice.fetchRequest()
            let batchDeleteRequest2 = NSBatchDeleteRequest(fetchRequest: devicesRequest)
            batchDeleteRequest2.resultType = .resultTypeCount
            
            if let result2 = try context.execute(batchDeleteRequest2) as? NSBatchDeleteResult {
                print("🗑️ Batch delete - Dispositivos eliminados: \(result2.result ?? 0)")
            }
            
            // GUARDAR
            try context.save()
            
            // ACTUALIZAR INTERFAZ
            DispatchQueue.main.async {
                self.savedReadings.removeAll()
                self.savedDevices.removeAll()
                self.objectWillChange.send()
                self.fetchReadings()
                self.fetchDevices()
                self.dataWasCleared.toggle()
                self.setupDefaultUserOnly()
                
                print("✅ Datos eliminados con método alternativo (Batch Delete)")
            }
            
        } catch {
            print("❌ ERROR crítico en método alternativo: \(error)")
        }
    }
    
    // MARK: - Borrado Nuclear (Elimina archivo físico de BD)
    func nuclearReset() {
        print("💣 ===== INICIANDO BORRADO NUCLEAR =====")
        
        let context = container.viewContext
        
        // 1. Cerrar todos los stores actuales
        print("🔒 Cerrando stores de Core Data...")
        for store in container.persistentStoreCoordinator.persistentStores {
            if let url = store.url {
                print("🗑️ Store a eliminar: \(url.lastPathComponent)")
            }
            do {
                try container.persistentStoreCoordinator.remove(store)
            } catch {
                print("❌ Error cerrando store: \(error)")
            }
        }
        
        // 2. Eliminar el archivo físico
        if let storeURL = container.persistentStoreDescriptions.first?.url {
            do {
                print("💥 Eliminando archivo físico: \(storeURL.path)")
                try container.persistentStoreCoordinator.destroyPersistentStore(at: storeURL, ofType: NSSQLiteStoreType, options: nil)
                print("✅ Archivo de base de datos ELIMINADO")
                
                // 3. Recargar Core Data
                print("🔄 Recargando Core Data...")
                container.loadPersistentStores { (description, error) in
                    if let error = error {
                        print("❌ Error recargando Core Data: \(error)")
                        return
                    }
                    print("✅ Core Data recargado desde CERO")
                    
                    DispatchQueue.main.async {
                        // 4. Limpiar todo
                        self.savedReadings.removeAll()
                        self.savedDevices.removeAll()
                        self.savedUsers.removeAll()
                        
                        // 5. Forzar notificación
                        self.objectWillChange.send()
                        
                        // 6. Crear solo usuario básico
                        self.setupDefaultUserOnly()
                        
                        // 7. Notificar
                        self.dataWasCleared.toggle()
                        
                        print("🎉 ===== BORRADO NUCLEAR COMPLETADO =====")
                        print("💫 Base de datos COMPLETAMENTE RESETEADA")
                        print("💫 App reiniciada desde CERO")
                    }
                }
                
            } catch {
                print("❌ Error eliminando archivo de BD: \(error)")
                print("❌ Detalles: \(error.localizedDescription)")
            }
        } else {
            print("❌ No se pudo obtener la URL del store")
        }
    }
    
    // Función para verificar el estado REAL de la base de datos
    func verifyDatabaseState() {
        let context = container.viewContext
        
        do {
            let readingsCount = try context.count(for: TemperatureReading.fetchRequest())
            let devicesCount = try context.count(for: BLEDevice.fetchRequest())
            let usersCount = try context.count(for: User.fetchRequest())
            
            print("🔍 VERIFICACIÓN DE BASE DE DATOS:")
            print("   - TemperatureReading: \(readingsCount) registros")
            print("   - BLEDevice: \(devicesCount) registros")
            print("   - User: \(usersCount) registros")
            print("   - En memoria - Lecturas: \(savedReadings.count), Dispositivos: \(savedDevices.count)")
            
        } catch {
            print("❌ Error verificando base de datos: \(error)")
        }
    }
    
    // Función para forzar actualización de todas las vistas
    func forceRefreshAllViews() {
        DispatchQueue.main.async {
            print("🔄 Forzando actualización de todas las vistas...")
            self.objectWillChange.send()
            self.fetchAllData()
            print("✅ Todas las vistas notificadas")
        }
    }
    
    // MARK: - Alert System
    private func checkAlerts(temperature: Double, unit: String) {
        guard let user = savedUsers.first,
              user.alertEnabled,
              user.alertThreshold > 0 else { return }
        
        let threshold = user.alertThreshold
        var tempToCheck = temperature
        
        // Conversión de unidades si es necesario
        if unit == "F" && user.preferredUnit == "C" {
            tempToCheck = (temperature - 32) * 5/9
        } else if unit == "C" && user.preferredUnit == "F" {
            tempToCheck = (temperature * 9/5) + 32
        }
        
        if tempToCheck > threshold {
            sendLocalAlert(temperature: temperature, unit: unit, threshold: threshold)
            print("🚨 Alerta activada: \(temperature)°\(unit) > \(threshold)°\(user.preferredUnit ?? "C")")
        }
    }
    
    private func sendLocalAlert(temperature: Double, unit: String, threshold: Double) {
        let content = UNMutableNotificationContent()
        content.title = "⚠️ Alerta de Temperatura Alta"
        content.body = "Temperatura: \(String(format: "%.1f", temperature))°\(unit) - Umbral: \(String(format: "%.1f", threshold))°\(unit)"
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request)
    }
    
    func getReadingsForDevice(_ device: BLEDevice) -> [TemperatureReading] {
        return savedReadings.filter { $0.device?.id == device.id }
    }
    
    // MARK: - Helper Methods
    func saveContext() {
        let context = container.viewContext
        if context.hasChanges {
            do {
                try context.save()
                print("💾 Contexto guardado exitosamente")
            } catch {
                print("❌ Error guardando contexto: \(error.localizedDescription)")
            }
        }
    }
    
    // Función para debuggear la instancia
    func debugInstance() {
        print("🧠 Debug - CoreDataManager instance: \(Unmanaged.passUnretained(self).toOpaque())")
        print("🧠 Debug - Es singleton shared: \(self === CoreDataManager.shared)")
    }
    
    // Función para probar el sistema de alertas
    func testAlertSystem() {
        guard let device = savedDevices.first else {
            print("❌ No hay dispositivos para probar alertas")
            return
        }
        addNewReading(value: 35.0, unit: "C", device: device) // Valor alto para trigger alerta
    }
}
