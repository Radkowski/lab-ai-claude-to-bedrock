# Claude and Amazon Bedrock — compare configurations

Choose a sign-in method and a client. Select a configuration name to see how a request reaches the model and open the setup guide. Select an architecture diagram to view it at full size.

| Name | Description | Authentication method | Client application | Runtime | Connection | Additional components |
|---|---|---|---|---|---|---|
| [UC1-CLI](#uc1-cli) | Work in the terminal with an AWS profile | AWS SSO | Claude Code CLI | Bedrock Runtime | Direct | AWS CLI for SSO sign-in |
| [UC1-Desktop](#uc1-desktop) | Chat on a Mac using the same profile as the CLI | AWS SSO | Claude Desktop | Bedrock Runtime | Direct | Desktop detects Claude Code settings during setup |
| [UC2-CLI](#uc2-cli) | Use Mantle in the terminal or let the model ID select the API | AWS SSO | Claude Code CLI | Bedrock Mantle, optionally with Bedrock Runtime | Direct | A startup script selects the CLI mode |
| [UC2-Desktop](#uc2-desktop) | Chat through Mantle with an API key or a short-lived token | AWS — Bedrock API key or AWS SSO | Claude Desktop | Bedrock Mantle | Direct | [Local token generator](UC2-Desktop/README.md) for SSO, supplied separately |
| [UC3-CLI](#uc3-cli) | Sign in with a work account from the terminal | Microsoft Entra ID (OIDC) | Claude Code CLI | Bedrock Runtime | Via AWS AgentCore Gateway | Startup script and gateway IAM role |
| [UC3-Desktop](#uc3-desktop) | Sign in with a work account on a Mac | Microsoft Entra ID (OIDC) | Claude Desktop | Bedrock Runtime | Via AWS AgentCore Gateway | Gateway IAM role and optional JSON template |

## UC1-CLI

[![Claude Code uses temporary AWS SSO credentials to call Bedrock Runtime directly.](diagrams/UC1-CLI.svg)](diagrams/UC1-CLI.svg)

<details>
<summary>View the request sequence</summary>

```mermaid
sequenceDiagram
    participant U as User
    participant S as AWS SSO
    participant C as Claude Code CLI
    participant R as Bedrock Runtime
    U->>S: Sign in via AWS CLI
    S-->>U: Active SSO session
    U->>C: Select profile and region
    C->>S: AWS SSO profile
    S-->>C: Role credentials
    U->>C: Prompt
    C->>R: Signed model request
    R-->>C: Model response
    C-->>U: Display in terminal
```

</details>

Use this setup if you work in the terminal and have an AWS profile with access to models in Bedrock Runtime. Sign in with `aws sso login`, then select the same profile and your Bedrock region in Claude Code. Your Bedrock region can differ from your SSO sign-in region.

Claude Code signs requests with temporary credentials for your AWS role. You do not need an additional script or gateway.

[Setup guide](UC1-CLI/README.md)

## UC1-Desktop

[![Claude Desktop reads the AWS profile from Claude Code settings and calls Bedrock Runtime directly.](diagrams/UC1-Desktop.svg)](diagrams/UC1-Desktop.svg)

<details>
<summary>View the request sequence</summary>

```mermaid
sequenceDiagram
    participant U as User
    participant D as Claude Desktop
    participant P as AWS profile
    participant R as Bedrock Runtime
    U->>D: Sign in with Bedrock
    D->>D: Read Claude Code settings
    D-->>U: Detected profile and region
    U->>D: Continue with Bedrock
    D->>P: Use AWS SSO session
    P-->>D: Role credentials
    U->>D: Prompt
    D->>R: Signed model request
    R-->>D: Model response
    D-->>U: Display in chat
```

</details>

If you already use [UC1-CLI](#uc1-cli) on the same Mac, Claude Desktop can read the AWS profile and region from your Claude Code settings. Check the detected values, confirm them, and complete SSO sign-in in your browser if prompted.

Desktop calls Bedrock Runtime directly. You can close the terminal once setup is complete. Select **Test connection** to make a short request to the model.

[Setup guide](UC1-Desktop/README.md)

## UC2-CLI

[![Claude Code uses AWS SSO and routes each request to Mantle or, in mixed mode, to Bedrock Runtime by model ID.](diagrams/UC2-CLI.svg)](diagrams/UC2-CLI.svg)

<details>
<summary>View the request sequence</summary>

```mermaid
sequenceDiagram
    participant U as User
    participant C as Claude Code CLI
    participant M as Bedrock Mantle
    participant R as Bedrock Runtime
    U->>C: Start with SSO profile
    U->>C: Prompt
    alt Mantle model
        C->>M: Messages API
        M-->>C: Model response
    else Runtime in mixed mode
        C->>R: InvokeModel
        R-->>C: Model response
    end
    C-->>U: Display in terminal
```

</details>

Use this setup to access Mantle with AWS SSO. After signing in, run one of the [two startup scripts](UC2-CLI/README.md#5-choose-a-startup-script).

- **Mantle only** — `start-mantle.sh` enables Mantle and disables Runtime.
- **Mixed mode** — `start-mantle-runtime.sh` enables both APIs. Claude Code selects the API based on the model ID. For example, it sends `anthropic.claude-haiku-4-5` requests to Mantle and `us.anthropic.claude-sonnet-4-6` requests to Runtime.

Mixed mode requires separate IAM permissions for each API. The script sets the options and starts Claude Code. Each request goes directly to the selected service. If one API returns an error, Claude Code does not retry the request through the other API.

[Setup guide](UC2-CLI/README.md)

## UC2-Desktop

[![Claude Desktop calls Mantle directly with a Bedrock API key or a short-lived token from a local helper.](diagrams/UC2-Desktop.svg)](diagrams/UC2-Desktop.svg)

<details>
<summary>View the request sequence</summary>

```mermaid
sequenceDiagram
    participant U as User
    participant D as Claude Desktop
    participant H as Token generator
    participant M as Bedrock Mantle
    alt API key
        U->>D: Save Bedrock API key
    else AWS SSO
        U->>U: aws sso login
        D->>H: Request token
        H->>H: Sign with SSO credentials
        H-->>D: Short-lived token
    end
    U->>D: Prompt
    D->>M: Message with bearer token
    M-->>D: Model response
    D-->>U: Display in chat
```

</details>

In Mantle mode, Claude Desktop does not use an AWS profile directly. Choose the authentication method your organization allows.

- **Static API key** — Save an approved Bedrock API key in Desktop. This option works without the AWS CLI or Python.
- **Helper script** — Obtain the token generator package from your administrator and sign in using the AWS CLI. Desktop runs the local Python script when it needs a token. The script uses your SSO role credentials to generate a token valid for up to 15 minutes. Desktop sends your conversation directly to Mantle.

The guides do not include the token generator or its installer. For option B, the token signing region must match the Mantle endpoint in Desktop. The example uses `eu-west-1` for both. Changing the region in Desktop alone does not change the region used to sign the token.

[Setup guide](UC2-Desktop/README.md)

## UC3-CLI

[![Claude Code sends an Entra ID token to AgentCore Gateway, which uses its IAM role to call Bedrock Runtime.](diagrams/UC3-CLI.svg)](diagrams/UC3-CLI.svg)

<details>
<summary>View the request sequence</summary>

```mermaid
sequenceDiagram
    participant C as Claude Code CLI
    participant B as Browser
    participant E as Entra ID
    participant G as AgentCore Gateway
    participant R as Bedrock Runtime
    C->>B: Startup or /login
    B->>E: Use work account
    E-->>B: Redirect with code
    B-->>C: /gateway-sign-in/callback
    C->>E: Exchange code
    E-->>C: ID token
    C->>G: ID token, model and message
    G->>G: Check JWT and aud
    G->>R: Use gateway IAM role
    R-->>G: Model response
    G-->>C: Display in terminal
```

</details>

Use this setup if your organization provides access to models through AWS AgentCore Gateway and you want to sign in to the CLI with Microsoft Entra ID. Start the sign-in flow when Claude Code opens or enter `/login`. After authentication, the browser redirects you to the CLI at `http://127.0.0.1/gateway-sign-in/callback`.

The [model alias script](UC3-CLI/scripts/start-gateway.sh) sets the aliases and selects the initial model. The [managed settings script](UC3-CLI/scripts/start-gateway-managed.sh) uses the configuration deployed by IT. In both cases, the client sends an ID token to the gateway. The gateway checks the token’s audience (`aud`) and calls Runtime using its own IAM role.

[Setup guide](UC3-CLI/README.md)

## UC3-Desktop

[![Claude Desktop sends an Entra ID token to AgentCore Gateway, which uses its IAM role to call Bedrock Runtime.](diagrams/UC3-Desktop.svg)](diagrams/UC3-Desktop.svg)

<details>
<summary>View the request sequence</summary>

```mermaid
sequenceDiagram
    participant D as Claude Desktop
    participant B as Browser
    participant E as Entra ID
    participant G as AgentCore Gateway
    participant R as Bedrock Runtime
    D->>D: Enter settings or import JSON
    D->>B: Sign in to organization
    B->>E: Use work account
    E-->>B: Redirect with code
    B-->>D: /callback
    D->>E: Exchange code
    E-->>D: ID token
    D->>G: ID token, model and message
    G->>G: Check JWT and aud
    G->>R: Use gateway IAM role
    R-->>G: Model response
    G-->>D: Display in chat
```

</details>

In Claude Desktop on your Mac, select **Gateway** and **Identity provider sign-in (OIDC)**. Enter the gateway settings manually or fill in your organization’s details in a template and import it. Choose [10 EU profiles](UC3-Desktop/configs/claude-desktop-entra-gateway-eu-10.example.json) or [10 EU profiles plus Fable 5.2 Global](UC3-Desktop/configs/claude-desktop-entra-gateway-eu-10-plus-fable-global.example.json). Before using the global profile, review the [rules for data retention and processing outside the EU](UC3-Desktop/README.md#fable-global).

Desktop receives the authorization code at `http://127.0.0.1/callback`. If the CLI and Desktop share an Entra ID app registration, register both redirect URIs. The gateway’s IAM role grants access to Runtime. To check access to a particular model, select it in a new chat and send a short test message.

[Setup guide](UC3-Desktop/README.md)

## Gateway setup for both UC3 clients

[AWS gateway setup](UC3-CLI/README.md#gateway-config-aws-agentcore-gateway) · [JWT and Entra ID](UC3-CLI/README.md#connect-the-gateway-to-entra-id) · [IAM role and JSON examples](UC3-CLI/README.md#check-the-gateway-iam-role)

---

When downloading the guides, keep the `diagrams` folder alongside the six guide folders so that links to images, scripts and configuration examples work. View the request sequences on GitHub or in a Markdown viewer that supports Mermaid.
