//
//  BLEScannView.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 11/25/25.
//

import SwiftUI
import UIKit

struct BLEScanView: View {
    @StateObject private var bleManager = BLEManager()
    @EnvironmentObject var coreDataManager: CoreDataManager
    @Environment(\.presentationMode) var presentationMode
    
    @State private var showSaveConfirmation = false
    @State private var showTemperatureAlert = false
    @State private var currentAlertTemperature: Double = 0.0
    @State private var showHistoryView = false
    
    // Leer configuración desde UserDefaults
    private var alertsEnabled: Bool {
        UserDefaults.standard.bool(forKey: "alertasActivadas")
    }
    
    private var alertThreshold: Double {
        let threshold = UserDefaults.standard.double(forKey: "umbralAlerta")
        return threshold == 0 ? 30.0 : threshold
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Header con estado
            headerView
            
            // Botones de control principales
            controlButtonsView
            
            // Botones de configuración
            configButtonsView
            
            // Lista de dispositivos
            devicesListView
            
            Spacer()
            
            // Información para el usuario
            infoView
        }
        .navigationTitle("Conexión BLE")
        .onAppear {
            // Ya no necesitamos setupBLEManager()
            // Los datos se sincronizan automáticamente via CoreDataManager.shared
        }
        .onDisappear {
            cleanup()
        }
        .alert(isPresented: $showSaveConfirmation) {
            Alert(
                title: Text("Lectura Guardada"),
                message: Text("La lectura se ha guardado en Core Data correctamente"),
                dismissButton: .default(Text("OK"))
            )
        }
        .alert(isPresented: $showTemperatureAlert) {
            Alert(
                title: Text("⚠️ Alerta de Temperatura Alta"),
                message: Text("La temperatura \(String(format: "%.1f", currentAlertTemperature))°C ha superado el umbral de \(String(format: "%.1f", alertThreshold))°C"),
                dismissButton: .default(Text("OK"))
            )
        }
        .onChange(of: bleManager.temperatureValue) { newValue in
            checkTemperatureAlert(value: newValue)
        }
        // Sheet para historial
        .sheet(isPresented: $showHistoryView) {
            HistoryView()
                .environmentObject(coreDataManager)
        }
    }
    
    // MARK: - Componentes de la Vista
    
    private var headerView: some View {
        VStack(spacing: 10) {
            HStack {
                Circle()
                    .fill(bleManager.isConnected ? Color.green : Color.red)
                    .frame(width: 12, height: 12)
                Text(bleManager.connectionStatus)
                    .font(.headline)
                Spacer()
                
                if alertsEnabled {
                    Image(systemName: "bell.fill")
                        .foregroundColor(.orange)
                        .font(.caption)
                }
            }
            
            if bleManager.isConnected {
                VStack(spacing: 8) {
                    Text("Temperatura Actual")
                        .font(.caption)
                        .foregroundColor(.gray)
                    
                    Text(String(format: "%.1f°C", bleManager.temperatureValue))
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(temperatureColor(bleManager.temperatureValue))
                    
                    // Indicador de alerta
                    if alertsEnabled && bleManager.temperatureValue > alertThreshold {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text("ALERTA: Supera \(String(format: "%.1f", alertThreshold))°C")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.red)
                        }
                        .padding(8)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(6)
                    }
                    
                    // Indicador de guardado
                    if !bleManager.lastSavedTime.isEmpty {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Guardado: \(bleManager.lastSavedTime)")
                                .font(.caption2)
                                .foregroundColor(.green)
                        }
                        .padding(6)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(6)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
        .padding(.horizontal)
    }
    
    private var controlButtonsView: some View {
        HStack(spacing: 15) {
            // Botón Escanear/Detener
            Button {
                if bleManager.isScanning {
                    bleManager.stopScanning()
                } else {
                    bleManager.startScanning()
                }
            } label: {
                VStack {
                    Image(systemName: bleManager.isScanning ? "stop.circle.fill" : "play.circle.fill")
                        .font(.title2)
                    Text(bleManager.isScanning ? "Detener" : "Escanear")
                        .font(.caption)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(bleManager.isScanning ? Color.orange : Color.blue)
                .cornerRadius(8)
            }
            
            // Botón Simular
            Button {
                bleManager.startSimulatedDevice()
            } label: {
                VStack {
                    Image(systemName: "testtube.2")
                        .font(.title2)
                    Text("Simular")
                        .font(.caption)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.green)
                .cornerRadius(8)
            }
            
            // Botón Desconectar
            Button {
                bleManager.disconnectDevice()
            } label: {
                VStack {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                    Text("Desconectar")
                        .font(.caption)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red)
                .cornerRadius(8)
            }
        }
        .padding(.horizontal)
    }
    
    private var configButtonsView: some View {
        HStack(spacing: 15) {
            // Botón Historial
            Button {
                showHistoryView = true
            } label: {
                VStack {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.title2)
                    Text("Historial")
                        .font(.caption)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(8)
            }
            
            // Botón Lectura Manual
            Button {
                addManualReading()
            } label: {
                VStack {
                    Image(systemName: "plus.circle")
                        .font(.title2)
                    Text("Lectura Manual")
                        .font(.caption)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.purple)
                .cornerRadius(8)
            }
        }
        .padding(.horizontal)
    }
    
    private var devicesListView: some View {
        Group {
            if bleManager.isScanning {
                if bleManager.discoveredDevices.isEmpty {
                    VStack {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Buscando dispositivos BLE...")
                            .foregroundColor(.gray)
                            .padding(.top)
                    }
                    .frame(height: 150)
                } else {
                    VStack {
                        Text("Dispositivos Encontrados (\(bleManager.discoveredDevices.count))")
                            .font(.headline)
                            .padding(.top)
                        
                        List(bleManager.discoveredDevices, id: \.identifier) { device in
                            Button {
                                bleManager.connectToDevice(device)
                            } label: {
                                HStack {
                                    Image(systemName: "thermometer")
                                        .foregroundColor(.blue)
                                    VStack(alignment: .leading) {
                                        Text(device.name ?? "Dispositivo Desconocido")
                                            .font(.headline)
                                        Text(String(device.identifier.uuidString.prefix(8)))
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                    Spacer()
                                    Image(systemName: "wave.3.right")
                                        .foregroundColor(.blue)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        .frame(height: 200)
                    }
                }
            }
        }
    }
    
    private var infoView: some View {
        VStack(spacing: 8) {
            Text("💡 Modo de Pruebas")
                .font(.headline)
            Text("Usa 'Simular' para probar sin dispositivo físico. Las lecturas se guardan automáticamente en Core Data.")
                .font(.caption)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            
            // Información sobre funcionalidades
            HStack {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.caption2)
                    .foregroundColor(.blue)
                Text("Historial: Consulta lecturas anteriores")
                    .font(.caption2)
                    .foregroundColor(.blue)
            }
            
            if alertsEnabled {
                Text("🔔 Alertas activas a \(String(format: "%.1f", alertThreshold))°C")
                    .font(.caption2)
                    .foregroundColor(.orange)
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(10)
        .padding(.horizontal)
    }
    
    // MARK: - Funciones
    
    private func addManualReading() {
        let manualTemp = Double.random(in: 20.0...35.0)
        bleManager.addManualReading(value: manualTemp)
        checkTemperatureAlert(value: manualTemp)
        showSaveConfirmation = true
    }
    
    private func checkTemperatureAlert(value: Double) {
        guard alertsEnabled else { return }
        
        if value > alertThreshold {
            currentAlertTemperature = value
            showTemperatureAlert = true
        }
    }
    
    private func cleanup() {
        bleManager.stopScanning()
        bleManager.disconnectDevice()
    }
    
    private func temperatureColor(_ temp: Double) -> Color {
        switch temp {
        case ..<20: return .blue
        case 20..<25: return .green
        case 25..<30: return .orange
        default: return .red
        }
    }
}
