---
name: psk-ios-networking
description: "Implement Swift requests, response parsing, multipart uploads, binary downloads, caching and error handling through APIClient and NetworkService."
---

# Networking

## Service boundaries

- Put endpoint types in `Application/Core/API Requests`. Keep transport in `Core/Services/Networking`.
- Create one `APIClient` actor in `Services`. Inject it as `any APICalling` and inject `ServerErrorParser` as `any APIErrorParsing` into `NetworkService`.
- Inject `any Networking` into feature services. Views and view models never create sessions, parse API responses or read server errors directly.
- Use the three async, nonthrowing `execute` methods. Check the error first. Map the response to plain Swift models before crossing the service boundary.

## Requests and responses

```swift
nonisolated struct SaveItemRequest: APIRequestProtocol {

    let endpoint: String
    let title: String

    var method: HTTPMethod { .post }
    var parameters: [String: any Sendable] { ["title": title] }
}

nonisolated struct SaveItemResponse: APIResponseProtocol {

    let id: Int?

    init(with value: Any?) {
        let json = value as? [String: any Sendable]
        id = json?["id"] as? Int
    }
}
```

Use an absolute endpoint string. Build query items with URLComponents. GET ignores parameters. POST and PUT serialize the parameter dictionary as JSON. Use JSON-compatible values. The default timeout is 60 seconds. Scope credentials to the intended destination. Keep shared headers safe for every endpoint.

Specify the response type at the call site.

```swift
let request = SaveItemRequest(endpoint: endpoint, title: title)
let (response, error): (SaveItemResponse?, _) = await network.execute(request: request)
```

`APIClient.call` validates the HTTP response before converting data to a dictionary, an array of dictionaries or a string. Empty data becomes a successful nil value. `NetworkService` constructs the response with `init(with:)`. Validate required fields before publishing success. Keep a malformed response distinct from a valid empty list.

## Uploads

Implement `APIUploadRequestProtocol`. Store the boundary once with `let boundaryString = UUID().uuidString`. Provide `UploadAttachment(data:type:name:filename:)` values. Use the default POST and multipart headers. Merge `uploadHeaders` into custom headers to preserve the boundary.

`getHttpBody()` writes a JSON params part followed by file parts and the closing boundary. Call `execute(uploadRequest:)` with the concrete response type. Empty upload responses fail JSON parsing.

## Downloads and cache

Use `execute(downloadRequest:)` for a cache-bypassing GET. Check the error before using data or ETag. Validate only HTTP status for downloads. A binary body never goes through JSON parsing. Clear the cached GET with `clearCache(forEndpoint:)` using its normalized URL string and query. Clear session data on logout.

## Errors and verification

`ServerErrorParser` maps non-2xx responses to NSError with the status code and JSON user info. On a 2xx JSON response it checks for an integer `error_code`. Keep payloads and credentials out of logs. Propagate cancellation separately from server failures. Retry writes only with replay guarantees.

Use an ephemeral URLSession with a URLProtocol stub for transport tests. Cover request bytes, query encoding, header precedence, timeouts, accepted response shapes, malformed data, empty bodies, HTTP and application errors, ETags and cache eviction. Use a Networking double for feature tests. Run `psk-ios-verify` before handoff.
