# Dashboard

Projeto de uma dashboard de issues do GitHub.

## Estado atual

O projeto está em construção. Hoje existe:

- Leitura do client ID a partir do `GitHubApp.plist`.
- Guarda dos tokens no Keychain (`TokenStore`) e a base da renovação (`AuthManager`).
- Telas de estudo: login com formulário, lista de projetos e lista de tarefas com SwiftData.

Ainda **não** existe:

- Login por device flow. A tela de login mostra um formulário de usuário e senha que não
  autentica em lugar nenhum.
- Renovação de token contra o GitHub. Falta apontar para
  `https://github.com/login/oauth/access_token`, mandar `client_id` e `grant_type` e ler o
  campo `refresh_token_expires_in`.
- Leitura de issues. A lista de tarefas usa dados locais de exemplo.

O restante deste README descreve como o login vai funcionar e a configuração que ele exige.

## Como rodar

O login vai usar um GitHub App com device flow, e o app vai ler as issues dos repositórios
onde esse GitHub App está instalado. O app só precisa do **client ID**: não existe
client secret nem chave privada no binário, porque o GitHub dispensa o secret no refresh
quando o token veio do device flow.

O client ID não é segredo (qualquer cliente de device flow expõe o seu), mas ele fica fora
do git pra cada pessoa usar o próprio GitHub App.

### 1. Registrar o GitHub App

1. No GitHub, abra **Settings > Developer settings > GitHub Apps > New GitHub App**.
2. Preencha:
   - **GitHub App name:** qualquer nome livre (o nome é global no GitHub).
   - **Homepage URL:** o endereço deste repositório.
   - **Callback URL:** deixe vazio. O device flow não usa redirect.
   - **Expire user authorization tokens:** marcado. É isso que gera o refresh token.
   - **Request user authorization (OAuth) during installation:** desmarcado.
   - **Enable Device Flow:** marcado.
   - **Webhook > Active:** desmarcado. O app não recebe eventos.
3. Permissões (só leitura):

   | Onde | Permissão | Nível | Pra quê |
   |---|---|---|---|
   | Repository | Metadata | Read-only | Obrigatória; listar repositórios e dados básicos. |
   | Repository | Issues | Read-only | Ler issues, labels e milestones. |

   Mais nada: nenhuma permissão em **Organization** nem em **Account**, e nada de
   **Repository > Projects**.
4. **Where can this GitHub App be installed?** Only on this account.
5. Clique em **Create GitHub App** e copie o **Client ID** (começa com `Iv`). Não é o App ID.
   Não gere client secret nem private key: o app não usa nenhum dos dois.
6. Na página do app, clique em **Install App**, instale na sua conta e escolha
   **Only select repositories**, marcando só os repositórios cujas issues o app deve ler.
   O token de usuário só enxerga os repositórios onde o app está instalado; pra incluir outro
   depois, é só editar a instalação.

### 2. Configurar o client ID

```sh
cp Config/GitHubApp.example.plist Dashboard/Config/GitHubApp.plist
```

Edite `Dashboard/Config/GitHubApp.plist` e troque `COLOQUE_SEU_CLIENT_ID` pelo Client ID.
O arquivo está no `.gitignore`. Confira antes do primeiro commit:

```sh
git check-ignore -v Dashboard/Config/GitHubApp.plist
```

Se o comando não imprimir nada, o arquivo **não** está ignorado. Pare e corrija o `.gitignore`.

### 3. Rodar

Abra `Dashboard.xcodeproj` no Xcode, escolha um simulador e rode. O projeto usa o SDK 27.2
(iOS, macOS e visionOS), então precisa de um Xcode que o traga. Sem o `GitHubApp.plist` o
app abre, mas a tela de login mostra um erro genérico no lugar do client ID.

Tokens: o access token dura 8 horas e o refresh token 6 meses. Depois disso, login de novo.
Referências: [Generating a user access token for a GitHub App](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-a-user-access-token-for-a-github-app)
e [Refreshing user access tokens](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/refreshing-user-access-tokens).

## Tecnologias

- Swift
- SwiftUI
- Xcode
