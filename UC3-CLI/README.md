# UC3 · Claude Code CLI on macOS with Microsoft Entra ID and AgentCore Gateway

[Guide index](../README.md)

## IdP Config (Entra ID)

Select your organization’s directory in the [Microsoft Entra admin center](https://entra.microsoft.com/). Register Claude Code as an application, then assign access to the people who will use the gateway.

### Register the application

1. Go to **Entra ID → App registrations → New registration**.
2. Enter a **Name** for the application, such as `claude-agentcore-lab`.
3. Under **Supported account types**, select the current directory only (**Single tenant**).
4. Leave **Redirect URI** blank and select **Register**.

![Registration form for claude-agentcore-lab with Single tenant only selected and Redirect URI left blank.](images/entra-01-registration.png)

Under **Overview → Essentials**, copy the two IDs below. You’ll need them to configure the gateway and Claude Code. Skip **Object ID**.

![Essentials with the Application (client) ID, Object ID and Directory (tenant) ID values masked.](images/entra-02-overview.png)

| Entra ID field | Where to use it |
| --- | --- |
| **Application (client) ID** | In the gateway’s **Audiences** field and in `inferenceIdpOidc.clientId` in the CLI. |
| **Directory (tenant) ID** | In place of `<tenant-id>` in the issuer URL `https://login.microsoftonline.com/<tenant-id>/v2.0`. |

Give the client ID and the full issuer URL to the people configuring the [gateway](#gateway-config-aws-agentcore-gateway) and [Claude Code](#claude-cli-config).

### Set the CLI redirect URI

Go to **Authentication → Add Redirect URI → Mobile and desktop applications**. Paste the following URI into the custom URI field. Leave out the port number.

```text
http://127.0.0.1/gateway-sign-in/callback
```

![Add Redirect URI dialog with http://127.0.0.1/gateway-sign-in/callback in the custom URI field.](images/entra-03-redirect-uri.png)

Select **Configure**. On the **Redirect URI configuration** tab, check that the same URI appears under **Mobile and desktop applications**. If the form rejects the URI, add it to the application manifest as a public client redirect URI.

![Saved redirect URI http://127.0.0.1/gateway-sign-in/callback under Mobile and desktop applications for claude-agentcore-lab.](images/entra-03-redirect-uri-saved.png)

Claude Code is a public client. After sign-in, the browser passes the authorization code back to the CLI on the same computer. The CLI uses the OpenID Connect (OIDC) authorization code flow with PKCE. Don’t create a client secret. You can leave **implicit grant** and **device flow** disabled.

### Check permissions and consent

1. Open **API permissions**. By default, Claude Code requests the [OIDC scopes](https://code.claude.com/docs/en/settings-reference#inferenceidpoidc) `openid`, `profile`, `email` and `offline_access`. The screenshot below shows example delegated Microsoft Graph permissions. The `User.Read` permission shown there doesn’t replace `email`.
2. To add any missing permissions your organization requires, select **Add a permission → Microsoft Graph → Delegated permissions**. Select the permissions and choose **Add permissions**.
3. With **Assignment required?** set to **Yes**, [users can’t grant their own consent](https://learn.microsoft.com/en-us/entra/identity/enterprise-apps/application-sign-in-unexpected-user-consent-prompt). An administrator must review the full list and confirm that tenant-wide consent covers the required scopes. If consent is missing, the administrator selects **Grant admin consent for …** and confirms.
4. Refresh the page. The **Status** column should show **Granted for …** for each permission approved this way.

![Four delegated Microsoft Graph permissions with Granted for in the Status column after admin consent.](images/entra-04-permissions.png)

### Assign access to the application

Go to **Entra ID → Enterprise applications → All applications** and select the application you registered. Open **Properties**, set both **Enabled for users to sign-in?** and **Assignment required?** to **Yes**, then select **Save**.

![Properties for claude-agentcore-lab with sign-in enabled and assignment required.](images/entra-05-properties.png)

Go to **Users and groups → Add user/group → Users and groups**. Choose the users or groups, click **Select**, then **Assign**. Return to **Users and groups** to check the assignments. In the example below, both accounts have the **Default Access** role.

![Two users assigned the Default Access role.](images/entra-06-assignments.png)

Assignment lets a user sign in to the application. In AWS, grant permission to invoke the model to the [gateway IAM role](#check-the-gateway-iam-role).

## Gateway config (AWS AgentCore Gateway)

In the **Amazon Bedrock AgentCore** console, select the AWS Region for your deployment. This example uses `eu-west-1` (Ireland).

1. Go to **Resources → Gateways → Create gateway**.
2. Under **Gateway details → Gateway name**, enter a name such as `example-gateway`.
3. Under **Permissions → IAM permissions**, select **Create default role**, then choose **Next**.

### Connect the gateway to Entra ID

Under **Configure Inbound Identity**, select **Use JSON Web Tokens (JWT)**. Under **JWT schema configuration**, select **Use existing Identity provider configurations** to use the application you registered in Entra ID.

![Configure Inbound Identity with JWT and an existing identity provider selected. Allowed audiences is checked and Allowed clients is unchecked.](images/aws-00-existing-idp.png)

Use the IDs from the application’s **Overview** page. Complete the fields in the order shown.

| Field | What to do |
| --- | --- |
| **Discovery URL** | Paste `https://login.microsoftonline.com/<tenant-id>/v2.0/.well-known/openid-configuration`. Replace `<tenant-id>` with the **Directory (tenant) ID**. |
| **Allowed audiences → Audiences** | Select **Allowed audiences** and paste the **Application (client) ID**. The gateway compares it with the ID token’s `aud` claim. |
| **Allowed clients** | Clear this checkbox. The **Clients** field should disappear. This option checks a separate claim, `client_id`. |

Select **Next**. Keep the full **Discovery URL** for the gateway. The issuer URL in the CLI ends in `/v2.0`.

### Add a Bedrock Runtime target

1. Under **Add targets**, select **Inference target**.
2. Enter `bedrock-runtime` as the **Target name**. You’ll use the same name before the slash in each model ID.
3. Select **Do not use passthrough** so the gateway can choose a target based on the model name.
4. Set **Model source** to **Bedrock Runtime** and **Outbound Auth configurations** to **IAM Role**.

![Inference target named bedrock-runtime with Do not use passthrough, Bedrock Runtime and IAM Role selected.](images/aws-01-inference-target.png)

Under **Review and create**, check the following values.

| Section | What to check |
| --- | --- |
| **Inbound identity** | **Inbound Auth type** is **JWT** and **JWT schema configuration** is **Existing**. |
| **Allowed audiences** and **Allowed clients** | The first field contains the Entra client ID. The second shows **Disabled**. |
| **Targets** | The `bedrock-runtime` target shows **Inference** and **Connector - Bedrock Runtime**. |

Select **Create Gateway**.

### Check the gateway IAM role

Find **IAM role** under **Configuration → Gateway details**. Open that role under **IAM → Roles** and select **Permissions**. Expand the policies and compare their actions, resources and conditions with the examples below. Avoid attaching duplicate policies if the role already has the required permissions.

![Permissions policies with two Customer managed entries. The console truncates both names.](images/aws-03-iam-policies.png)

In all three JSON examples, replace the fictitious account number `123456789012`, gateway name `example-gateway` and Region `eu-west-1` with your deployment values. Check the ARNs and conditions too. Leave `${aws:PrincipalAccount}` unchanged. IAM substitutes the account number when it evaluates the request.

#### Permissions policies

Open the [AgentCore base policy (JSON)](iam/gateway-base.json) and check both statements.

- `bedrock-agentcore:GetGateway` allows the role to read details of gateways matching `gateway/example-gateway-*`.
- `bedrock-agentcore:GetConfigurationBundleVersion` covers `configuration-bundle/*`. The resource owner’s account must match the caller’s account and the request must go to `eu-west-1`.

Check the three groups of permissions in the [Bedrock policy (JSON)](iam/bedrock-runtime.json) separately.

| Operation | Scope of the example policy |
| --- | --- |
| Model discovery | Seven `List…` actions apply to `Resource: "*"`. The `aws:RequestedRegion` condition restricts requests to `eu-west-1`. |
| Model invocation and streaming | `bedrock:InvokeModel` and `bedrock:InvokeModelWithResponseStream` apply to `Resource: "*"`. The only condition is that `aws:ResourceAccount` equals `123456789012`. It does not restrict the request Region. |
| Guardrail use | `bedrock:ApplyGuardrail` covers `guardrail/*` in the specified account in `eu-west-1`. This permission alone neither enables a guardrail nor requires its use. |

Compare the list with the [AWS requirements for Bedrock Runtime](https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/gateway-target-inference-invokemodel.html). Without catalog access, the target may never reach **Ready**. Before deployment, restrict invocations to approved models and inference profiles. Grant guardrail access only if you use a guardrail.

#### Trust policy

On the **Trust relationships** tab, compare the [trust policy (JSON)](iam/gateway-trust.json) with the role settings. Check that the `bedrock-agentcore.amazonaws.com` service can call `sts:AssumeRole` only for the intended account and gateway.

- `aws:SourceAccount` contains the gateway’s account number, `123456789012` in this example.
- `aws:SourceArn` specifies an ARN in `eu-west-1` ending in `gateway/example-gateway-*`. Use the same prefix as in `GetGateway`.

### Check that the gateway and target are ready

Return to **Configuration** in AgentCore. Under **Inbound Auth**, compare **Discovery URL** and **Allowed audiences** with the application details in Entra ID.

Wait for **Ready** in both **Gateway details** and the target row under **Targets**. Check that the **Path** column shows `/inference`. Open the target and verify **Pass-through → Not passthrough** and **Outbound Auth configurations → IAM roles**.

![The bedrock-runtime row in Targets shows Ready, the /inference path and the Connector - Bedrock Runtime target type.](images/aws-02-target-ready.png)

### Data retention for Fable 5.2

If you use [Claude Fable 5.2 from Ireland](https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-anthropic-claude-fable-5-2.html), use the `global.anthropic.claude-fable-5-2` profile. If you use only Opus, Sonnet or Haiku 5.5, skip to [sharing the settings with IT](#share-the-gateway-url-and-model-id-with-it).

**Check your organization’s policies first.** Under standard terms, Amazon Bedrock stores all Fable 5.2 inputs and outputs in AWS for up to 30 days for [abuse detection](https://docs.aws.amazon.com/bedrock/latest/userguide/abuse-detection.html). AWS staff may review data flagged by the classifier. Programs such as EFS or EDC may have different terms.

**Check which requests the change affects.** The account setting applies to all Bedrock Runtime calls that inherit it in `eu-west-1`. An explicit Bedrock project setting takes precedence. Configure Mantle and invocation logging separately.

The `aws_review` mode sets the maximum permitted retention. Enabling it alone doesn’t extend retention for standard Opus, Sonnet and Haiku 5.5 models that support `none`. For other models, see the [AWS guidance for mixed-model projects](https://docs.aws.amazon.com/bedrock/latest/userguide/data-retention.html).

If your project inherits the account settings, run the following commands as an administrator in the intended AWS account. The Claude Code launch scripts leave these settings unchanged.

**Read the current mode.**

```bash
aws bedrock get-account-data-retention --region eu-west-1
```

**Only after approval**, set the mode to `aws_review` if it isn’t already active.

```bash
aws bedrock put-account-data-retention --mode aws_review --region eu-west-1
```

**Confirm the change.** Read the setting again. The result should show `aws_review`.

```bash
aws bedrock get-account-data-retention --region eu-west-1
```

### Share the gateway URL and model ID with IT

- **Gateway URL** — Copy the **Gateway resource URL** from **Gateway details**. Keep `https://` and the full hostname. Replace the trailing `/mcp` with `/inference`. Use this value for `ANTHROPIC_BASE_URL` in [step 2](#2-check-managed-settings). Claude Code appends `/v1/messages` automatically.
- **Full model ID** — Combine the **Target name**, a slash and the model or inference profile ID, for example `bedrock-runtime/eu.anthropic.claude-opus-5-5`. In [step 3](#3-start-claude-code), you’ll use this value for `--model` (A) or `model` (B).

## Claude CLI config

### Prerequisites

You’ll need a Mac with your company’s version of Claude Code, Terminal and a browser. Make sure you have access to the Entra ID application and can complete your company’s sign-in process, including MFA.

Ask IT for the **tenant ID**, the application’s public **client ID**, the gateway URL ending in `/inference` and the full model ID in the form `target-name/model-id`.

Run `claude` and `bash` commands in Terminal. Enter commands starting with `/` in Claude Code.

<details>
<summary>How sign-in and model invocation work</summary>

```mermaid
sequenceDiagram
    participant C as Claude Code
    participant B as Browser
    participant E as Entra ID
    participant G as AgentCore Gateway
    participant R as Bedrock Runtime
    C->>B: Press Enter at startup or after /login
    B->>E: Work account and MFA
    E-->>B: Redirect with authorization code
    B-->>C: Code via 127.0.0.1
    C->>E: Exchange code
    E-->>C: ID token
    C->>G: /inference/v1/messages + ID token and model
    G->>G: Validate token and aud
    G->>R: bedrock-runtime via the gateway IAM role
    R-->>G: Model response
    G-->>C: Reply to hello
```

</details>

### 1. Check your Claude Code version

Run this command in Terminal.

```bash
claude --version
```

Check that the version is **2.1.347 or later**. Earlier versions ignore `inferenceIdpOidc`. If needed, update Claude Code using your company’s approved process and check the version again.

### 2. Check managed settings

If IT has deployed an **MDM** profile, go to [step 3](#3-start-claude-code). Don’t create a second file.

If IT has authorized you to configure the Mac locally, use `/Library/Application Support/ClaudeCode/managed-settings.json`. If the file already exists, work with IT to merge the entries and preserve existing policies. Don’t replace the entire file or move the settings into your user or project configuration.

The base settings below are for [option A](#a-models-in-the-script). The full example in [option B](#b-models-in-managed-settings) already includes them. Use a single source of managed settings in either case.

```json
{
  "env": {
    "ANTHROPIC_BASE_URL": "https://<gateway-id>.gateway.bedrock-agentcore.eu-west-1.amazonaws.com/inference",
    "CLAUDE_CODE_USE_BEDROCK": "0",
    "CLAUDE_CODE_USE_MANTLE": "0"
  },
  "inferenceIdpOidc": {
    "clientId": "<client-id>",
    "issuer": "https://login.microsoftonline.com/<tenant-id>/v2.0"
  }
}
```

Check three things before saving.

- Set `ANTHROPIC_BASE_URL` to the full HTTPS URL from IT, including the trailing `/inference`.
- Set `clientId` to the **Application (client) ID**. In `issuer`, replace `<tenant-id>` with the **Directory (tenant) ID**. Keep `inferenceIdpOidc` at the same level as `env` and omit `redirectPort`.
- Leave `CLAUDE_CODE_USE_BEDROCK` and `CLAUDE_CODE_USE_MANTLE` set to `"0"`. This disables direct CLI connections to Bedrock Runtime and Mantle. The gateway uses its IAM role to invoke models on Bedrock Runtime.

### 3. Start Claude Code

Choose the option specified by IT. Use these examples only for testing. Both pass the same user ID for everyone.

If IT specifies a model other than the default Opus 5.5, set the `MODEL` variable in script A or the `model` field in the managed settings for B to the full model ID from IT.

| Where are the models configured? | Which script should I run? |
| --- | --- |
| [A. In the script](#a-models-in-the-script) | `start-gateway.sh` sets the aliases and passes the model via `--model`. |
| [B. In managed settings](#b-models-in-managed-settings) | `start-gateway-managed.sh` uses the settings deployed by IT. |

In Terminal, switch to a trusted project directory that contains no sensitive data. Check the path with `pwd`. Save the script as plain text and run it with `bash`. Don’t paste the entire script into Terminal because `exec` would replace your current shell.

Check the target name and profile IDs against the details from IT. If the target name differs from `bedrock-runtime`, change the prefix before the slash in every model ID. The `opus`, `sonnet` and `haiku` aliases point to EU inference profiles for version 5.5. Before using the optional `fable` alias for the global Fable 5.2 profile, check the [retention policy](#data-retention-for-fable-52).

In both scripts, `env -u` removes five variables inherited from the shell for this launch only. [Managed `env`](https://code.claude.com/docs/en/settings-reference#env) takes precedence and can set them again. JSON has no equivalent of `env -u`.

The `--permission-mode default` flag enables [manual mode](https://code.claude.com/docs/en/permission-modes). When Claude Code requests permission to run a command or edit a file, review the action and approve or deny it. Claude Code permission rules still apply. This flag doesn’t change IAM permissions or how you sign in with Entra ID.

#### A. Models in the script

Keep the base settings from step 2. Download [start-gateway.sh](scripts/start-gateway.sh) or copy the code below to `$HOME/start-gateway.sh`. As written, the script starts Claude Code with Opus 5.5.

```bash
#!/usr/bin/env bash
set -eu

# Enable automatic model discovery from AgentCore Gateway
export CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1

# Default model aliases - EU inference profiles
export ANTHROPIC_DEFAULT_OPUS_MODEL="bedrock-runtime/eu.anthropic.claude-opus-5-5"
export ANTHROPIC_DEFAULT_SONNET_MODEL="bedrock-runtime/eu.anthropic.claude-sonnet-5-5"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="bedrock-runtime/eu.anthropic.claude-haiku-5-5"

# Fable - Global inference profile
export ANTHROPIC_DEFAULT_FABLE_MODEL="bedrock-runtime/global.anthropic.claude-fable-5-2"

# Default startup model
MODEL="$ANTHROPIC_DEFAULT_OPUS_MODEL"

# Start Claude Code through AgentCore Gateway
exec env \
    -u ANTHROPIC_API_KEY \
    -u ANTHROPIC_AUTH_TOKEN \
    -u AWS_BEARER_TOKEN_BEDROCK \
    -u ANTHROPIC_CUSTOM_MODEL_OPTION \
    -u ANTHROPIC_CUSTOM_MODEL_OPTION_NAME \
    CLAUDE_CODE_EXTRA_BODY='{"metadata":{"user_id":"claude-code-lab"}}' \
    claude \
        --permission-mode default \
        --model "$MODEL"
```

Run the script from your project directory.

```bash
bash "$HOME/start-gateway.sh"
```

Continue to [sign-in](#4-sign-in-with-entra-id).

#### B. Models in managed settings

Before deployment, ask IT to test this option on the target Mac. The example below includes the settings from step 2.

If you configure the profile for users, replace `<gateway-id>`, `<client-id>` and `<tenant-id>` with the correct values. Merge the entries into the existing MDM profile or system file, preserving all other policies and keeping a single `env` object.

The `model` field alongside `env` sets Opus 5.5 as the default. The script omits `--model`, so an `ANTHROPIC_MODEL` variable inherited from the shell can override this choice.

```json
{
  "env": {
    "ANTHROPIC_BASE_URL": "https://<gateway-id>.gateway.bedrock-agentcore.eu-west-1.amazonaws.com/inference",
    "CLAUDE_CODE_USE_BEDROCK": "0",
    "CLAUDE_CODE_USE_MANTLE": "0",
    "CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY": "1",
    "ANTHROPIC_DEFAULT_OPUS_MODEL": "bedrock-runtime/eu.anthropic.claude-opus-5-5",
    "ANTHROPIC_DEFAULT_SONNET_MODEL": "bedrock-runtime/eu.anthropic.claude-sonnet-5-5",
    "ANTHROPIC_DEFAULT_HAIKU_MODEL": "bedrock-runtime/eu.anthropic.claude-haiku-5-5",
    "ANTHROPIC_DEFAULT_FABLE_MODEL": "bedrock-runtime/global.anthropic.claude-fable-5-2",
    "CLAUDE_CODE_EXTRA_BODY": "{\"metadata\":{\"user_id\":\"claude-code-lab\"}}"
  },
  "model": "bedrock-runtime/eu.anthropic.claude-opus-5-5",
  "inferenceIdpOidc": {
    "clientId": "<client-id>",
    "issuer": "https://login.microsoftonline.com/<tenant-id>/v2.0"
  }
}
```

Once IT has deployed the settings, download [start-gateway-managed.sh](scripts/start-gateway-managed.sh) or copy the code below to `$HOME/start-gateway-managed.sh`.

```bash
#!/usr/bin/env bash
set -eu

exec env \
    -u ANTHROPIC_API_KEY \
    -u ANTHROPIC_AUTH_TOKEN \
    -u AWS_BEARER_TOKEN_BEDROCK \
    -u ANTHROPIC_CUSTOM_MODEL_OPTION \
    -u ANTHROPIC_CUSTOM_MODEL_OPTION_NAME \
    claude --permission-mode default
```

Run the script from your project directory.

```bash
bash "$HOME/start-gateway-managed.sh"
```

### 4. Sign in with Entra ID

When Claude Code starts, look for **Sign in to your organization's gateway**. If asked to trust the directory, check the path before accepting.

![Claude Code sign-in at startup with the username and gateway URL masked.](images/gateway-00-signin.png)

To open this screen manually or return to it after pressing **Esc**, enter `/login` in Claude Code.

![Organization gateway sign-in screen after entering /login.](images/gateway-01-login.png)

Compare **Sign-in page** and **Gateway** with the addresses from IT. If both match, press **Enter**. In your browser, choose your work account and complete the required authentication steps, including MFA.

When you see **Return to Claude Code**, close the tab and return to Terminal. Wait for Claude Code to finish signing you in.

![Browser confirmation showing Return to Claude Code and instructions to close the tab.](images/gateway-return.png)

### 5. Verify your account and gateway URL

Enter the following command in Claude Code.

```text
/status
```

Check two fields on the **Status** tab.

![Anthropic base URL and Gateway sign-in labels on the Status tab.](images/gateway-status.png)

- **Anthropic base URL** — Compare the full URL with the gateway URL from IT. It should end in `/inference`.
- **Gateway sign-in** — Check that you see your work account.

### 6. Check the model’s response

Close **Status** and send a short message in the same session. Invoking the model may incur a charge.

```text
hello
```

A text reply should appear below your message. The wording may differ from the example. Once you see a reply, the test is complete.

![Claude Code replies to hello with “Hi! What would you like to work on today?”.](images/gateway-hello.png)

#### How to view available models

In Claude Code, type `/model` and press **Enter**. Look at the model name and the description beside it. **From gateway** means Claude Code retrieved the entry from the gateway and the gateway supplied no description. The label alone doesn’t confirm permission to invoke the model.

![Claude Code model list showing From gateway and EU inference profile IDs beside Haiku and Opus models.](images/gateway-models.png)

In both options, `ANTHROPIC_BASE_URL` points to AWS AgentCore Gateway. With this configuration, every model request from Claude Code goes through the gateway to Amazon Bedrock Runtime. This includes entries with their own descriptions and aliases that may appear as **Custom Sonnet model**, for example.

Press **Esc** to return to the conversation without changing models.

### Documentation

- AWS — [Create a gateway in the console](https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/gateway-create-console.html) · [Inbound JWT authorization](https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/gateway-inbound-auth.html)
- [Anthropic — Company sign-in for a gateway](https://code.claude.com/docs/en/llm-gateway-rollout#set-up-sign-in-with-company-accounts)
- [Anthropic — Managed settings and MDM](https://code.claude.com/docs/en/managed-settings)
- [Anthropic — inferenceIdpOidc fields](https://code.claude.com/docs/en/settings-reference#inferenceidpoidc)
- Anthropic — [Gateway model discovery](https://code.claude.com/docs/en/llm-gateway-protocol#model-discovery) · [Model configuration](https://code.claude.com/docs/en/model-config) · [Environment variables](https://code.claude.com/docs/en/env-vars)
- Microsoft Learn — [Register an application](https://learn.microsoft.com/en-us/entra/identity-platform/quickstart-register-app) · [Redirect URI](https://learn.microsoft.com/en-us/entra/identity-platform/how-to-add-redirect-uri) · [Authorization code flow and PKCE](https://learn.microsoft.com/en-us/entra/identity-platform/v2-oauth2-auth-code-flow) · [Admin consent](https://learn.microsoft.com/en-us/entra/identity/enterprise-apps/grant-admin-consent) · [Assign users and groups](https://learn.microsoft.com/en-us/entra/identity/enterprise-apps/assign-user-or-group-access-portal)
- [AWS — Inference targets, model routing and the gateway IAM role](https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/gateway-target-inference-provider.html)
