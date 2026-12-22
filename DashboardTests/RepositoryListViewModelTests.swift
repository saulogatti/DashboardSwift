import Foundation
import Testing
@testable import Dashboard

@MainActor
struct RepositoryListViewModelTests {
    private let first = #"{"id":1,"full_name":"octo/app","description":null,"language":"Swift","private":true,"stargazers_count":8}"#
    private let second = #"{"id":2,"full_name":"octo/docs","description":"Docs","language":null,"private":false,"stargazers_count":0}"#
    private let next = #"<https://api.github.com/user/repos?page=2>; rel="next", <https://api.github.com/user/repos?page=2>; rel="last""#

    private struct Response {
        let body: String
        var status = 200
        var link: String?
    }

    @MainActor
    private final class Server {
        var responses: [Response]
        var pages: [String] = []

        init(_ responses: [Response]) {
            self.responses = responses
        }

        func model() async throws -> RepositoryListViewModel {
            let store = TokenStore(storage: MemoryCredentialStorage())
            try await store.save(TokenResponseDTO(
                accessToken: "test", refreshToken: "previous",
                expiresIn: 300, refreshExpiresIn: 3600
            ))
            let login = LoginRepository(tokenStore: store, send: { request in
                let url = try #require(request.url)
                #expect(url.host == "api.github.com")
                #expect(url.path == "/user/repos")
                #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer test")
                let query = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
                #expect(query.contains(URLQueryItem(name: "per_page", value: "30")))
                #expect(query.contains(URLQueryItem(name: "sort", value: "updated")))
                #expect(query.contains(URLQueryItem(name: "direction", value: "desc")))
                let page = try #require(query.first { $0.name == "page" }?.value)
                self.pages.append(page)
                let result = try #require(self.responses.first)
                self.responses.removeFirst()
                let response = try #require(HTTPURLResponse(
                    url: url, statusCode: result.status, httpVersion: nil,
                    headerFields: result.link.map { ["Link": $0] }
                ))
                return (Data(result.body.utf8), response)
            })
            return RepositoryListViewModel(client: login.apiClient)
        }
    }

    @Test func followsNextLinkAndStopsAfterLastPage() async throws {
        let server = Server([
            Response(body: "[\(first)]", link: next),
            Response(body: "[\(first),\(second)]", link: #"<https://api.github.com/user/repos?page=1>; rel="prev""#)
        ])
        let model = try await server.model()
        await model.loadNextPage()
        #expect(model.hasNext)
        #expect(model.repositories.first?.fullName == "octo/app")
        #expect(model.repositories.first?.stars == 8)
        #expect(model.repositories.first?.isPrivate == true)
        await model.loadNextPage()
        await model.loadNextPage()
        #expect(model.repositories.map(\.id) == [1, 2])
        #expect(!model.hasNext)
        #expect(server.pages == ["1", "2"])
    }

    @Test func failurePreservesRowsAndRetriesSamePage() async throws {
        let server = Server([
            Response(body: "[\(first)]", link: next),
            Response(body: "{}", status: 503),
            Response(body: "[\(second)]")
        ])
        let model = try await server.model()
        await model.loadNextPage()
        await model.loadNextPage()
        #expect(model.errorMessage != nil)
        #expect(model.repositories.map(\.id) == [1])
        await model.loadNextPage()
        #expect(model.errorMessage == nil)
        #expect(model.repositories.map(\.id) == [1, 2])
        #expect(server.pages == ["1", "2", "2"])
    }

    @Test func emptyListHasNoNextPage() async throws {
        let server = Server([Response(body: "[]")])
        let model = try await server.model()
        await model.loadNextPage()
        #expect(model.repositories.isEmpty)
        #expect(!model.hasNext)
        #expect(model.errorMessage == nil)
    }
}
