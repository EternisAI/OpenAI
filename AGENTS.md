# AGENTS.md

## Build Commands

```bash
swift build                    # Build package
swift test                     # Run all tests
swift test --filter <TestName> # Run specific test
```

## Token Optimization

- Pipe verbose command output to files instead of displaying in context
- Use `wc -l` and `du -h` to check output size before reading

## Overview

Swift community-maintained OpenAI API implementation. Supports Chat Completions, Responses API, Images, Audio, Embeddings, Assistants. Multiple concurrency patterns: closures, async/await, Combine.

## Project Structure

```
Sources/OpenAI/
├── OpenAI.swift                    # Main entry point
├── Private/
│   ├── Client/                     # Client implementations (sync, async, Combine, streaming)
│   ├── Streaming/                  # SSE/stream interpreters
│   └── URLBuilder, JSONRequest...  # Request building
└── Public/Schemas/
    ├── Generated/                  # Types from OpenAI OpenAPI spec
    ├── Edited/                     # Manually edited generated types
    └── Facade/                     # Swift-friendly wrapper types
```

## Key Patterns

**Type generation**: Hybrid approach - generated from OpenAPI spec + hand-written top-level types.

**APIs**:
- Responses API: `openAI.responses.createResponse(query:)`
- Chat Completions: `openAI.chats(query:)`, `openAI.chatsStream(query:)`

**Multi-provider support**: Use `Configuration` with custom hosts, parsing options for non-OpenAI providers.

**Git**: Use Conventional Commits (`Feat:`, `Bug:`, `Fix:`, `Chore:`). Target `main` branch.
