//
//  Persistence.swift
//  TermometroInteligenteBLE
//
//  Created by Andy on 10/21/25.
//
import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init() {
        container = NSPersistentContainer(name: "TermometroInteligenteBLE")
        
        container.loadPersistentStores { (storeDescription, error) in
            if let error = error as NSError? {
                fatalError("Error loading Core Data: \(error), \(error.userInfo)")
            }
        }
        
        // Configuración adicional
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
    
    // Función para guardar cambios
    func saveContext() {
        let context = container.viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                fatalError("Error saving context: \(nsError), \(nsError.userInfo)")
            }
        }
    }
}
