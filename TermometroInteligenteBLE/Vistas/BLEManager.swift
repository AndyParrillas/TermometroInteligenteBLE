//
//  BLEManager.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 11/25/25.
//

import Foundation
import CoreBluetooth
import SwiftUI
import CoreData

class BLEManager: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    var centralManager: CBCentralManager!
    
    @Published var discoveredDevices: [CBPeripheral] = []
    @Published var isScanning = false
    @Published var connectedDevice: CBPeripheral?
    @Published var temperatureValue: Double = 0.0
    @Published var isConnected = false
    @Published var connectionStatus = "Desconectado"
    @Published var lastSavedTime: String = ""
    
    // Usar CoreDataManager compartido en lugar de contexto propio
    private let coreDataManager = CoreDataManager.shared
    
    // Servicio y característica del termómetro (valores estándar BLE)
    let thermometerServiceUUID = CBUUID(string: "1809") // Health Thermometer Service
    let temperatureCharacteristicUUID = CBUUID(string: "2A6E") // Temperature Measurement
    
    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: DispatchQueue.main)
    }
    
    // MARK: - Core Data Integration (SIMPLIFICADO)
    private func saveTemperatureReading(value: Double, unit: String, isSimulated: Bool = false) {
        DispatchQueue.main.async {
            // Buscar un dispositivo existente o usar el primero disponible
            if let existingDevice = self.coreDataManager.savedDevices.first {
                // Usar dispositivo existente
                self.coreDataManager.addNewReading(value: value, unit: unit, device: existingDevice)
            } else {
                // Si no hay dispositivos, crear uno temporal para la simulación
                self.createTemporaryDeviceAndSave(value: value, unit: unit, isSimulated: isSimulated)
            }
            
            // Actualizar última hora guardada
            let formatter = DateFormatter()
            formatter.timeStyle = .medium
            self.lastSavedTime = formatter.string(from: Date())
            
            print("💾 Lectura guardada via CoreDataManager: \(value)°\(unit)")
        }
    }
    
    private func createTemporaryDeviceAndSave(value: Double, unit: String, isSimulated: Bool) {
        let context = coreDataManager.container.viewContext
        
        // Crear dispositivo temporal
        let newDevice = BLEDevice(context: context)
        newDevice.id = UUID()
        newDevice.name = isSimulated ? "Termómetro Simulado" : "Termómetro BLE"
        newDevice.uuid = isSimulated ? "SIM-\(UUID().uuidString.prefix(8))" : "BLE-\(UUID().uuidString.prefix(8))"
        newDevice.lastSeen = Date()
        newDevice.isConnected = true
        newDevice.readingInterval = 5
        
        // Guardar dispositivo primero
        coreDataManager.saveContext()
        coreDataManager.fetchDevices()
        
        // Ahora guardar la lectura
        if let savedDevice = coreDataManager.savedDevices.first {
            coreDataManager.addNewReading(value: value, unit: unit, device: savedDevice)
        }
    }
    
    // MARK: - CBCentralManagerDelegate
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            print("✅ Bluetooth encendido")
            connectionStatus = "Bluetooth activado"
        case .poweredOff:
            print("❌ Bluetooth apagado")
            connectionStatus = "Bluetooth desactivado"
        case .unsupported:
            print("❌ Bluetooth no soportado")
            connectionStatus = "Bluetooth no soportado"
        case .unauthorized:
            print("❌ Bluetooth no autorizado")
            connectionStatus = "Bluetooth no autorizado"
        case .resetting:
            print("🔄 Bluetooth reiniciando")
            connectionStatus = "Bluetooth reiniciando"
        case .unknown:
            print("❓ Estado de Bluetooth desconocido")
            connectionStatus = "Estado desconocido"
        @unknown default:
            print("❓ Estado de Bluetooth desconocido")
            connectionStatus = "Estado desconocido"
        }
    }
    
    func startScanning() {
        if centralManager.state != .poweredOn {
            connectionStatus = "Bluetooth no disponible"
            return
        }
        
        discoveredDevices.removeAll()
        isScanning = true
        connectionStatus = "Escaneando dispositivos..."
        
        // Escanear por servicios de termómetro
        centralManager.scanForPeripherals(withServices: [thermometerServiceUUID], options: nil)
        
        // Parar escaneo después de 10 segundos (compatibilidad)
        DispatchQueue.main.asyncAfter(deadline: .now() + 10.0) {
            if self.isScanning {
                self.stopScanning()
            }
        }
        
        print("🔍 Iniciando escaneo BLE...")
    }
    
    func stopScanning() {
        centralManager.stopScan()
        isScanning = false
        connectionStatus = "Escaneo detenido"
        print("⏹️ Escaneo detenido")
    }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        // Evitar duplicados
        if !discoveredDevices.contains(where: { $0.identifier == peripheral.identifier }) {
            discoveredDevices.append(peripheral)
            print("📱 Dispositivo encontrado: \(peripheral.name ?? "Sin nombre") - RSSI: \(RSSI)")
        }
    }
    
    func connectToDevice(_ device: CBPeripheral) {
        connectedDevice = device
        connectionStatus = "Conectando..."
        centralManager.connect(device, options: nil)
    }
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        isConnected = true
        connectionStatus = "Conectado"
        peripheral.delegate = self
        peripheral.discoverServices([thermometerServiceUUID])
        print("✅ Conectado a: \(peripheral.name ?? "dispositivo")")
    }
    
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        isConnected = false
        connectionStatus = "Error de conexión"
        print("❌ Error conectando: \(error?.localizedDescription ?? "desconocido")")
    }
    
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        isConnected = false
        connectedDevice = nil
        connectionStatus = "Desconectado"
        
        // Actualizar estado del dispositivo en Core Data
        updateDeviceConnectionStatus(connected: false)
        
        print("🔌 Dispositivo desconectado")
    }
    
    func disconnectDevice() {
        if let device = connectedDevice {
            centralManager.cancelPeripheralConnection(device)
        }
        updateDeviceConnectionStatus(connected: false)
    }
    
    private func updateDeviceConnectionStatus(connected: Bool) {
        DispatchQueue.main.async {
            for device in self.coreDataManager.savedDevices {
                device.isConnected = connected
                if !connected {
                    device.lastSeen = Date()
                }
            }
            self.coreDataManager.saveContext()
        }
    }
    
    // MARK: - CBPeripheralDelegate
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error = error {
            print("❌ Error descubriendo servicios: \(error.localizedDescription)")
            return
        }
        
        guard let services = peripheral.services else { return }
        
        for service in services {
            print("🎯 Servicio encontrado: \(service.uuid)")
            if service.uuid == thermometerServiceUUID {
                peripheral.discoverCharacteristics([temperatureCharacteristicUUID], for: service)
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let error = error {
            print("❌ Error descubriendo características: \(error.localizedDescription)")
            return
        }
        
        guard let characteristics = service.characteristics else { return }
        
        for characteristic in characteristics {
            print("🎯 Característica encontrada: \(characteristic.uuid)")
            if characteristic.uuid == temperatureCharacteristicUUID {
                // Suscribirse para notificaciones
                peripheral.setNotifyValue(true, for: characteristic)
                connectionStatus = "Recibiendo datos..."
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        if let error = error {
            print("❌ Error leyendo característica: \(error.localizedDescription)")
            return
        }
        
        if characteristic.uuid == temperatureCharacteristicUUID {
            // En una app real, aquí procesarías los bytes del termómetro
            // Por ahora simulamos datos para pruebas
            let simulatedTemperature = Double.random(in: 22.0...26.0)
            temperatureValue = simulatedTemperature
            
            print("🌡️ Temperatura recibida: \(simulatedTemperature)°C")
            
            // ✅ GUARDAR AUTOMÁTICAMENTE EN CORE DATA (dispositivo real)
            saveTemperatureReading(value: simulatedTemperature, unit: "C", isSimulated: false)
            
            // Notificar a las vistas que hay un nuevo valor
            DispatchQueue.main.async {
                self.objectWillChange.send()
            }
        }
    }
    
    // MARK: - Simulación para desarrollo (COMPATIBLE)
    func startSimulatedDevice() {
        isConnected = true
        connectedDevice = nil // Es simulado
        connectionStatus = "Dispositivo simulado"
        
        print("🎮 Iniciando dispositivo simulado...")
        
        // Simular lecturas cada 3 segundos
        Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { timer in
            guard self.isConnected else {
                timer.invalidate()
                return
            }
            
            let randomTemp = Double.random(in: 22.0...28.0)
            self.temperatureValue = randomTemp
            print("🌡️ Lectura simulada: \(randomTemp)°C")
            
            // ✅ GUARDAR AUTOMÁTICAMENTE EN CORE DATA (dispositivo simulado)
            self.saveTemperatureReading(value: randomTemp, unit: "C", isSimulated: true)
            
            // Notificar cambios
            DispatchQueue.main.async {
                self.objectWillChange.send()
            }
        }
    }
    
    // Función para probar el sistema manualmente
    func addManualReading(value: Double, unit: String = "C") {
        saveTemperatureReading(value: value, unit: unit, isSimulated: true)
        temperatureValue = value
        print("📝 Lectura manual agregada: \(value)°\(unit)")
    }
}
