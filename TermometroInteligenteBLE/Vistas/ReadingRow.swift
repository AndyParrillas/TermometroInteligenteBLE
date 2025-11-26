//
//  ReadingRow.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 11/25/25.
//

import SwiftUI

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
