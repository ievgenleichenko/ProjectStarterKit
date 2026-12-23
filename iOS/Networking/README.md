# Networking

Copy every Swift file in `Core/`, including `Protocols/`, into the app target. Use Swift 6.2 or newer and iOS 15 or newer. The only dependency is Foundation.

## Request and response

```swift
import Foundation

nonisolated struct ListItemsRequest: APIRequestProtocol {

    let endpoint: String
}

nonisolated struct ListItemsResponse: APIResponseProtocol {

    let items: [[String: any Sendable]]?

    init(with value: Any?) {
        items = value as? [[String: any Sendable]]
    }
}

func loadItems(endpoint: String, network: any Networking) async -> (ListItemsResponse?, (any Error)?) {
    let request = ListItemsRequest(endpoint: endpoint)
    return await network.execute(request: request)
}
```

Create one `APIClient()` in `Services`. Construct `NetworkService(apiClient: client, errorParser: ServerErrorParser())` and inject it as `any Networking`. Check the error before using the response. Map parsed values into domain models in the feature service.

- `APIRequestProtocol` takes an absolute HTTP or HTTPS endpoint string. Encode query items with `URLComponents`. The service collapses repeated path slashes and preserves the query.
- Requests default to GET, empty parameters and headers, and a 60-second timeout. POST and PUT send a JSON dictionary. GET ignores parameters. Request headers override shared headers.
- `APICalling` returns a nonthrowing result. The client calls the validation closure before parsing a JSON object, an array of objects or a string. The service passes the result to `init(with:)`. An empty regular response passes nil. Reject malformed required fields in the feature service.
- `ServerErrorParser` returns an NSError for a non-2xx status, using the status as its code and JSON object as user info. It also recognizes an integer `error_code` on success. Inject a different `APIErrorParsing` implementation for other server formats. Keep error payloads out of logs.

## Uploads and downloads

```swift
nonisolated struct UploadRequest: APIUploadRequestProtocol {

    let endpoint: String
    let boundaryString = UUID().uuidString
    let files: [UploadAttachment]
    let parameters: [String: any Sendable]
}
```

Call `execute(uploadRequest:)` with a concrete response type. Keep the boundary stable for the life of the request. The default POST headers include the boundary. Merge `uploadHeaders` into any custom headers. The multipart body starts with JSON in the `params` field, followed by each file. A successful upload requires a JSON response.

Call `execute(downloadRequest:)` for binary GETs. Downloads bypass cached data. Validation receives the HTTP response and nil for the body. The tuple contains data, ETag and error. Even a failed response can carry bytes and an ETag. Transfers buffer in memory.

## Cache

The client uses a 20 MiB memory cache and a 100 MiB disk cache. Call `await client.clearCache(forEndpoint: endpoint)` with the final GET URL string including its query, or `await client.clearCache()` for the session cache.

## Offline tests

Add `Tests/NetworkServiceTests.swift` to the test target. Include Core in that target or add a testable import of the app module. Run Product → Test. The suite uses an ephemeral URLSession and a local URLProtocol stub.
