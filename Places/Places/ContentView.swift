//
//  ContentView.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import SwiftUI


struct ContentView: View {
    
    let repo = PlacesRepository(networkService: ProductionNetworkService.production)
    

    var body: some View {
        PlacesScreen(repository: repo)
    }
}

#Preview {
    ContentView()
}
