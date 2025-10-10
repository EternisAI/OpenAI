//
//  ResponsesEndpointIntegrationTests.swift
//  OpenAI
//
//  Integration tests for the Responses API endpoint.
//  These tests require a real OpenAI API key set in the OPENAI_API_KEY environment variable.
//  Tests will be skipped if the API key is not found.
//

@testable import OpenAI
import XCTest

/// Integration tests that make real API calls to OpenAI's Responses endpoint.
/// These tests are disabled by default and require an API key to run.
///
/// To run these tests:
/// 1. Set your OpenAI API key as an environment variable:
///    `export OPENAI_API_KEY=your_api_key_here`
/// 2. Run tests with: `swift test --filter ResponsesEndpointIntegrationTests`
final class ResponsesEndpointIntegrationTests: XCTestCase {
    private var openAI: OpenAI!
    private var apiKey: String?

    override func setUp() async throws {
        // Get API key from environment variable
        apiKey = ProcessInfo.processInfo.environment["OPENAI_API_KEY"]

        // Skip tests if API key is not available
        guard let apiKey = apiKey, !apiKey.isEmpty else {
            throw XCTSkip("OPENAI_API_KEY environment variable not set. Skipping integration tests.")
        }

        // Create real OpenAI client with the API key
        let configuration = OpenAI.Configuration(token: apiKey, timeoutInterval: 60.0)
        openAI = OpenAI(configuration: configuration)
    }

    override func tearDown() async throws {
        openAI = nil
        apiKey = nil
    }

    // MARK: - Non-Streaming Tests

    func testCreateResponseBasic() async throws {
        guard apiKey != nil else {
            throw XCTSkip("API key not available")
        }

        let query = CreateModelResponseQuery(
            input: .textInput("What is 2+2?"),
            model: "gpt-4o",
            instructions: "You are a helpful assistant."
        )

        let response = try await openAI.responses.createResponse(query: query)

        // Verify response structure
        XCTAssertFalse(response.id.isEmpty, "Response ID should not be empty")
        XCTAssertEqual(response.status, "completed", "Response status should be completed")
        XCTAssertFalse(response.output.isEmpty, "Response output should not be empty")

        // Verify we got output
        XCTAssertGreaterThan(response.output.count, 0, "Response should contain at least one output item")

        print("✓ Basic response test passed - Response ID: \(response.id)")
    }

    func testCreateBackgroundResponseAndRetrieve() async throws {
        guard apiKey != nil else {
            throw XCTSkip("API key not available")
        }

        // Create a background response
        let query = CreateModelResponseQuery(
            input: .textInput("What is the capital of France?"),
            model: "gpt-4o",
            background: true,
            instructions: "You are a helpful assistant."
        )

        let initialResponse = try await openAI.responses.createResponse(query: query)
        let responseId = initialResponse.id

        print("Created background response with ID: \(responseId)")

        // Wait a few seconds for the background response to complete
        try await Task.sleep(for: .seconds(3))

        // Retrieve the response
        let retrievedResponse = try await openAI.responses.getResponse(responseId: responseId, include: nil)

        // Verify the retrieved response
        XCTAssertEqual(retrievedResponse.id, responseId, "Retrieved response ID should match")
        XCTAssertEqual(retrievedResponse.status, "completed", "Response should be completed by now")
        XCTAssertFalse(retrievedResponse.output.isEmpty, "Response should have output")

        // Verify the response contains the correct answer
        let outputText = retrievedResponse.output.compactMap { item -> String? in
            guard case let .outputMessage(message) = item else { return nil }
            return message.content.compactMap { content in
                guard case let .OutputTextContent(textContent) = content else { return nil }
                return textContent.text
            }.joined()
        }.joined()

        XCTAssertTrue(outputText.contains("Paris"), "Response should contain 'Paris' as the answer")

        print("✓ Background response test passed - Status: \(retrievedResponse.status)")
    }
}
