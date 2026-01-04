//
//  NeverURLSessionMock.swift
//  OpenAI
//
//  Created by Oleksii Nezhyborets on 10.03.2025.
//

import Foundation
@testable import OpenAI

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

struct NeverURLSessionMock: URLSessionProtocol {
    func dataTask(with _: URLRequest, completionHandler _: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void) -> any URLSessionDataTaskProtocol {
        fatalError()
    }

    func dataTask(with _: URLRequest) -> any URLSessionDataTaskProtocol {
        fatalError()
    }

    func data(for _: URLRequest, delegate _: (any URLSessionTaskDelegate)?) async throws -> (Data, URLResponse) {
        fatalError()
    }

    func invalidateAndCancel() {
        fatalError()
    }

    func finishTasksAndInvalidate() {
        fatalError()
    }
}

#if canImport(Combine)
    import Combine

    extension NeverURLSessionMock {
        func dataTaskPublisher(for _: URLRequest) -> AnyPublisher<(data: Data, response: URLResponse), URLError> {
            fatalError()
        }
    }
#endif
