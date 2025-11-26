//
//  HistoryView.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 11/25/25.
//

import SwiftUI
import CoreData

struct HistoryView: View {
    @EnvironmentObject var coreDataManager: CoreDataManager
    @Environment(\.presentationMode) var presentationMode
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var showingDeleteAlert = false
    @State private var readingToDelete: TemperatureReading?
    @State private var selectedFilter: ReadingFilter = .all
    
    enum ReadingFilter: String, CaseIterable {
        case all = "Todas"
        case today = "Hoy"
        case week = "Esta Semana"
        case highTemp = "Alertas (>30°C)"
    }
    
    // Computed property para filtrar lecturas
    private var filteredReadings: [TemperatureReading] {
        let currentReadings = coreDataManager.savedReadings
        
        switch selectedFilter {
        case .all:
            return Array(currentReadings)
        case .today:
            let today = Calendar.current.startOfDay(for: Date())
            return currentReadings.filter { ($0.timestamp ?? Date()) >= today }
        case .week:
            let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
            return currentReadings.filter { ($0.timestamp ?? Date()) >= weekAgo }
        case .highTemp:
            return currentReadings.filter { $0.value > 30.0 }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Filtros
                filterPicker
                
                // Lista de lecturas
                Group {
                    if filteredReadings.isEmpty {
                        emptyStateView
                    } else {
                        readingsListView
                    }
                }
            }
            .navigationTitle("📊 Historial de Lecturas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cerrar") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarLeading) {
                    if !filteredReadings.isEmpty {
                        EditButton()
                    }
                }
            }
            .alert(isPresented: $showingDeleteAlert) {
                Alert(
                    title: Text("Eliminar Lectura"),
                    message: Text("¿Estás seguro de que quieres eliminar esta lectura?"),
                    primaryButton: .destructive(Text("Eliminar")) {
                        if let reading = readingToDelete {
                            deleteReading(reading)
                        }
                    },
                    secondaryButton: .cancel(Text("Cancelar"))
                )
            }
        }
        .onAppear {
            // Actualizar las lecturas cuando aparece la vista
            coreDataManager.fetchReadings()
        }
    }
    
    private var filterPicker: some View {
        Picker("Filtro", selection: $selectedFilter) {
            ForEach(ReadingFilter.allCases, id: \.self) { filter in
                Text(filter.rawValue).tag(filter)
            }
        }
        .pickerStyle(SegmentedPickerStyle())
        .padding()
        .background(Color(.systemGray6))
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text(emptyStateTitle)
                .font(.title2)
                .foregroundColor(.gray)
            
            Text(emptyStateMessage)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var emptyStateTitle: String {
        switch selectedFilter {
        case .all:
            return "No hay lecturas registradas"
        case .today:
            return "No hay lecturas hoy"
        case .week:
            return "No hay lecturas esta semana"
        case .highTemp:
            return "No hay alertas de temperatura"
        }
    }
    
    private var emptyStateMessage: String {
        switch selectedFilter {
        case .all:
            return "Las lecturas de temperatura aparecerán aquí automáticamente"
        case .today:
            return "No se han registrado lecturas hoy"
        case .week:
            return "No se han registrado lecturas en los últimos 7 días"
        case .highTemp:
            return "No hay lecturas que superen los 30°C"
        }
    }
    
    private var readingsListView: some View {
        List {
            ForEach(filteredReadings, id: \.objectID) { reading in
                ReadingRow(reading: reading)
                    .contextMenu {
                        Button(action: {
                            readingToDelete = reading
                            showingDeleteAlert = true
                        }) {
                            Label("Eliminar", systemImage: "trash")
                        }
                    }
            }
            .onDelete(perform: deleteReadings)
        }
        .listStyle(PlainListStyle())
    }

    private func deleteReadings(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                let reading = filteredReadings[index]
                viewContext.delete(reading)
            }
            coreDataManager.saveContext()
            coreDataManager.fetchReadings()
        }
    }

    private func deleteReading(_ reading: TemperatureReading) {
        withAnimation {
            viewContext.delete(reading)
            coreDataManager.saveContext()
            coreDataManager.fetchReadings()
        }
    }
}

struct ReadingRow: View {
    let reading: TemperatureReading
    
    var body: some View {
        HStack(spacing: 15) {
            // Indicador de temperatura
            temperatureIcon
            
            // Información de la lectura
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("\(reading.value, specifier: "%.1f")°\(reading.unit ?? "C")")
                        .font(.headline)
                        .foregroundColor(temperatureColor)
                    
                    if reading.value > 30.0 {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                if let timestamp = reading.timestamp {
                    Text(formatDate(timestamp))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(formatTime(timestamp))
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
                
                if let device = reading.device {
                    Text(device.name ?? "Dispositivo desconocido")
                        .font(.caption2)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
            
            // Nivel de batería si está disponible
            if reading.batteryLevel > 0 {
                VStack(alignment: .trailing, spacing: 4) {
                    Image(systemName: batteryIconName)
                        .foregroundColor(batteryColor)
                        .font(.caption)
                    
                    Text("\(reading.batteryLevel)%")
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
            }
        }
        .padding(.vertical, 8)
    }
    
    private var temperatureIcon: some View {
        ZStack {
            Circle()
                .fill(temperatureColor.opacity(0.2))
                .frame(width: 40, height: 40)
            
            Image(systemName: iconName)
                .foregroundColor(temperatureColor)
                .font(.system(size: 18, weight: .medium))
        }
    }
    
    private var temperatureColor: Color {
        switch reading.value {
        case ..<20: return .blue
        case 20..<25: return .green
        case 25..<30: return .orange
        default: return .red
        }
    }
    
    private var iconName: String {
        switch reading.value {
        case ..<20: return "snowflake"
        case 20..<25: return "thermometer.low"
        case 25..<30: return "thermometer.medium"
        default: return "flame"
        }
    }
    
    private var batteryIconName: String {
        switch reading.batteryLevel {
        case 0...20: return "battery.0"
        case 21...50: return "battery.25"
        case 51...80: return "battery.50"
        case 81...95: return "battery.75"
        default: return "battery.100"
        }
    }
    
    private var batteryColor: Color {
        switch reading.batteryLevel {
        case 0...20: return .red
        case 21...50: return .orange
        default: return .green
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "es_ES")
        return formatter.string(from: date)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "es_ES")
        return formatter.string(from: date)
    }
}
