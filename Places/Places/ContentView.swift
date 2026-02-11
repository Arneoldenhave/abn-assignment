//
//  ContentView.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import SwiftUI


struct ContentView: View {
    
    @State var placesRepository: PlacesRepository = .init(remote:
            .init(
                networkService: .init(
                    baseURL:URL(string: "https://raw.githubusercontent.com/abnamrocoesd")!
                
                )))
    
    var body: some View {
        PlacesScreen(repository: placesRepository)
    }
}

#Preview {
    ContentView()
}
