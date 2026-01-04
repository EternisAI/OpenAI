//
//  DateProvider.swift
//  DemoChat
//
//  Created by Sihao Lu on 3/25/23.
//

import SwiftUI

public extension EnvironmentValues {
    @Entry var dateProviderValue: () -> Date = Date.init
}

public extension View {
    func dateProviderValue(_ dateProviderValue: @escaping () -> Date) -> some View {
        environment(\.dateProviderValue, dateProviderValue)
    }
}
