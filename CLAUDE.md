# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Swift community-maintained implementation of the OpenAI API. The library provides comprehensive support for Chat Completions, Responses API, Images, Audio, Embeddings, Assistants (Beta), and other OpenAI services. It supports multiple concurrency patterns: closures, async/await, and Combine.

## Build and Test Commands

```bash
# Build the package
swift build

# Run all tests
swift test

# Run a specific test
swift test --filter <TestName>

# Build the demo app (requires opening in Xcode)
cd Demo/DemoChat
open DemoChat.xcodeproj  # Or use Xcode directly
```

## Architecture

### Core Components

The library is organized into several architectural layers:

**1. Client Layer** (`Sources/OpenAI/Private/Client/`)
- `Client.swift` - Handles closure-based API requests
- `AsyncClient.swift` - Handles async/await API requests
- `CombineClient.swift` - Handles Combine-based API requests
- `StreamingClient.swift` - Handles streaming requests for all patterns

**2. Public API Layer** (`Sources/OpenAI/OpenAI.swift`)
- Main entry point is the `OpenAI` class which implements `OpenAIProtocol`
- Delegates to internal clients based on the API style being used
- All public methods return `CancellableRequest` for request management

**3. Request Building** (`Sources/OpenAI/Private/`)
- `URLRequestBuildable` - Protocol for building URL requests
- `JSONRequest` - For JSON-based requests
- `MultipartFormDataRequest` - For file uploads (images, audio, etc.)
- `URLBuilder` - Constructs URLs with proper base path and query parameters

**4. Streaming Infrastructure** (`Sources/OpenAI/Private/Streaming/`)
- `ServerSentEventsStreamInterpreter` - Parses SSE streams for Chat Completions
- `ModelResponseEventsStreamInterpreter` - Parses streams for Responses API
- `AudioSpeechStreamInterpreter` - Handles audio streaming
- `StreamingSession` - Manages the lifecycle of streaming requests

**5. Schema Management** (`Sources/OpenAI/Public/Schemas/`)
- `Generated/` - Contains `Components.swift` with types generated from OpenAI's OpenAPI spec
- `Edited/` - Contains manually edited or extended versions of generated types
- `Facade/` - Contains Swift-friendly wrapper types that facade generated code

### Type Generation Approach

This library uses a hybrid approach for type definitions:

1. **Generated Types**: Uses [Swift OpenAPI Generator](https://github.com/apple/swift-openapi-generator) to generate types from OpenAI's OpenAPI specification. Generated code lives in `Components.swift`.

2. **Top-Level Types**: Main query/result types (e.g., `ChatQuery`, `ChatResult`, `CreateModelResponseQuery`, `ResponseObject`) are hand-written for better documentation and API clarity.

3. **Schema Extraction**: When generated types are incomplete or OpenAI's spec is outdated, extract and manually edit types into `Schemas/Edited/` while preserving the original structure for future updates.

See `CONTRIBUTING.md` sections "Implementing an API" and "Implementing using Code Generation" for detailed guidance.

### Middleware System

The library supports middleware for request/response interception via `OpenAIMiddleware` protocol. Middlewares can:
- Modify requests before sending
- Inspect or modify responses
- Handle errors globally
- Add logging or analytics

### Configuration & Multi-Provider Support

The `OpenAI.Configuration` type supports:
- Custom hosts, ports, schemes, and base paths for proxy servers
- Custom headers for authentication
- Parsing options (`.relaxed`, `.fillRequiredFieldIfKeyNotFound`) to work with non-OpenAI providers (Gemini, Perplexity, DeepSeek, etc.)

## API Patterns

### Responses API
Newer, structured API endpoint accessed via `openAI.responses`:
- `createResponse(query:)` - Generate responses with structured input/output
- `createResponseStream(query:)` - Stream responses in real-time
- Uses `CreateModelResponseQuery` for input and `ResponseObject`/`ResponseStreamEvent` for output

### Chat Completions API
Classic chat interface accessed directly on `OpenAI`:
- `chats(query:)` - Non-streaming chat completions
- `chatsStream(query:)` - Streaming chat completions
- Uses `ChatQuery` for input and `ChatResult`/`ChatStreamResult` for output

### Request Cancellation
- Closure-based APIs: Hold the returned `CancellableRequest` and call `.cancelRequest()`
- Async/await: Cancel the Task
- Combine: Cancel the subscription

## Key Public Types

**Input Types**
- `ChatQuery` - Chat completions configuration
- `CreateModelResponseQuery` - Responses API configuration
- `ImagesQuery`, `ImageEditsQuery`, `ImageVariationsQuery` - Image generation
- `AudioSpeechQuery`, `AudioTranscriptionQuery`, `AudioTranslationQuery` - Audio operations
- `EmbeddingsQuery` - Generate embeddings
- `AssistantsQuery`, `ThreadsQuery`, `RunsQuery` - Assistants API (Beta)

**Output Types**
- `ChatResult`, `ChatStreamResult` - Chat completion responses
- `ResponseObject`, `ResponseStreamEvent` - Responses API results
- `ImagesResult` - Generated images
- `AudioSpeechResult`, `AudioTranscriptionResult` - Audio results
- `EmbeddingsResult` - Vector embeddings

## Contribution Standards

Follow conventions from `CONTRIBUTING.md`:
- Use Conventional Commits for PR/branch naming: `Feat:`, `Bug:`, `Fix:`, `Chore:`
- Set `main` as target branch
- Write PR descriptions with: What, Why, Affected Areas, More Info
- Include tests when possible
- For new API implementations, check if OpenAI's OpenAPI spec includes it before deciding whether to generate or hand-write types

## Testing

Tests use URLSession mocking via protocol-based dependency injection:
- `URLSessionProtocol` - Abstraction over URLSession
- Mock implementations in `Tests/OpenAITests/Mocks/`
- Test files follow pattern: `<Feature>Tests.swift` (e.g., `ChatResultTests.swift`, `ResponsesEndpointTests.swift`)
