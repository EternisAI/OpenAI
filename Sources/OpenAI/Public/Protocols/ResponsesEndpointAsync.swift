//
//  ResponsesEndpointAsync.swift
//  OpenAI
//
//  Created by Oleksii Nezhyborets on 14.04.2025.
//

import Foundation

public protocol ResponsesEndpointAsync: Sendable {
    func createResponse(query: CreateModelResponseQuery) async throws -> ResponseObject
    func createResponseStreaming(query: CreateModelResponseQuery) -> AsyncThrowingStream<ResponseStreamEvent, Error>

    /**
     Retrieves a previously created response by its ID. Useful for checking the status of background responses.

     - Parameters:
        - responseId: The ID of the response to retrieve.
        - include: Optional array of additional data to include in the response (e.g., file search results, image URLs).
     - Returns: The response object if found.
     - Throws: An error if the request fails.
     */
    func getResponse(responseId: String, include: [Components.Schemas.Includable]?) async throws -> ResponseObject
}
