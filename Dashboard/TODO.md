O que eu preciso fazer:

1. Defina o modelo de projeto. (feito: ProjectModel)
Comece com ProjectModel: identificador, nome e descrição. Pense: quais dados pertencem ao projeto e quais pertencem às tarefas?

2. Mostre alguns projetos locais. (feito: ListProjects, com um exemplo só)
Crie três exemplos e exiba usando List e ForEach. Aqui você pratica Identifiable e entende como o SwiftUI transforma dados em interface.

3. Extraia a apresentação de um projeto. (feito: ProjectRowView)
Crie uma ProjectRow que recebe um projeto e mostra nome e descrição. Ela pode receber o modelo como let, pois só precisa exibi-lo.

4. Faça a navegação para o quadro. (feito: NavigationStack no ContentView)
Explore NavigationStack e NavigationLink. Primeiro, a tela de destino pode mostrar apenas o nome do projeto selecionado.

5. Monte um quadro estático. (falta)
Experimente ScrollView(.horizontal), HStack e uma VStack para cada coluna. Comece com três colunas e cartões simples.

6. Transforme as tarefas em dados. (em parte: existe TaskItem, falta o enum de status e as colunas)
Crie um modelo de tarefa e um enum para os status. Depois, faça cada coluna mostrar as tarefas do status correspondente.

7. Adicione interação aos poucos. (falta)
Primeiro criar tarefa; depois mudar seu status por um menu. Deixe arrastar cartões e persistência para quando esse fluxo estiver funcionando.

- Integrar dados com CoreData e sincronismo com Cloud
- Login por device flow do GitHub, renovação de token e leitura de issues (ver README)


Estrutura atual:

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
│   │   ├── APIClient.swift       # Cliente HTTP genérico com async/await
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
    

Para implementar o fluxo de login usando o Github App
API: https://github.com/login/device/code     

https://docs.github.com/pt/apps/creating-github-apps/authenticating-with-a-github-app/generating-a-user-access-token-for-a-github-app#using-the-device-flow-to-generate-a-user-access-token
