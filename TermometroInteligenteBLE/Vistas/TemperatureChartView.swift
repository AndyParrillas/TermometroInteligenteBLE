//
//  TemperatureChartView.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 11/25/25.
//
import SwiftUI

struct TemperatureChartView: View {
    var readings: [TemperatureReading]
    @State private var selectedTimeRange: TimeRange = .last24Hours
    
    enum TimeRange {
        case last24Hours, lastWeek, lastMonth
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Selector de rango de tiempo
                timeRangeSelector
                
                // Gráfico principal personalizado
                customTemperatureChart
                
                // Estadísticas
                statisticsView
                
                // Lista de lecturas
                readingsList
            }
            .padding()
        }
        .navigationTitle("Gráfico de Temperatura")
    }
    
    // MARK: - Componentes de la Vista
    
    private var timeRangeSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Rango de Tiempo")
                .font(.headline)
            
            HStack {
                Picker("", selection: $selectedTimeRange) {
                    Text("24 Horas").tag(TimeRange.last24Hours)
                    Text("1 Semana").tag(TimeRange.lastWeek)
                    Text("1 Mes").tag(TimeRange.lastMonth)
                }
                .pickerStyle(SegmentedPickerStyle())
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
    
    private var customTemperatureChart: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("📈 Gráfico de Temperaturas")
                    .font(.headline)
                Spacer()
                Text("\(filteredReadings.count) lecturas")
                    .font(.caption)
                    .foregroundColor(Color.gray)
            }
            
            if filteredReadings.isEmpty {
                emptyChartView
            } else {
                ZStack {
                    // Fondo del gráfico
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(.systemBackground))
                        .shadow(color: Color.gray.opacity(0.2), radius: 2)
                    
                    // Contenido del gráfico simplificado
                    chartContentSimplified
                }
                .frame(height: 200)
            }
        }
    }
    
    // VERSIÓN SIMPLIFICADA
    private var chartContentSimplified: some View {
        GeometryReader { geometry in
            ZStack {
                // Líneas de la grilla
                gridLinesSimplified(in: geometry)
                
                // Línea de temperatura
                temperaturePathSimplified(in: geometry)
                
                // Puntos de datos
                if !filteredReadings.isEmpty {
                    temperaturePointsSimplified(in: geometry)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
    }
    
    private func gridLinesSimplified(in geometry: GeometryProxy) -> some View {
        // Versión mínima sin líneas de grilla
        Rectangle()
            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
            .frame(width: geometry.size.width - 40, height: geometry.size.height - 20)
    }
    
    private func temperaturePathSimplified(in geometry: GeometryProxy) -> some View {
        let readings = Array(filteredReadings.prefix(20))
        
        return Path { path in
            guard !readings.isEmpty else { return }
            
            let maxTemp = readings.map { $0.value }.max() ?? 30
            let minTemp = readings.map { $0.value }.min() ?? 20
            let tempRange = max(1, maxTemp - minTemp)
            
            for (index, reading) in readings.enumerated() {
                let x = 30 + CGFloat(index) / CGFloat(max(readings.count - 1, 1)) * (geometry.size.width - 40)
                let normalizedTemp = (reading.value - minTemp) / tempRange
                let y = geometry.size.height - CGFloat(normalizedTemp) * (geometry.size.height - 20)
                
                if index == 0 {
                    path.move(to: CGPoint(x: x, y: y))
                } else {
                    path.addLine(to: CGPoint(x: x, y: y))
                }
            }
        }
        .stroke(
            LinearGradient(
                gradient: Gradient(colors: [Color.blue, Color.purple]),
                startPoint: .leading,
                endPoint: .trailing
            ),
            lineWidth: 3
        )
    }
    
    private func temperaturePointsSimplified(in geometry: GeometryProxy) -> some View {
        let readings = Array(filteredReadings.prefix(20))
        let maxTemp = readings.map { $0.value }.max() ?? 30
        let minTemp = readings.map { $0.value }.min() ?? 20
        let tempRange = max(1, maxTemp - minTemp)
        
        return ZStack {
            ForEach(0..<readings.count, id: \.self) { index in
                let reading = readings[index]
                let x = 30 + CGFloat(index) / CGFloat(max(readings.count - 1, 1)) * (geometry.size.width - 40)
                let normalizedTemp = (reading.value - minTemp) / tempRange
                let y = geometry.size.height - CGFloat(normalizedTemp) * (geometry.size.height - 20)
                
                Circle()
                    .fill(Color.red)
                    .frame(width: 8, height: 8)
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: 2)
                    )
                    .position(x: x, y: y)
            }
        }
    }
    
    private var emptyChartView: some View {
        VStack(spacing: 15) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 50))
                .foregroundColor(Color.gray.opacity(0.5))
            
            Text("No hay datos para graficar")
                .font(.headline)
                .foregroundColor(Color.gray)
            
            Text("Conecta un dispositivo BLE o usa el modo simulación")
                .font(.caption)
                .foregroundColor(Color.gray)
                .multilineTextAlignment(.center)
        }
        .frame(height: 200)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
    
    private var statisticsView: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("📊 Estadísticas")
                .font(.headline)
            
            if filteredReadings.isEmpty {
                Text("No hay datos estadísticos")
                    .foregroundColor(Color.gray)
                    .padding()
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 15) {
                    StatCard(title: "Temperatura Máx", value: "\(String(format: "%.1f", filteredReadings.map { $0.value }.max() ?? 0))°", color: .red)
                    StatCard(title: "Temperatura Mín", value: "\(String(format: "%.1f", filteredReadings.map { $0.value }.min() ?? 0))°", color: .blue)
                    StatCard(title: "Promedio", value: "\(String(format: "%.1f", filteredReadings.map { $0.value }.reduce(0, +) / Double(filteredReadings.count)))°", color: .green)
                    StatCard(title: "Total Lecturas", value: "\(filteredReadings.count)", color: .orange)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
    
    private var readingsList: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("📋 Últimas Lecturas")
                    .font(.headline)
                Spacer()
                Text("Mostrando \(min(5, readings.count)) de \(readings.count)")
                    .font(.caption)
                    .foregroundColor(Color.gray)
            }
            
            if readings.isEmpty {
                Text("No hay lecturas disponibles")
                    .foregroundColor(Color.gray)
                    .padding()
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(Array(readings.prefix(5)), id: \.objectID) { reading in
                        ReadingRow(reading: reading)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
    
    // MARK: - Datos Filtrados
    
    private var filteredReadings: [TemperatureReading] {
        let now = Date()
        let cutoffDate: Date
        
        switch selectedTimeRange {
        case .last24Hours:
            cutoffDate = Calendar.current.date(byAdding: .hour, value: -24, to: now) ?? now
        case .lastWeek:
            cutoffDate = Calendar.current.date(byAdding: .day, value: -7, to: now) ?? now
        case .lastMonth:
            cutoffDate = Calendar.current.date(byAdding: .month, value: -1, to: now) ?? now
        }
        
        return readings.filter { reading in
            guard let timestamp = reading.timestamp else { return false }
            return timestamp >= cutoffDate
        }.sorted { ($0.timestamp ?? Date()) < ($1.timestamp ?? Date()) }
    }
}

// MARK: - Componente Auxiliar para Estadísticas

struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(title)
                .font(.caption)
                .foregroundColor(Color.gray)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
    }
}
