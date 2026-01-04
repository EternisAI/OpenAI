//
//  ResponsesEndpointCombine.swift
//  OpenAI
//
//  Created by Oleksii Nezhyborets on 14.04.2025.
//

#if canImport(Combine)
    import Combine
    import Foundation

    public protocol ResponsesEndpointCombine: Sendable {
        func createResponse(query: CreateModelResponseQuery) -> AnyPublisher<ResponseObject, Error>
        func createResponseStreaming(query: CreateModelResponseQuery) -> AnyPublisher<Result<ResponseStreamEvent, Error>, Error>
    }
#endif
