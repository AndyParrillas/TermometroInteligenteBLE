//
//  TemperatureDashboardView.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 10/21/25.
//

import SwiftUI

struct TemperatureDashboardView: View {
    @EnvironmentObject var coreDataManager: CoreDataManager
    
    var body: some View {
        List {
            Section("Resumen") {
                if let latestReading = coreDataManager.savedReadings.first {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Última Lectura")
                                .font(.caption)
                                .foregroundColor(.gray)
                            Text("\(latestReading.value, specifier: "%.1f")°\(latestReading.unit ?? "C")")
                                .font(.title)
                                .fontWeight(.bold)
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(latestReading.timestamp ?? Date(), style: .time)
                            Text(latestReading.timestamp ?? Date(), style: .date)
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                    }
                }
            }
            
            Section("Últimas Lecturas") {
                ForEach(Array(coreDataManager.savedReadings.prefix(10)), id: \.id) { reading in
                    HStack {
                        Text("\(reading.value, specifier: "%.1f")°")
                            .fontWeight(.medium)
                        Text(reading.unit ?? "C")
                            .foregroundColor(.gray)
                        Spacer()
                        Text(reading.timestamp ?? Date(), style: .time)
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
            }
        }
        .navigationTitle("Dashboard")
    }
}
