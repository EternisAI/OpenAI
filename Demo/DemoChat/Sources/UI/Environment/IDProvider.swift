//
//  IDProvider.swift
//  DemoChat
//
//  Created by Sihao Lu on 4/6/23.
//

import SwiftUI

public extension EnvironmentValues {
    @Entry var idProviderValue: () -> String = { UUID().uuidString }
}

public extension View {
    func idProviderValue(_ idProviderValue: @escaping () -> String) -> some View {
        environment(\.idProviderValue, idProviderValue)
    }
}
