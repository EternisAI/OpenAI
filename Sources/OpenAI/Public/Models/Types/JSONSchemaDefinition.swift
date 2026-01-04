//
//  JSONSchemaDefinition.swift
//  OpenAI
//
//  Created by Oleksii Nezhyborets on 01.07.2025.
//

import Foundation

public enum JSONSchemaDefinition: Codable, Hashable, Sendable {
    case jsonSchema(JSONSchema)
    case derivedJsonSchema(any JSONSchemaConvertible.Type)
    case dynamicJsonSchema(Encodable & Sendable)

    public func hash(into hasher: inout Hasher) {
        switch self {
        case let .jsonSchema(schema):
            hasher.combine(0) // Discriminator for case
            hasher.combine(schema)
        case let .derivedJsonSchema(schemaConvertible):
            hasher.combine(1) // Discriminator for case
            hasher.combine(String(describing: schemaConvertible))
        case let .dynamicJsonSchema(dynamicSchema):
            hasher.combine(2) // Discriminator for case
            hasher.combine(encodedDataHash(dynamicSchema))
        }
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = try .jsonSchema(container.decode(JSONSchema.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()

        switch self {
        case let .jsonSchema(schema):
            try container.encode(schema)
        case let .derivedJsonSchema(type):
            try container.encode(PropertyValue(from: type.example))
        case let .dynamicJsonSchema(dynamicSchema):
            try container.encode(dynamicSchema)
        }
    }

    private func encodedDataHash(_ codable: any Encodable) -> Int {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys] // Ensure consistent ordering
            let data = try encoder.encode(codable)
            return data.hashValue
        } catch {
            // Fallback to object identifier if encoding fails
            return ObjectIdentifier(type(of: codable)).hashValue
        }
    }

    private static func encodedDataEqual(_ lhs: any Encodable, _ rhs: any Encodable) -> Bool {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys] // Ensure consistent ordering
            let lhsData = try encoder.encode(lhs)
            let rhsData = try encoder.encode(rhs)
            return lhsData == rhsData
        } catch {
            return false
        }
    }

    public static func == (lhs: JSONSchemaDefinition, rhs: JSONSchemaDefinition) -> Bool {
        switch (lhs, rhs) {
        case let (.jsonSchema(lhsJsonSchema), .jsonSchema(rhsJsonSchema)):
            return lhsJsonSchema == rhsJsonSchema
        case let (.derivedJsonSchema(lhsJsonSchema), .derivedJsonSchema(rhsJsonSchema)):
            do {
                return try PropertyValue(from: lhsJsonSchema) == PropertyValue(from: rhsJsonSchema)
            } catch {
                return false
            }
        case let (.dynamicJsonSchema(lhsJsonSchema), .dynamicJsonSchema(rhsJsonSchema)):
            return encodedDataEqual(lhsJsonSchema, rhsJsonSchema)
        default:
            return false
        }
    }
}
