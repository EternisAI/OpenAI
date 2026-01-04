//
//  ModelResponseEventsStreamInterpreter.swift
//  OpenAI
//
//  Created by Oleksii Nezhyborets on 04.04.2025.
//

import Foundation

/// This class is NOT thread safe. It's a callers responsibility to make all the calls in serialized manner.
final class ModelResponseEventsStreamInterpreter: @unchecked Sendable, StreamInterpreter {
    private let parser = ServerSentEventsStreamParser()
    private var onEventDispatched: ((ResponseStreamEvent) -> Void)?
    private var onError: ((Error) -> Void)?
    private let decoder = JSONDecoder()

    enum InterpreterError: DescribedError {
        case unknownEventType(String)
    }

    init() {
        parser.setCallbackClosures { [weak self] event in
            guard let self else {
                return
            }

            do {
                try self.processEvent(event)
            } catch {
                self.processError(error)
            }
        } onError: { [weak self] error in
            self?.processError(error)
        }
    }

    /// Sets closures an instance of type. Not thread safe.
    ///
    /// - Parameters:
    ///     - onEventDispatched: Can be called multiple times per `processData`
    ///     - onError: Will only be called once per `processData`
    func setCallbackClosures(onEventDispatched: @escaping @Sendable (ResponseStreamEvent) -> Void, onError: @escaping @Sendable (Error) -> Void) {
        self.onEventDispatched = onEventDispatched
        self.onError = onError
    }

    func processData(_ data: Data) {
        let decoder = JSONDecoder()
        if let decoded = JSONResponseErrorDecoder(decoder: decoder).decodeErrorResponse(data: data) {
            onError?(decoded)
            return
        }

        parser.processData(data: data)
    }

    private func processEvent(_ event: ServerSentEventsStreamParser.Event) throws {
        let finalEvent = event.fixMappingError()
        var eventType = finalEvent.eventType

        /// If the SSE `event` property is not specified by the provider service, our parser defaults it to "message" which is not a valid model response type.
        /// In this case we check the `data.type` property for a valid model response type.
        if eventType == "message" || eventType.isEmpty,
           let payloadEventType = finalEvent.getPayloadType()
        {
            eventType = payloadEventType
        }

        guard let modelResponseEventType = ModelResponseStreamEventType(rawValue: eventType) else {
            throw InterpreterError.unknownEventType(eventType)
        }

        let responseStreamEvent = try responseStreamEvent(modelResponseEventType: modelResponseEventType, data: finalEvent.data)
        onEventDispatched?(responseStreamEvent)
    }

    private func processError(_ error: Error) {
        onError?(error)
    }

    private typealias Schemas = Components.Schemas

    private func responseStreamEvent(
        modelResponseEventType: ModelResponseStreamEventType,
        data: Data
    ) throws -> ResponseStreamEvent {
        switch modelResponseEventType {
        case .responseCreated:
            try .created(decode(data: data))
        case .responseInProgress:
            try .inProgress(decode(data: data))
        case .responseCompleted:
            try .completed(decode(data: data))
        case .responseFailed:
            try .failed(decode(data: data))
        case .responseIncomplete:
            try .incomplete(decode(data: data))
        case .responseOutputItemAdded:
            try .outputItem(.added(decode(data: data)))
        case .responseOutputItemDone:
            try .outputItem(.done(decode(data: data)))
        case .responseContentPartAdded:
            try .contentPart(.added(decode(data: data)))
        case .responseContentPartDone:
            try .contentPart(.done(decode(data: data)))
        case .responseOutputTextDelta:
            try .outputText(.delta(decode(data: data)))
        case .responseOutputTextDone:
            try .outputText(.done(decode(data: data)))
        case .responseRefusalDelta:
            try .refusal(.delta(decode(data: data)))
        case .responseRefusalDone:
            try .refusal(.done(decode(data: data)))
        case .responseFunctionCallArgumentsDelta:
            try .functionCallArguments(.delta(decode(data: data)))
        case .responseFunctionCallArgumentsDone:
            try .functionCallArguments(.done(decode(data: data)))
        case .responseFileSearchCallInProgress:
            try .fileSearchCall(.inProgress(decode(data: data)))
        case .responseFileSearchCallSearching:
            try .fileSearchCall(.searching(decode(data: data)))
        case .responseFileSearchCallCompleted:
            try .fileSearchCall(.completed(decode(data: data)))
        case .responseWebSearchCallInProgress:
            try .webSearchCall(.inProgress(decode(data: data)))
        case .responseWebSearchCallSearching:
            try .webSearchCall(.searching(decode(data: data)))
        case .responseWebSearchCallCompleted:
            try .webSearchCall(.completed(decode(data: data)))
        case .responseReasoningSummaryPartAdded:
            try .reasoningSummaryPart(.added(decode(data: data)))
        case .responseReasoningSummaryPartDone:
            try .reasoningSummaryPart(.done(decode(data: data)))
        case .responseReasoningSummaryTextDelta:
            try .reasoningSummaryText(.delta(decode(data: data)))
        case .responseReasoningSummaryTextDone:
            try .reasoningSummaryText(.done(decode(data: data)))
        case .responseImageGenerationCallCompleted:
            try .imageGenerationCall(.completed(decode(data: data)))
        case .responseImageGenerationCallGenerating:
            try .imageGenerationCall(.generating(decode(data: data)))
        case .responseImageGenerationCallInProgress:
            try .imageGenerationCall(.inProgress(decode(data: data)))
        case .responseImageGenerationCallPartialImage:
            try .imageGenerationCall(.partialImage(decode(data: data)))
        case .responseMcpCallArgumentsDelta:
            try .mcpCallArguments(.delta(decode(data: data)))
        case .responseMcpCallArgumentsDone:
            try .mcpCallArguments(.done(decode(data: data)))
        case .responseMcpCallCompleted:
            try .mcpCall(.completed(decode(data: data)))
        case .responseMcpCallFailed:
            try .mcpCall(.failed(decode(data: data)))
        case .responseMcpCallInProgress:
            try .mcpCall(.inProgress(decode(data: data)))
        case .responseMcpListToolsCompleted:
            try .mcpListTools(.completed(decode(data: data)))
        case .responseMcpListToolsFailed:
            try .mcpListTools(.failed(decode(data: data)))
        case .responseMcpListToolsInProgress:
            try .mcpListTools(.inProgress(decode(data: data)))
        case .responseQueued:
            try .queued(decode(data: data))
        case .responseReasoningDelta:
            try .reasoning(.delta(decode(data: data)))
        case .responseReasoningDone:
            try .reasoning(.done(decode(data: data)))
        case .responseReasoningSummaryDelta:
            try .reasoningSummary(.delta(decode(data: data)))
        case .responseReasoningSummaryDone:
            try .reasoningSummary(.done(decode(data: data)))
        case .responseOutputTextAnnotationAdded:
            try .outputTextAnnotation(.added(decode(data: data)))
        case .responseAudioDelta:
            // Audio, AudioTranscript and CodeInterpreter events are not part of API Reference at the moment
            // But they are present in code generated from OpenAPI spec, so we also include it
            try .audio(.delta(decode(data: data)))
        case .responseAudioDone:
            try .audio(.done(decode(data: data)))
        case .responseAudioTranscriptDelta:
            try .audioTranscript(.delta(decode(data: data)))
        case .responseAudioTranscriptDone:
            try .audioTranscript(.done(decode(data: data)))
        case .responseCodeInterpreterCallCodeDelta:
            try .codeInterpreterCall(
                .code(
                    .delta(
                        decode(data: data)
                    )
                )
            )
        case .responseCodeInterpreterCallCodeDone:
            try .codeInterpreterCall(
                .code(
                    .done(decode(data: data))
                )
            )
        case .responseCodeInterpreterCallInProgress:
            try .codeInterpreterCall(.inProgress(decode(data: data)))
        case .responseCodeInterpreterCallInterpreting:
            try .codeInterpreterCall(.interpreting(decode(data: data)))
        case .responseCodeInterpreterCallCompleted:
            try .codeInterpreterCall(.completed(decode(data: data)))
        case .error:
            try .error(decode(data: data))
        }
    }

    private func decode<T: Codable>(data: Data) throws -> T {
        try decoder.decode(T.self, from: data)
    }
}

private extension ServerSentEventsStreamParser.Event {
    // Remove when they have fixed (unified)!
    //
    // By looking at [API Reference](https://platform.openai.com/docs/api-reference/responses-streaming/response/output_text_annotation/added)
    // and generated type `Schemas.ResponseOutputTextAnnotationAddedEvent`
    // We can see that "output_text.annotation" is incorrect, whereas output_text_annotation is the correct one
    func fixMappingError() -> Self {
        let incorrectEventType = "response.output_text.annotation.added"
        let correctEventType = "response.output_text_annotation.added"

        guard eventType == incorrectEventType || getPayloadType() == incorrectEventType else {
            return self
        }

        let fixedDataString = decodedData.replacingOccurrences(of: incorrectEventType, with: correctEventType)
        return .init(
            id: id,
            data: fixedDataString.data(using: .utf8) ?? data,
            decodedData: fixedDataString,
            eventType: correctEventType,
            retry: retry
        )
    }

    struct TypeEnvelope: Decodable { let type: String }

    func getPayloadType() -> String? {
        try? JSONDecoder().decode(TypeEnvelope.self, from: data).type
    }
}
