//
//  LinkPreview.swift
//  DemoChat
//
//  Created by Aled Samuel on 25/04/2023.
//

import LinkPresentation
import SwiftUI

struct LinkPreview: UIViewRepresentable {
    typealias UIViewType = LPLinkView

    var previewURL: URL

    func makeUIView(context _: Context) -> LPLinkView {
        LPLinkView(url: previewURL)
    }

    func updateUIView(_ uiView: UIViewType, context _: Context) {
        Task { @MainActor in
            uiView.metadata = try await fetchMetadata()
        }
    }

    private func fetchMetadata() async throws -> LPLinkMetadata {
        let metadata = try await LPMetadataProvider().startFetchingMetadata(for: previewURL)
        return metadata
    }
}
