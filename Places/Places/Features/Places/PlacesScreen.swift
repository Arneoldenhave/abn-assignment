//
//  PlacesScreen.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import SwiftUI


struct PlacesScreen: View {
    @State private var vm: PlacesViewModel

    init(repository: PlacesRepository) {
        _vm = State(initialValue: PlacesViewModel(repository: repository))
    }

    var body: some View {
        List {
            ForEach(vm.items) { place in
                VStack(alignment: .leading, spacing: 6) {
                    Text(displayTitle(for: place))
                        .font(.headline)

                    Link("Open in Wikipedia", destination: wikipediaURL(for: place))
                        .font(.subheadline)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Places")
        .task { vm.update() }
        .refreshable { vm.refresh() }
    }

    private func displayTitle(for place: LocationModel) -> String {
        let t = (place.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? "Untitled location" : t
    }

    private func wikipediaURL(for place: LocationModel) -> URL {
        let q: String = {
            let t = (place.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? "\(place.lat),\(place.lon)" : t
        }()
        let encoded = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "https://en.wikipedia.org/wiki/Special:Search?search=\(encoded)")!
    }
}
