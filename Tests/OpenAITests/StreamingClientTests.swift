//
//  StreamingClientTests.swift
//  OpenAI
//
//  Created by Oleksii Nezhyborets on 27.06.2025.
//

import Foundation
@testable import OpenAI
import Testing

struct StreamingClientTests {
    private let configuration = OpenAI.Configuration(token: "")
    private let mockSessionFactory = MockStreamingSessionFactory()
    private let mockMiddleware = MockMiddleware()
    private let client: StreamingClient

    private let originalURL = URL(string: "original")!
    private let interceptedURL = URL(string: "intercepted")!

    private var mockSession: URLSessionMock {
        mockSessionFactory.urlSessionFactory.urlSession
    }

    init() {
        client = StreamingClient(
            configuration: configuration,
            streamingSessionFactory: mockSessionFactory,
            middlewares: [mockMiddleware],
            cancellablesFactory: MockCancellablesFactory(),
            executionSerializer: NoDispatchExecutionSerializer()
        )
    }

    @Test func interceptRequest() async throws {
        mockSession.dataTask = try DataTaskMock.successfulJson(with: ChatResult.mock)
        mockMiddleware.interceptRequestReturnValue = .init(url: interceptedURL)
        _ = client.performStreamingRequest(
            request: JSONRequest<ChatResult>(url: originalURL),
            onResult: { (_: Result<ChatResult, Error>) in },
            completion: { _ in }
        )
        #expect(mockSession.dataTaskCalls[0].request.url == interceptedURL)
    }

    @Test func interceptSpeechRequest() async throws {
        mockSession.dataTask = try DataTaskMock.successfulJson(with: AudioSpeechResult(audio: .init()))
        mockMiddleware.interceptRequestReturnValue = .init(url: interceptedURL)
        _ = client.performSpeechStreamingRequest(
            request: JSONRequest<AudioSpeechResult>(url: originalURL),
            onResult: { (_: Result<AudioSpeechResult, Error>) in },
            completion: { _ in }
        )

        #expect(mockSession.dataTaskCalls[0].request.url == interceptedURL)
    }

    @Test func interceptResponsesRequest() async throws {
        mockSession.dataTask = try DataTaskMock.successfulJson(with: ResponseStreamEvent.audio(.done(.init(_type: .response_audio_done, sequenceNumber: 0))))
        mockMiddleware.interceptRequestReturnValue = .init(url: interceptedURL)
        _ = client.performResponsesStreamingRequest(
            request: JSONRequest<ResponseStreamEvent>(url: originalURL),
            onResult: { (_: Result<ResponseStreamEvent, Error>) in },
            completion: { _ in }
        )

        #expect(mockSession.dataTaskCalls[0].request.url == interceptedURL)
    }
}
