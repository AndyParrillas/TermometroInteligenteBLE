//
//  ContentView.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 10/21/25.
//
import SwiftUI

// MARK: - Content View Principal
struct ContentView: View {
    @EnvironmentObject var coreDataManager: CoreDataManager
    @State private var refreshID = UUID()
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Image(systemName: "thermometer")
                    .font(.system(size: 60))
                    .foregroundColor(.blue)
                
                Text("Termómetro Inteligente BLE")
                    .font(.title2)
                    .fontWeight(.bold)
                
                // Estadísticas - ACTUALIZADAS AUTOMÁTICAMENTE
                VStack(spacing: 10) {
                    HStack {
                        Text("Usuarios:")
                        Spacer()
                        Text("\(coreDataManager.savedUsers.count)")
                            .foregroundColor(.blue)
                    }
                    
                    HStack {
                        Text("Dispositivos:")
                        Spacer()
                        Text("\(coreDataManager.savedDevices.count)")
                            .foregroundColor(coreDataManager.savedDevices.count > 0 ? .green : .red)
                    }
                    
                    HStack {
                        Text("Lecturas:")
                        Spacer()
                        Text("\(coreDataManager.savedReadings.count)")
                            .foregroundColor(coreDataManager.savedReadings.count > 0 ? .green : .orange)
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
                .id("stats-\(coreDataManager.savedReadings.count)-\(refreshID)")
                
                // Navegación
                VStack(spacing: 15) {
                    NavigationLink(destination: BLEScanView().environmentObject(coreDataManager)) {
                        HStack {
                            Image(systemName: "link")
                                .foregroundColor(.purple)
                            Text("Conexión BLE")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.purple)
                        }
                        .padding()
                        .background(Color.purple.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    NavigationLink(destination: TemperatureChartView(readings: coreDataManager.savedReadings).environmentObject(coreDataManager)) {
                        HStack {
                            Image(systemName: "chart.bar")
                                .foregroundColor(.blue)
                            Text("Ver Dashboard de Temperatura")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.blue)
                        }
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    NavigationLink(destination: DeviceListView().environmentObject(coreDataManager)) {
                        HStack {
                            Image(systemName: "list.bullet")
                                .foregroundColor(.green)
                            Text("Gestionar Dispositivos")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.green)
                        }
                        .padding()
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    NavigationLink(destination: VistaConfiguracion().environmentObject(coreDataManager)) {
                        HStack {
                            Image(systemName: "gearshape")
                                .foregroundColor(.gray)
                            Text("Configuración")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.gray)
                        }
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
                .padding(.horizontal)
                .foregroundColor(.primary)
                
                Spacer()
                
                // Botones de acción rápida
                VStack(spacing: 10) {
                    Button(action: {
                        print("🔄 Forzando actualización manual...")
                        coreDataManager.forceRefreshAllViews()
                        refreshID = UUID()
                    }) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Actualizar Datos")
                        }
                        .foregroundColor(.blue)
                        .padding(8)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    // Información de versión
                    VStack(spacing: 5) {
                        Text("Estado: BLE Integrado ✅")
                            .font(.caption)
                            .foregroundColor(.green)
                        Text("Lecturas: \(coreDataManager.savedReadings.count) | Dispositivos: \(coreDataManager.savedDevices.count)")
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                    .padding(.top)
                }
                .padding(.bottom)
            }
            .padding()
            .navigationTitle("Inicio")
            .onAppear {
                print("🏠 ContentView apareció - Cargando datos...")
                coreDataManager.fetchAllData()
            }
            // Escuchar cuando los datos se borran
            .onChange(of: coreDataManager.dataWasCleared) { _ in
                print("🔄 ContentView detectó que los datos fueron borrados")
                refreshID = UUID()
                coreDataManager.fetchAllData()
            }
            // Escuchar cambios en los datos
            .onChange(of: coreDataManager.savedReadings.count) { newCount in
                print("📊 ContentView - Nuevo conteo de lecturas: \(newCount)")
                refreshID = UUID()
            }
            .onChange(of: coreDataManager.savedDevices.count) { newCount in
                print("📱 ContentView - Nuevo conteo de dispositivos: \(newCount)")
                refreshID = UUID()
            }
        }
    }
}

// MARK: - Device List View (CORREGIDA)
struct DeviceListView: View {
    @EnvironmentObject var coreDataManager: CoreDataManager
    @State private var refreshID = UUID()
    
    // Formateador de fecha
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "es_ES")
        return formatter
    }()
    
    var body: some View {
        VStack {
            if coreDataManager.savedDevices.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "bluetooth")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    
                    Text("No hay dispositivos")
                        .font(.title2)
                        .foregroundColor(.gray)
                    
                    Text("Los dispositivos aparecerán aquí cuando se conecten via BLE")
                        .font(.caption)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding()
            } else {
                List {
                    // CORRECCIÓN: Cambié "savedbavices" por "savedDevices"
                    ForEach(coreDataManager.savedDevices, id: \.id) { device in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(device.name ?? "Dispositivo Desconocido")
                                .font(.headline)
                            
                            // CORRECCIÓN: Cambié "uid" por "uuid"
                            Text("UUID: \(device.uuid ?? "N/A")")
                                .font(.caption)
                                .foregroundColor(.gray)
                            
                            // CORRECCIÓN: Usé el formateador personalizado
                            Text("Última vez: \(device.lastSeen != nil ? dateFormatter.string(from: device.lastSeen!) : "Nunca")")
                                .font(.caption2)
                                .foregroundColor(.gray)
                        }
                        .padding(.vertical, 5)
                    }
                }
            }
        }
        .navigationTitle("Dispositivos")
        .id(refreshID)
        .onAppear {
            print("📱 DeviceListView apareció")
            coreDataManager.fetchDevices()
        }
        .onChange(of: coreDataManager.dataWasCleared) { _ in
            print("🔄 DeviceListView detectó borrado de datos")
            refreshID = UUID()
            coreDataManager.fetchDevices()
        }
    }
}

// MARK: - Previews
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(CoreDataManager.shared)
    }
}
