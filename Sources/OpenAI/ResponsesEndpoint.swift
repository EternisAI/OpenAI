//
//  ResponsesEndpoint.swift
//  OpenAI
//
//  Created by Oleksii Nezhyborets on 28.03.2025.
//

import Foundation

public final class ResponsesEndpoint: ResponsesEndpointProtocol, Sendable {
    enum CreateResponseError: DescribedError {
        case invalidQueryExpectedStreamTrue
    }

    private let client: Client
    private let streamingClient: StreamingClient

    let asyncClient: AsyncClient
    let combineClient: CombineClient
    private let configuration: OpenAI.Configuration

    init(
        client: Client,
        streamingClient: StreamingClient,
        asyncClient: AsyncClient,
        combineClient: CombineClient,
        configuration: OpenAI.Configuration
    ) {
        self.client = client
        self.streamingClient = streamingClient
        self.asyncClient = asyncClient
        self.combineClient = combineClient
        self.configuration = configuration
    }

    public func createResponse(query: CreateModelResponseQuery, completion: @Sendable @escaping (Result<ResponseObject, any Error>) -> Void) -> any CancellableRequest {
        client.performRequest(
            request: makeCreateResponseRequest(query: query),
            completion: completion
        )
    }

    public func createResponseStreaming(
        query: CreateModelResponseQuery,
        onResult: @escaping @Sendable (Result<ResponseStreamEvent, Error>) -> Void,
        completion: (@Sendable (Error?) -> Void)?
    ) -> CancellableRequest {
        guard query.stream == true else {
            completion?(CreateResponseError.invalidQueryExpectedStreamTrue)
            return NoOpCancellableRequest()
        }

        return streamingClient.performResponsesStreamingRequest(
            request: JSONRequest<CreateModelResponseQuery>(
                body: query,
                url: buildURL(path: .Responses.createModelResponse.stringValue)
            ),
            onResult: onResult,
            completion: completion
        )
    }

    public func getResponse(
        responseId: String,
        include: [Components.Schemas.Includable]?,
        completion: @escaping @Sendable (Result<ResponseObject, Error>) -> Void
    ) -> CancellableRequest {
        client.performRequest(
            request: makeGetResponseRequest(responseId: responseId, include: include),
            completion: completion
        )
    }

    func makeCreateResponseRequest(query: CreateModelResponseQuery) -> JSONRequest<ResponseObject> {
        .init(body: query, url: buildURL(path: .Responses.createModelResponse.stringValue))
    }

    func makeGetResponseRequest(responseId: String, include: [Components.Schemas.Includable]?) -> JSONRequest<ResponseObject> {
        let url = buildURL(
            path: .Responses.getModelResponse(responseId: responseId).stringValue,
            include: include
        )
        return .init(url: url, method: "GET")
    }

    private func buildURL(path: String, after: String? = nil, include: [Components.Schemas.Includable]? = nil) -> URL {
        var components = URLComponents.components(perConfiguration: configuration, path: path)

        var queryItems: [URLQueryItem] = []

        if let after {
            queryItems.append(URLQueryItem(name: "after", value: after))
        }

        if let include {
            // Add include parameters as separate query items (e.g., include=a&include=b)
            queryItems.append(contentsOf: include.map { URLQueryItem(name: "include", value: $0.rawValue) })
        }

        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }

        return components.urlSafe
    }
}
