//
//  ResponsesEndpointProtocol.swift
//  OpenAI
//
//  Created by Oleksii Nezhyborets on 14.04.2025.
//

import Foundation

public protocol ResponsesEndpointProtocol: ResponsesEndpointModern {
    func createResponse(
        query: CreateModelResponseQuery,
        completion: @escaping @Sendable (Result<ResponseObject, Error>) -> Void
    ) -> CancellableRequest

    func createResponseStreaming(
        query: CreateModelResponseQuery,
        onResult: @escaping @Sendable (Result<ResponseStreamEvent, Error>) -> Void,
        completion: (@Sendable (Error?) -> Void)?
    ) -> CancellableRequest

    /**
     Retrieves a previously created response by its ID. Useful for checking the status of background responses.

     Example:
     ```
     openAI.responses.getResponse(responseId: "resp_abc123", include: nil) { result in
         switch result {
         case .success(let response):
             print("Response status: \(response.status)")
         case .failure(let error):
             print("Error: \(error)")
         }
     }
     ```

     - Parameters:
        - responseId: The ID of the response to retrieve.
        - include: Optional array of additional data to include in the response (e.g., file search results, image URLs).
        - completion: A closure which receives the result when the API request finishes.
     */
    func getResponse(
        responseId: String,
        include: [Components.Schemas.Includable]?,
        completion: @escaping @Sendable (Result<ResponseObject, Error>) -> Void
    ) -> CancellableRequest
}
