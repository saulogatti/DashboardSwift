# Autenticação com o GitHub

- [x] Implementar `GitHubClient` como `actor` usando `URLSession` com async/await.
- [x] Usar o token do `TokenStore` nas requisições autenticadas e repetir a chamada uma única vez após um 401 e a renovação.
- [x] Compartilhar a renovação entre requisições simultâneas e reutilizar o token novo em caso de 401 atrasado.
- [x] Salvar o par de tokens no Keychain antes de liberar as requisições em espera.
- [x] Encerrar a sessão sem novas tentativas quando o refresh token expirar ou for revogado.
- [x] Substituir a rede nos testes para evitar chamadas reais ao GitHub.
- [x] Verificar com Swift Testing que 10 requisições simultâneas com 401 geram uma única renovação e terminam com sucesso.
- [x] Testar falhas de renovação, incluindo credenciais inválidas e erros temporários de rede.

## Estrutura atual

```text
Dashboard/
├── MyApp.swift                   # Ponto de entrada (@main)
├── ContentView.swift             # Navegação inicial entre as telas de estudo
├── ProjectStore.swift            # Lista de projetos observável
├── App/
│   └── AppContainer.swift        # ModelContainer (SwiftData) e injeção de dependências
├── Config/
│   └── GitHubAppConfig.swift     # Lê o client ID do GitHubApp.plist (fora do git)
├── Core/
│   ├── Network/
│   │   ├── GitHubClient.swift    # Requisições autenticadas e repetição após 401
│   │   ├── GitHubOAuthClient.swift # Device flow e renovação de tokens
│   │   └── AuthManager.swift     # Token válido, renovação e logout
│   └── Persistence/
│       ├── PersistenceController.swift # Vazio por enquanto
│       └── TokenStore.swift      # Credencial no Keychain
├── Domain/                       # O coração do app (independente de banco ou API)
│   ├── Entities/                 # Structs puras usadas nas Views (ProjectModel, TaskItem)
│   └── Repositories/             # Protocolos (LoginRepositoryProtocol, TaskRepositoryProtocol)
├── Data/                         # Implementações reais dos dados
│   ├── DTOs/                     # Modelos de resposta da API (TaskDTO, TokenResponseDTO)
│   ├── DataModels/               # Classes @Model do SwiftData (TaskEntity, LoginEntry)
│   └── Repositories/             # Lógica que une API + Banco (LoginRepository, TaskRepository)
├── Features/
│   ├── ItemList/
│   │   ├── TaskListViewModel.swift
│   │   └── TaskListView.swift
│   ├── Login/
│   │   ├── FormUserModel.swift
│   │   ├── FormUserView.swift
│   │   ├── LoginViewModel.swift
│   │   └── LoginView.swift
│   └── Projects/
│       ├── ListProjectsViewModel.swift
│       ├── ListProjectsView.swift
│       └── ProjectRowView.swift
└── Views/
    └── Utils/                    # SimpleMessageButton, SimpleMessageView
```
