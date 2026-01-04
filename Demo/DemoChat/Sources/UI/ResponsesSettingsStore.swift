//
//  ResponsesSettingsStore.swift
//  DemoChat
//
//  Created by Oleksii Nezhyborets on 14.04.2025.
//

import OpenAI
import SwiftUI

class ResponsesSettingsStore: ObservableObject {
    @Published var selectedModel: Model = .gpt4_o
    @Published var stream = true
    @Published var webSearchEnabled = true
    @Published var functionCallingEnabled = false
    @Published var mcpEnabled = false

    let models = Array(Model.allModels(satisfying: .init(supportedEndpoints: [.responses]))).sorted(by: >)
}
