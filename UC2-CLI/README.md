# UC2 · Claude Code CLI with Amazon Bedrock Mantle and AWS SSO

[Guide index](../README.md)

By default, you’ll run Claude Code with Mantle only. If you also need the Bedrock Runtime Invoke API, use option B. Both options use your corporate AWS SSO profile. You’ll check the settings in `/status` and send a test message.

Mantle provides access to Claude models through the Anthropic Messages API. [UC1 · Claude Code CLI](../UC1-CLI/README.md) uses the Invoke API in Amazon Bedrock Runtime. Both options can use the same SSO profile, but they require separate permissions and use different model ID formats.

```mermaid
flowchart TD
  A["Choose a profile and sign in with SSO"] --> B["Verify the account and role in AWS STS"]
  B --> C["Create and run the Mantle startup script"]
  C --> D["Check the provider, region, and model in /status"]
  D --> E["Send hello and check the response"]
```

## Prerequisites

- macOS or Linux with Bash, AWS CLI v2, and an approved version of Claude Code that supports [Bedrock Mantle](https://code.claude.com/docs/en/amazon-bedrock#use-the-mantle-endpoint).
- Access to your organization’s AWS IAM Identity Center (SSO), your profile name, and details of the account and role you should use.
- An approved region and the full ID of a model available to this account in Mantle. The service region may differ from the SSO sign-in region.
- A role with the `bedrock-mantle:CreateInference` permission to invoke the model and the `bedrock-mantle:CountTokens` permission to count tokens. The `bedrock:InvokeModel` and `bedrock:InvokeModelWithResponseStream` permissions from UC1 alone are insufficient.

Complete steps 1–6 in your terminal (Bash or zsh). In steps 7–8, enter commands and messages in Claude Code. The profile, region, and models in the screenshots are examples.

## 1. Check the tools

```bash
aws --version
claude --version
```

Both commands should return the tool’s version number, including `aws-cli/2.x` for the AWS CLI. If either tool is missing, follow your organization’s installation procedure and the instructions for the [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) or [Claude Code](https://code.claude.com/docs/en/setup). Run the checks again.

## 2. Choose an AWS SSO profile

```bash
aws configure list-profiles
```

Find your profile in the list. If it’s missing, ask your administrator for the SSO start URL or issuer URL and the SSO region. Run `aws configure sso`, sign in through your browser, select the account and role, then name the profile. List the profiles again.

In the commands that follow and in the script, replace `company-sso` with the name of your selected profile.

## 3. Sign in with AWS SSO

```bash
aws sso login --profile company-sso
```

Complete your organization’s sign-in process in the browser. Once you see the confirmation, return to the terminal and check that the AWS CLI reported a successful sign-in.

![Browser confirmation that you can close the AWS sign-in tab.](../UC1-CLI/images/cli-02-sso-success.png)

## 4. Verify your AWS account and role

```bash
aws sts get-caller-identity --profile company-sso --output json
```

Compare the number in `Account` with the expected account number. In the `Arn` field, find the role name between `assumed-role/` and the next slash. If the account or role is incorrect, stop and go back to step 2. The STS response confirms the profile’s identity. You’ll check model access in step 8.

![UserId, Account, and Arn fields in the AWS STS response with user and account details hidden.](images/mantle-01-identity.png)

## 5. Choose a startup script

Save the script you choose as plain text in your home directory. Choose one version of A. You can save option B separately. If a name is already in use, choose another and use it in step 6 as well. Adapt `AWS_PROFILE`, `AWS_REGION`, and `MODEL` using the table below. Do not store keys or tokens.

**Option A · Mantle only (default)** — `start-mantle.sh`

```bash
#!/usr/bin/env bash
set -eu

MODEL="anthropic.claude-haiku-4-5"

exec claude \
  --settings '{
    "env": {
      "AWS_PROFILE": "company-sso",
      "AWS_REGION": "us-east-1",
      "CLAUDE_CODE_USE_BEDROCK": "0",
      "CLAUDE_CODE_USE_MANTLE": "1"
    }
  }' \
  --model "$MODEL"
```

**Option A · Optional Opus 5 pin when starting with Haiku 4.5**

If you keep seeing `Opus: Opus 5.5 not available -- using Opus 5 for this session` at startup and you have access to Opus 5 in your chosen region, try this version in place of the standard option A. Save it as `start-mantle.sh` and use the option A command in step 6.

During [startup model checks](https://code.claude.com/docs/en/amazon-bedrock#startup-model-checks), Claude Code may fall back to an earlier version for the current session. Here, `ANTHROPIC_DEFAULT_OPUS_MODEL` pins the `opus` alias to Opus 5 for this run only. This may prevent the warning from recurring. The `--model` flag keeps Haiku 4.5 as the main model through Mantle. UC1 settings stay unchanged.

```bash
#!/usr/bin/env bash
set -eu

MODEL="anthropic.claude-haiku-4-5"

exec claude \
  --settings '{
    "env": {
      "AWS_PROFILE": "company-sso",
      "AWS_REGION": "eu-west-1",
      "CLAUDE_CODE_USE_BEDROCK": "0",
      "CLAUDE_CODE_USE_MANTLE": "1",
      "ANTHROPIC_DEFAULT_OPUS_MODEL": "anthropic.claude-opus-5"
    }
  }' \
  --model "$MODEL"
```

**Option B · Mantle and Bedrock Runtime (mixed mode)** — `start-mantle-runtime.sh`

```bash
#!/usr/bin/env bash
set -eu

MODEL="anthropic.claude-haiku-4-5"

exec claude \
  --settings '{
    "env": {
      "AWS_PROFILE": "company-sso",
      "AWS_REGION": "us-east-1",
      "CLAUDE_CODE_USE_BEDROCK": "1",
      "CLAUDE_CODE_USE_MANTLE": "1"
    }
  }' \
  --model "$MODEL"
```

| Setting | What to enter |
| --- | --- |
| `AWS_PROFILE` | The name of the profile you verified in step 4. |
| `AWS_REGION` | A region approved for Mantle and, for option B, also for Runtime. Claude Code determines the service endpoint automatically. |
| `MODEL` | The full Mantle ID with the `anthropic.` prefix and no API version suffix such as `:0`. Use the ID supplied by your administrator. Do not copy a Runtime inference profile with a `us.`, `eu.`, or `global.` prefix. |

All scripts enable Mantle and select the initial model with `--model`. Option A disables Runtime (`"0"`) and option B enables it (`"1"`). Mixed mode also requires the Runtime IAM permissions described in [UC1](../UC1-CLI/README.md).

**If you also use UC1**, leave its settings intact. Values in the [`env` block of a settings file](https://code.claude.com/docs/en/env-vars#precedence) can override values inherited from the shell. For this session only, `--settings` [takes precedence](https://code.claude.com/docs/en/settings#settings-precedence) over user, shared project, and local project settings for the same variables. Your organization’s managed settings take precedence over `--settings`.

## 6. Start Claude Code in the project directory

Go to a trusted project directory in your terminal and check the path with `pwd`. Run **one** of the following commands. You don’t need to grant the script execute permission.

**A · Mantle only (both versions)**

```bash
bash "$HOME/start-mantle.sh"
```

**B · Mantle and Bedrock Runtime**

```bash
bash "$HOME/start-mantle-runtime.sh"
```

If you see **Accessing workspace**, check the displayed path. Select **Yes, I trust this folder** only for a project you recognize. If you see your home directory or an unfamiliar project, select **No, exit** and switch to the correct working directory. Once Claude Code starts, you’ll see the chat input.

## 7. Check the provider, region, and model

Enter the following command in Claude Code. Compare the visible fields with the values in your script from step 5.

```text
/status
```

| Field | Expected result |
| --- | --- |
| **API provider** | A — only `Amazon Bedrock (Mantle)`<br>B — `Amazon Bedrock + Amazon Bedrock (Mantle)` |
| **AWS profile** (if shown) | The profile in `AWS_PROFILE` |
| **AWS region** | The region in `AWS_REGION` |
| **Model** | The Mantle ID passed through `--model` |

**A · Mantle only.** The `/status` screenshot shows `us-east-1` from the standard option A. The test with Opus 5 pinned used `eu-west-1`. Check the region set in your script.

![Amazon Bedrock (Mantle) in us-east-1 with model anthropic.claude-haiku-4-5.](images/mantle-05-only-status.png)

**B · Mixed mode.** This screenshot from an earlier session in `eu-west-1` illustrates the combined provider label. The example script for option B uses `us-east-1`. The screenshot comes from a different run.

![Amazon Bedrock + Amazon Bedrock (Mantle) in eu-west-1 with model anthropic.claude-haiku-4-5.](images/mantle-05-mixed-status.png)

**How does [mixed mode](https://code.claude.com/docs/en/amazon-bedrock#run-mantle-alongside-the-invoke-api) work?** When you connect directly (without a gateway) with both `CLAUDE_CODE_USE_BEDROCK=1` and `CLAUDE_CODE_USE_MANTLE=1`, Claude Code selects the API based on the model ID.

- A Mantle-format ID such as `anthropic.claude-haiku-4-5` routes the request to Mantle.
- Any other ID, such as `us.anthropic.claude-sonnet-4-6`, routes the request to the Bedrock Runtime Invoke API.

Switching models with `/model` can therefore change the API. Each API requires separate IAM permissions. Claude Code does not send the same request to both APIs. Enabling both modes does not guarantee automatic failover after an error.

## 8. Check the model’s response

The screenshot shows Claude CLI correctly configured, running and connected to AWS Bedrock Mantle.

![Claude CLI connected to AWS Bedrock Mantle](images/mantle-08-haiku-response.png)

## Troubleshooting common issues

| Symptom | Action |
| --- | --- |
| Missing profile or expired SSO session | Repeat steps 2–4 and run the script again. |
| STS returns a different account or role | Select the correct SSO profile, sign in again, and check `Arn`. Use the same profile name in the script. |
| The provider, profile, region, or model in `/status` doesn’t match your chosen option | `Amazon Bedrock` alone means Runtime only. Check the CLI version, script name, both flags in `--settings`, and the `--model` value from step 5. Check **Setting sources**. Report any conflict with managed settings to your administrator. Repeat steps 6–7 in a new session. |
| Model unavailable or model ID error | Check that the selected API supports the full model ID in your region. If you switched models with `/model`, check which API now receives the request. |
| `AccessDeniedException` despite a successful STS check | Ask your administrator to check the role’s model access and permissions for the selected API (`bedrock-mantle:` for Mantle or `bedrock:` for Runtime). Provide the region, model ID, and anonymized error message. |

## Documentation

- [Anthropic — configuring Mantle, choosing a model, and using Mantle with Runtime](https://code.claude.com/docs/en/amazon-bedrock#use-the-mantle-endpoint)
- [Anthropic — Claude Code environment variables](https://code.claude.com/docs/en/env-vars)
- [Anthropic — settings sources and precedence](https://code.claude.com/docs/en/settings#settings-precedence)
- [AWS — comparing the Runtime and Mantle endpoints](https://docs.aws.amazon.com/bedrock/latest/userguide/endpoints.html)
- [AWS — IAM permissions for Mantle](https://docs.aws.amazon.com/service-authorization/latest/reference/list_bedrock-mantle.html)
- [AWS CLI — configuring an SSO profile](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html)
- [AWS CLI — listing profiles](https://docs.aws.amazon.com/cli/latest/reference/configure/list-profiles.html)
- [AWS CLI — signing in with SSO](https://docs.aws.amazon.com/cli/latest/reference/sso/login.html)
- [AWS CLI — verifying your identity](https://docs.aws.amazon.com/cli/latest/reference/sts/get-caller-identity.html)
