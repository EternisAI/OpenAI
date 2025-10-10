//
//  ResponsesEndpointTests.swift
//  OpenAI
//
//  Tests for ResponsesEndpoint.createResponse (async)
//

@testable import OpenAI
import XCTest

class ResponsesEndpointTests: XCTestCase {
    private var openAI: OpenAIProtocol!
    private let urlSession = URLSessionMock()

    override func setUp() async throws {
        let configuration = OpenAI.Configuration(token: "test-token", organizationIdentifier: nil, timeoutInterval: 10)
        openAI = OpenAI(
            configuration: configuration,
            session: urlSession,
            streamingSessionFactory: MockStreamingSessionFactory()
        )
    }

    /// Replace the next dataTask on urlSession with a successful stub containing the encoded `result`.
    private func stub<ResultType: Codable & Equatable>(_ result: ResultType) throws {
        let encoder = JSONEncoder()
        let data = try encoder.encode(result)
        let task = DataTaskMock.successful(with: data)
        urlSession.dataTask = task
    }

    func testCreateResponse() async throws {
        // Build the query
        let query = CreateModelResponseQuery(
            input: .textInput("Hello"),
            model: "test-model"
        )

        // Dummy response object
        let dummy = ResponseObject(
            createdAt: 123,
            error: nil,
            id: "resp-1",
            incompleteDetails: nil,
            instructions: nil,
            maxOutputTokens: nil,
            metadata: [:],
            model: "test-model",
            object: "response",
            output: [],
            parallelToolCalls: false,
            previousResponseId: nil,
            reasoning: nil,
            status: "completed",
            temperature: nil,
            text: .init(format: nil),
            toolChoice: .ToolChoiceOptions(.auto),
            tools: [],
            topP: nil,
            truncation: nil,
            usage: nil,
            user: nil
        )
        try stub(dummy)

        let result = try await openAI.responses.createResponse(query: query)
        XCTAssertEqual(dummy, result)
    }

    func testCreateResponseWithFunctionTool() async throws {
        // Build a simple JSON schema: { "type":"object", "properties":{ "foo":{ "type":"string" } }, "required":["foo"] }
        let propSchema = JSONSchema(fields: [
            JSONSchemaField.type(.string),
        ])
        let schema = JSONSchema(fields: [
            JSONSchemaField.type(.object),
            JSONSchemaField.properties(["foo": propSchema]),
            JSONSchemaField.required(["foo"]),
        ])
        // Create the function tool wrapper
        let functionTool = FunctionTool(
            type: "function",
            name: "my_function",
            description: "A test function",
            parameters: schema,
            strict: true
        )
        let tool = Tool.functionTool(functionTool)

        // Build the query
        let query = CreateModelResponseQuery(
            input: .textInput("Hello"),
            model: "test-model",
            tools: [tool]
        )

        // Dummy response object
        let dummy = makeResponse(tools: [tool])
        try stub(dummy)

        let result = try await openAI.responses.createResponse(query: query)
        switch result.tools[0] {
        case let .functionTool(responseTool):
            guard case let JSONSchema.object(jsonSchemaObject) = responseTool.parameters else {
                XCTFail("Expected function.parameters to be object")
                return
            }

            let type = (jsonSchemaObject["type"]?.value as? String)
            XCTAssertEqual(type, "object")

            let properties = try XCTUnwrap(jsonSchemaObject["properties"]?.value as? JSONObject)
            let fooProperty = try XCTUnwrap(properties["foo"]?.value as? JSONObject)
            XCTAssertEqual(fooProperty["type"]?.value as? String, "string")

            let required = try XCTUnwrap(jsonSchemaObject["required"]?.value as? [AnyJSONDocument])
            XCTAssertEqual(required.compactMap { $0.value as? String }, ["foo"])
        default:
            XCTFail("Expected tool in response to be a function")
        }
    }

    private func makeResponse(output: [OutputItem] = [], tools: [Tool] = []) -> ResponseObject {
        .init(
            createdAt: 123,
            error: nil,
            id: "resp-1",
            incompleteDetails: nil,
            instructions: nil,
            maxOutputTokens: nil,
            metadata: [:],
            model: "test-model",
            object: "response",
            output: output,
            parallelToolCalls: false,
            previousResponseId: nil,
            reasoning: nil,
            status: "completed",
            temperature: nil,
            text: .init(format: nil),
            toolChoice: .ToolChoiceOptions(.auto),
            tools: tools,
            topP: nil,
            truncation: nil,
            usage: nil,
            user: nil
        )
    }

    func testGetResponse() async throws {
        // Dummy response object to be retrieved
        let dummy = ResponseObject(
            createdAt: 456,
            error: nil,
            id: "resp-retrieve-123",
            incompleteDetails: nil,
            instructions: nil,
            maxOutputTokens: nil,
            metadata: [:],
            model: "gpt-4o",
            object: "response",
            output: [],
            parallelToolCalls: false,
            previousResponseId: nil,
            reasoning: nil,
            status: "completed",
            temperature: nil,
            text: .init(format: nil),
            toolChoice: .ToolChoiceOptions(.auto),
            tools: [],
            topP: nil,
            truncation: nil,
            usage: nil,
            user: nil
        )
        try stub(dummy)

        let result = try await openAI.responses.getResponse(responseId: "resp-retrieve-123", include: nil)
        XCTAssertEqual(dummy, result)
        XCTAssertEqual(result.id, "resp-retrieve-123")
        XCTAssertEqual(result.status, "completed")
    }

    func testGetResponseWithIncludeParameters() async throws {
        // Test that include parameters are properly handled
        let dummy = makeResponse()
        try stub(dummy)

        let result = try await openAI.responses.getResponse(
            responseId: "resp-with-include",
            include: [.fileSearchCall_results, .message_inputImage_imageUrl]
        )

        XCTAssertEqual(dummy, result)
        // Include parameters are passed to the request builder and handled by URLBuilder
    }

    func testGetResponseWithBackgroundStatus() async throws {
        // Test retrieving a response that's still processing
        let processingResponse = ResponseObject(
            createdAt: 789,
            error: nil,
            id: "resp-background-123",
            incompleteDetails: nil,
            instructions: nil,
            maxOutputTokens: nil,
            metadata: [:],
            model: "gpt-4o",
            object: "response",
            output: [],
            parallelToolCalls: false,
            previousResponseId: nil,
            reasoning: nil,
            status: "in_progress",
            temperature: nil,
            text: .init(format: nil),
            toolChoice: .ToolChoiceOptions(.auto),
            tools: [],
            topP: nil,
            truncation: nil,
            usage: nil,
            user: nil
        )
        try stub(processingResponse)

        let result = try await openAI.responses.getResponse(responseId: "resp-background-123", include: nil)
        XCTAssertEqual(result.status, "in_progress")
        XCTAssertEqual(result.id, "resp-background-123")
    }

    func testGetResponseClosureAPI() throws {
        let expectation = expectation(description: "getResponse completion")

        let dummy = makeResponse()
        try stub(dummy)

        _ = openAI.responses.getResponse(responseId: "resp-closure-test", include: nil) { result in
            switch result {
            case let .success(response):
                XCTAssertEqual(response.id, "resp-1")
                XCTAssertEqual(response.status, "completed")
            case let .failure(error):
                XCTFail("Expected success but got error: \(error)")
            }
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 5.0)
    }
}
