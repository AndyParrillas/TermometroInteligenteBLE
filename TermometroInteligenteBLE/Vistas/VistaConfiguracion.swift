//
//  SettingsView.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 11/25/25.
//

import SwiftUI
import CoreData

struct VistaConfiguracion: View {
    @EnvironmentObject var coreDataManager: CoreDataManager
    @Environment(\.managedObjectContext) private var viewContext
    @State private var unidadTemperatura: String = "C"
    @State private var umbralAlerta: Double = 30.0
    @State private var alertasActivadas: Bool = true
    @State private var guardadoAutomatico: Bool = true
    @State private var duracionEscaneo: Double = 30.0
    
    @State private var mostrarConfirmacionReset = false
    @State private var mostrarConfirmacionResetCompleto = false
    @State private var mostrarConfirmacionEmergencia = false
    @State private var mostrarConfirmacionNuclear = false
    @State private var mostrarAlertaExportar = false
    @State private var mensajeExportar = ""
    
    // Estado para forzar actualización
    @State private var refreshID = UUID()
    
    var body: some View {
        List {
            // Sección: Configuración de Temperatura
            Section(header: Text("CONFIGURACIÓN DE TEMPERATURA").font(.caption)) {
                Picker("Unidad de Medida", selection: $unidadTemperatura) {
                    Text("Celsius (°C)").tag("C")
                    Text("Fahrenheit (°F)").tag("F")
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.vertical, 4)
                
                VStack(alignment: .leading, spacing: 10) {
                    Text("Umbral de Alerta: \(String(format: "%.1f", umbralAlerta))°\(unidadTemperatura)")
                        .font(.subheadline)
                    
                    Slider(value: $umbralAlerta, in: 20...40, step: 0.5)
                        .accentColor(.orange)
                    
                    HStack {
                        Text("20°")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Spacer()
                        Text("40°")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                .padding(.vertical, 4)
                
                Toggle("Alertas Activadas", isOn: $alertasActivadas)
                    .toggleStyle(SwitchToggleStyle(tint: .orange))
            }
            
            // Sección: Configuración BLE
            Section(header: Text("CONFIGURACIÓN BLE").font(.caption)) {
                Toggle("Guardado Automático", isOn: $guardadoAutomatico)
                
                VStack(alignment: .leading, spacing: 10) {
                    Text("Duración de Escaneo: \(Int(duracionEscaneo)) segundos")
                        .font(.subheadline)
                    
                    Slider(value: $duracionEscaneo, in: 10...60, step: 5)
                        .accentColor(.blue)
                    
                    HStack {
                        Text("10s")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Spacer()
                        Text("60s")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                .padding(.vertical, 4)
            }
            
            // Sección: Gestión de Datos
            Section(header: Text("GESTIÓN DE DATOS").font(.caption)) {
                // Información de estado
                VStack(alignment: .leading, spacing: 4) {
                    Text("Estado actual:")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("Lecturas: \(coreDataManager.savedReadings.count)")
                        .font(.caption)
                        .foregroundColor(coreDataManager.savedReadings.isEmpty ? .red : .green)
                    Text("Dispositivos: \(coreDataManager.savedDevices.count)")
                        .font(.caption)
                        .foregroundColor(coreDataManager.savedDevices.isEmpty ? .red : .green)
                }
                .padding(.vertical, 4)
                
                HStack {
                    Text("Lecturas Totales")
                    Spacer()
                    Text("\(coreDataManager.savedReadings.count)")
                        .foregroundColor(.gray)
                }
                .id("lecturas-\(coreDataManager.savedReadings.count)-\(refreshID)")
                
                HStack {
                    Text("Dispositivos")
                    Spacer()
                    Text("\(coreDataManager.savedDevices.count)")
                        .foregroundColor(.gray)
                }
                .id("dispositivos-\(coreDataManager.savedDevices.count)-\(refreshID)")
                
                Button(action: exportarDatos) {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundColor(.blue)
                        Text("Exportar Datos")
                            .foregroundColor(.blue)
                    }
                }
                
                // BOTÓN LIMPIAR HISTORIAL (SOLO DATOS)
                Button(action: {
                    print("🔄 Botón Limpiar Historial presionado")
                    debugComplete()
                    mostrarConfirmacionReset = true
                }) {
                    HStack {
                        Image(systemName: "trash")
                            .foregroundColor(.orange)
                        Text("Limpiar Historial de Datos")
                            .foregroundColor(.orange)
                    }
                }
                
                // BOTÓN BORRAR TODO (DATOS + CONFIGURACIÓN)
                Button(action: {
                    print("💥 Botón Borrar Todo presionado")
                    debugComplete()
                    mostrarConfirmacionResetCompleto = true
                }) {
                    HStack {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                        Text("Borrar Todo (Factory Reset)")
                            .foregroundColor(.red)
                    }
                }
            }
            
            // Sección: DEBUG (Temporal)
            Section(header: Text("DEBUG").font(.caption)) {
                Button(action: {
                    print("🔧 Botón Debug manual")
                    debugComplete()
                }) {
                    HStack {
                        Image(systemName: "ladybug.fill")
                            .foregroundColor(.purple)
                        Text("Debug Manual")
                            .foregroundColor(.purple)
                    }
                }
                
                Button(action: {
                    print("🧪 Agregar datos de prueba")
                    coreDataManager.addSampleDevices()
                    actualizarDatos()
                    refreshID = UUID()
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.green)
                        Text("Agregar Datos Demo")
                            .foregroundColor(.green)
                    }
                }
                
                Button(action: {
                    print("🚨 Botón Emergencia presionado")
                    debugComplete()
                    mostrarConfirmacionEmergencia = true
                }) {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text("Borrado de Emergencia")
                            .foregroundColor(.red)
                    }
                }
                
                // BOTÓN BORRADO NUCLEAR
                Button(action: {
                    print("💣 Botón Nuclear presionado")
                    debugComplete()
                    mostrarConfirmacionNuclear = true
                }) {
                    HStack {
                        Image(systemName: "atom")
                            .foregroundColor(.red)
                        Text("Borrado Nuclear (BD Completa)")
                            .foregroundColor(.red)
                    }
                }
            }
            
            // Sección: Información
            Section(header: Text("INFORMACIÓN").font(.caption)) {
                HStack {
                    Text("Versión")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.gray)
                }
                
                HStack {
                    Text("Desarrollador")
                    Spacer()
                    Text("Andy")
                        .foregroundColor(.gray)
                }
            }
        }
        .listStyle(GroupedListStyle())
        .navigationBarTitle("Configuración")
        .id(refreshID)
        .onAppear {
            print("📱 VistaConfiguracion apareció")
            debugComplete()
            cargarConfiguracion()
            actualizarDatos()
        }
        // ✅ CORREGIDO: Guardar configuración automáticamente cuando cambian los valores
        .onChange(of: unidadTemperatura) { _ in
            guardarConfiguracion()
        }
        .onChange(of: umbralAlerta) { _ in
            guardarConfiguracion()
        }
        .onChange(of: alertasActivadas) { _ in
            guardarConfiguracion()
        }
        .onChange(of: guardadoAutomatico) { _ in
            guardarConfiguracion()
        }
        .onChange(of: duracionEscaneo) { _ in
            guardarConfiguracion()
        }
        // Escuchar cambios en los datos
        .onChange(of: coreDataManager.savedReadings.count) { _ in
            print("📊 VistaConfiguracion detectó cambio en lecturas: \(coreDataManager.savedReadings.count)")
            refreshID = UUID()
        }
        .onChange(of: coreDataManager.savedDevices.count) { _ in
            print("📱 VistaConfiguracion detectó cambio en dispositivos: \(coreDataManager.savedDevices.count)")
            refreshID = UUID()
        }
        // Alerta para Limpiar Historial (solo datos)
        .alert(isPresented: $mostrarConfirmacionReset) {
            Alert(
                title: Text("Limpiar Historial de Datos"),
                message: Text("¿Estás seguro de que quieres eliminar todas las lecturas y dispositivos?\n\n• Se borrarán todas las temperaturas medidas\n• Se borrarán los dispositivos guardados\n• Se mantendrá tu configuración actual"),
                primaryButton: .destructive(Text("Limpiar Historial")) {
                    print("🗑️ Confirmado borrar solo datos")
                    limpiarHistorialDatos()
                },
                secondaryButton: .cancel(Text("Cancelar")) {
                    print("❌ Cancelado borrar datos")
                }
            )
        }
        // Alerta para Borrar Todo (datos + configuración)
        .alert(isPresented: $mostrarConfirmacionResetCompleto) {
            Alert(
                title: Text("⚠️ BORRAR TODO"),
                message: Text("¿Estás seguro de que quieres eliminar TODOS los datos y la configuración?\n\n• Se borrarán todas las temperaturas medidas\n• Se borrarán los dispositivos guardados\n• Se reseteará toda tu configuración\n• La app volverá a estado inicial"),
                primaryButton: .destructive(Text("Borrar Todo")) {
                    print("💥 Confirmado borrar TODO")
                    borrarTodoCompleto()
                },
                secondaryButton: .cancel(Text("Cancelar")) {
                    print("❌ Cancelado borrar todo")
                }
            )
        }
        // Alerta para Borrado de Emergencia
        .alert(isPresented: $mostrarConfirmacionEmergencia) {
            Alert(
                title: Text("🚨 BORRADO DE EMERGENCIA"),
                message: Text("¿Usar método de emergencia para borrar datos?\n\nEste método borra directamente en la base de datos sin pasar por CoreDataManager."),
                primaryButton: .destructive(Text("Borrar Emergencia")) {
                    print("🚨 Confirmado borrado de emergencia")
                    limpiarHistorialDatosEMERGENCY()
                },
                secondaryButton: .cancel(Text("Cancelar")) {
                    print("❌ Cancelado borrado emergencia")
                }
            )
        }
        // Alerta para Borrado Nuclear
        .alert(isPresented: $mostrarConfirmacionNuclear) {
            Alert(
                title: Text("💣 BORRADO NUCLEAR"),
                message: Text("¿Eliminar COMPLETAMENTE la base de datos?\n\n• Se borrará el archivo físico de la BD\n• Todos los datos se perderán permanentemente\n• La app se reiniciará desde CERO\n\n⚠️ ADVERTENCIA: Esto no se puede deshacer"),
                primaryButton: .destructive(Text("Ejecutar Borrado Nuclear")) {
                    print("💣 Confirmado borrado nuclear")
                    ejecutarBorradoNuclear()
                },
                secondaryButton: .cancel(Text("Cancelar")) {
                    print("❌ Cancelado borrado nuclear")
                }
            )
        }
        .alert(isPresented: $mostrarAlertaExportar) {
            Alert(
                title: Text("Exportación Completada"),
                message: Text(mensajeExportar),
                dismissButton: .default(Text("OK"))
            )
        }
    }
    
    // FUNCIÓN DE DEBUG COMPLETA
    private func debugComplete() {
        print("=== 🐛 DEBUG COMPLETO ===")
        
        // 1. Verificar instancia
        print("1. 📍 Instancia CoreDataManager:")
        print("   - Memoria: \(Unmanaged.passUnretained(coreDataManager).toOpaque())")
        print("   - Es shared: \(coreDataManager === CoreDataManager.shared)")
        
        // 2. Verificar datos en memoria
        print("2. 📊 Datos en memoria:")
        print("   - savedReadings: \(coreDataManager.savedReadings.count)")
        print("   - savedDevices: \(coreDataManager.savedDevices.count)")
        print("   - savedUsers: \(coreDataManager.savedUsers.count)")
        
        // 3. Llamar verificación de base de datos
        coreDataManager.verifyDatabaseState()
        
        // 4. Verificar UserDefaults
        print("4. ⚙️ UserDefaults:")
        print("   - unidadTemperatura: \(UserDefaults.standard.string(forKey: "unidadTemperatura") ?? "nil")")
        print("   - umbralAlerta: \(UserDefaults.standard.double(forKey: "umbralAlerta"))")
        
        print("=== 🐛 FIN DEBUG ===\n")
    }
    
    private func cargarConfiguracion() {
        if let unidadGuardada = UserDefaults.standard.string(forKey: "unidadTemperatura") {
            unidadTemperatura = unidadGuardada
        }
        umbralAlerta = UserDefaults.standard.double(forKey: "umbralAlerta")
        if umbralAlerta == 0 { umbralAlerta = 30.0 }
        
        alertasActivadas = UserDefaults.standard.bool(forKey: "alertasActivadas")
        guardadoAutomatico = UserDefaults.standard.bool(forKey: "guardadoAutomatico")
        
        duracionEscaneo = UserDefaults.standard.double(forKey: "duracionEscaneo")
        if duracionEscaneo == 0 { duracionEscaneo = 30.0 }
        
        print("⚙️ Configuración cargada")
    }
    
    // ✅ CORREGIDO: Esta función SOLO guarda configuración, NO crea datos
    private func guardarConfiguracion() {
        UserDefaults.standard.set(unidadTemperatura, forKey: "unidadTemperatura")
        UserDefaults.standard.set(umbralAlerta, forKey: "umbralAlerta")
        UserDefaults.standard.set(alertasActivadas, forKey: "alertasActivadas")
        UserDefaults.standard.set(guardadoAutomatico, forKey: "guardadoAutomatico")
        UserDefaults.standard.set(duracionEscaneo, forKey: "duracionEscaneo")
        print("⚙️ Configuración guardada (SOLO preferencias)")
    }
    
    private func actualizarDatos() {
        print("🔄 Actualizando datos en VistaConfiguracion...")
        coreDataManager.fetchReadings()
        coreDataManager.fetchDevices()
        coreDataManager.fetchUsers()
    }
    
    private func exportarDatos() {
        let cantidad = coreDataManager.savedReadings.count
        if cantidad == 0 {
            mensajeExportar = "No hay datos para exportar."
        } else {
            mensajeExportar = "Se exportaron \(cantidad) lecturas. Los datos están listos en la consola."
            
            var textoCSV = "Fecha,Hora,Temperatura,Unidad,Bateria\n"
            let formateadorFecha = DateFormatter()
            formateadorFecha.dateFormat = "yyyy-MM-dd,HH:mm:ss"
            
            for lectura in coreDataManager.savedReadings {
                let fecha = lectura.timestamp ?? Date()
                let textoFecha = formateadorFecha.string(from: fecha)
                let valorTemp = String(format: "%.1f", lectura.value)
                let unidad = lectura.unit ?? unidadTemperatura
                let bateria = "\(lectura.batteryLevel)%"
                
                textoCSV += "\(textoFecha),\(valorTemp),\(unidad),\(bateria)\n"
            }
            
            print("=== DATOS EXPORTADOS ===\n\(textoCSV)")
        }
        mostrarAlertaExportar = true
    }
    
    // BORRAR SOLO DATOS (mantener configuración) - MÉTODO NORMAL
    private func limpiarHistorialDatos() {
        print("🧹 INICIANDO limpiarHistorialDatos() - SOLO DATOS")
        debugComplete() // Debug ANTES
        
        // Llamar al CoreDataManager para borrar solo datos
        coreDataManager.deleteAllData()
        
        // Forzar actualización de la UI
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            print("🔄 Verificando después de borrar...")
            self.debugComplete() // Debug DESPUÉS
            
            self.actualizarDatos()
            self.refreshID = UUID()
            
            // Verificar nuevamente después de más tiempo
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                print("🔄 Verificación final...")
                self.debugComplete() // Debug FINAL
            }
            
            // Mostrar mensaje de éxito
            self.mensajeExportar = "Historial de datos borrado. Verifica consola para detalles."
            self.mostrarAlertaExportar = true
        }
    }
    
    // BORRAR TODO (datos + configuración)
    private func borrarTodoCompleto() {
        print("💥 INICIANDO borrarTodoCompleto() - DATOS + CONFIGURACIÓN")
        debugComplete() // Debug ANTES
        
        // 1. Borrar datos de Core Data
        coreDataManager.deleteAllData()
        
        // 2. Borrar toda la configuración de UserDefaults
        if let bundleID = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleID)
            UserDefaults.standard.synchronize()
        }
        
        // 3. Resetear variables de estado a valores por defecto
        unidadTemperatura = "C"
        umbralAlerta = 30.0
        alertasActivadas = true
        guardadoAutomatico = true
        duracionEscaneo = 30.0
        
        // Forzar actualización de la UI
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            print("🔄 Verificando después de borrar TODO...")
            self.debugComplete() // Debug DESPUÉS
            
            self.actualizarDatos()
            self.refreshID = UUID()
            
            // Mostrar mensaje de éxito
            self.mensajeExportar = "Todos los datos y configuración han sido borrados. La app se ha reiniciado."
            self.mostrarAlertaExportar = true
        }
    }
    
    // 🚨 MÉTODO DE EMERGENCIA - Borrado manual directo a la base de datos
    private func limpiarHistorialDatosEMERGENCY() {
        print("🚨 INICIANDO MÉTODO DE EMERGENCIA - Borrado manual directo")
        debugComplete() // Debug ANTES
        
        let context = coreDataManager.container.viewContext
        
        do {
            // BORRAR LECTURAS manualmente
            let readingsRequest: NSFetchRequest<TemperatureReading> = TemperatureReading.fetchRequest()
            let readings = try context.fetch(readingsRequest)
            print("🗑️ EMERGENCIA - Encontradas \(readings.count) lecturas para borrar")
            
            for (index, reading) in readings.enumerated() {
                context.delete(reading)
                if index < 3 {
                    print("   - Borrando lectura: \(reading.value)°\(reading.unit ?? "C") - \(reading.timestamp ?? Date())")
                }
            }
            
            // BORRAR DISPOSITIVOS manualmente
            let devicesRequest: NSFetchRequest<BLEDevice> = BLEDevice.fetchRequest()
            let devices = try context.fetch(devicesRequest)
            print("🗑️ EMERGENCIA - Encontrados \(devices.count) dispositivos para borrar")
            
            for device in devices {
                context.delete(device)
                print("   - Borrando dispositivo: \(device.name ?? "Sin nombre") - \(device.uuid ?? "Sin UUID")")
            }
            
            // GUARDAR CAMBIOS
            try context.save()
            print("💾 EMERGENCIA - Contexto guardado exitosamente")
            
            // ACTUALIZAR MANUALMENTE sin depender de CoreDataManager
            DispatchQueue.main.async {
                print("🔄 EMERGENCIA - Actualizando manualmente...")
                
                // 1. Limpiar arrays manualmente
                self.coreDataManager.savedReadings.removeAll()
                self.coreDataManager.savedDevices.removeAll()
                
                // 2. Forzar notificación manual
                self.coreDataManager.objectWillChange.send()
                
                // 3. Recargar datos manualmente
                self.coreDataManager.fetchReadings()
                self.coreDataManager.fetchDevices()
                
                // 4. Forzar actualización de UI
                self.actualizarDatos()
                self.refreshID = UUID()
                
                // Debug DESPUÉS
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    print("🔄 EMERGENCIA - Verificación después de borrar...")
                    self.debugComplete()
                    
                    self.mensajeExportar = "✅ Borrado de emergencia completado. Verifica consola."
                    self.mostrarAlertaExportar = true
                }
            }
            
        } catch {
            print("❌ ERROR en borrado de emergencia: \(error)")
            print("❌ Detalles: \(error.localizedDescription)")
            
            self.mensajeExportar = "❌ Error en borrado de emergencia: \(error.localizedDescription)"
            self.mostrarAlertaExportar = true
        }
    }
    
    // 💣 BORRADO NUCLEAR - Elimina el archivo físico de la base de datos
    private func ejecutarBorradoNuclear() {
        print("💣 INICIANDO BORRADO NUCLEAR DESDE VISTACONFIGURACION")
        debugComplete() // Debug ANTES
        
        // Ejecutar borrado nuclear
        coreDataManager.nuclearReset()
        
        // Forzar actualización completa
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            print("🔄 Verificando después de borrado nuclear...")
            self.debugComplete() // Debug DESPUÉS
            
            self.actualizarDatos()
            self.refreshID = UUID()
            
            // Resetear configuración también
            self.unidadTemperatura = "C"
            self.umbralAlerta = 30.0
            self.alertasActivadas = true
            self.guardadoAutomatico = true
            self.duracionEscaneo = 30.0
            
            self.mensajeExportar = "💣 Borrado nuclear completado. Base de datos eliminada completamente."
            self.mostrarAlertaExportar = true
        }
    }
}

struct VistaConfiguracion_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            VistaConfiguracion()
                .environmentObject(CoreDataManager.shared)
        }
    }
}
