# UC1 · Claude Code CLI with Amazon Bedrock Runtime and AWS SSO

[Guide index](../README.md)

Set up Claude Code in your terminal to use Claude models through Amazon Bedrock Runtime and authenticate with your corporate AWS SSO profile.

## macOS — installing the tools

If you use Linux or already have AWS CLI v2 and Claude Code, skip to [Prerequisites](#prerequisites). On an IT-managed Mac, follow your organization’s procedure. Avoid installing a second copy of a tool or switching update methods.

### Homebrew

Check whether Homebrew works in your terminal.

```bash
brew --version
```

If you see a version number, skip to installing any missing tools. If Homebrew is not installed, use the [official command](https://brew.sh/).

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Follow the installer’s **Next steps** to add the full `eval` command containing `brew shellenv` to your shell’s startup file (usually `~/.zprofile` for zsh or `~/.bash_profile` for Bash). In the current terminal, run only the command that matches your Mac’s [Homebrew installation path](https://docs.brew.sh/Installation).

- Apple Silicon — `eval "$(/opt/homebrew/bin/brew shellenv)"`
- Intel — `eval "$(/usr/local/bin/brew shellenv)"`

Check the version again.

```bash
brew --version
```

### Install missing tools

Run only the command for each tool you need.

**[AWS CLI v2](https://formulae.brew.sh/formula/awscli)**

```bash
brew install awscli
```

**[Claude Code CLI](https://formulae.brew.sh/cask/claude-code)**

```bash
brew install --cask claude-code
```

### Update Claude Code with Homebrew

Use this command only to update an existing Homebrew installation of Claude Code (`claude-code`).

```bash
brew upgrade --cask claude-code
```

## Prerequisites

- A configured AWS SSO profile and access to your organization’s sign-in process.
- An AWS account and role authorized to use the selected models, including the `bedrock:InvokeModel` and `bedrock:InvokeModelWithResponseStream` permissions.
- A Bedrock region and models approved for use with your project data.

Run the commands in a macOS or Linux terminal (zsh/bash) in a trusted project directory. Enter commands that start with `/` inside Claude Code.

## 1. Check the installed tools

```bash
aws --version
claude --version
```

Both commands should display a version number. The AWS CLI output should start with `aws-cli/2.`. If a tool is missing or you have AWS CLI v1, follow your organization’s procedure and repeat the checks. On Linux, see the [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) or [Claude Code](https://code.claude.com/docs/en/setup) instructions.

## 2. Choose an AWS SSO profile

List the names of the available profiles.

```bash
aws configure list-profiles
```

Choose the profile specified for your account and role. In the commands that follow, `company-sso` is just an example. Replace it with the name from the list before running each command.

If the correct profile is missing, ask your administrator for the SSO configuration details and create the profile with `aws configure sso`. Then check the list again. A profile name on the list alone does not confirm that a session is active.

## 3. Sign in with AWS SSO

```bash
aws sso login --profile company-sso
```

Complete the sign-in process in the browser window that opens, following your organization’s requirements. When you see the success message, return to the terminal and make sure the command completed successfully.

## 4. Verify your AWS account and role

```bash
aws sts get-caller-identity --profile company-sso
```

Check that the `Account` and `Arn` fields show the expected account and role. If either is incorrect, go back and select the correct profile. A successful response confirms that AWS authentication works. You’ll check model access in the Bedrock setup wizard.

## 5. Open Amazon Bedrock setup

Run the following command in your project directory.

```bash
claude
```

If Claude Code asks whether you trust the directory, accept only if you recognize the project. On the sign-in screen, select **3rd-party platform**, then **Amazon Bedrock**. If you see **Not logged in**, enter `/login`.

If you’re already signed in to Claude Code and can see the chat input, enter the full `/setup-bedrock` command to open the wizard.

Select **AWS profile (SSO or named profile)** as the authentication method.

![Selecting AWS profile authentication in the Amazon Bedrock setup wizard.](images/cli-05-auth-method.png)

## 6. Set the AWS profile and Bedrock region

In the wizard, select the same profile you used in steps 3–4. Then enter the approved Bedrock region. The screenshot shows `us-east-1` as an example. Use the region for your environment.

Set the Bedrock region explicitly. Claude Code uses `AWS_REGION` for this setting. The SSO sign-in region may differ from the Bedrock region.

![AWS region field in the wizard with us-east-1 as an example.](images/cli-07-region.png)

## 7. Choose available models

Wait for the wizard to check your credentials and model availability. The model checks make test calls to Bedrock.

If a suggested model is unavailable, select **Choose different models…** and choose approved models for Sonnet, Opus, and Haiku. Once the checks pass, select **Pin the working models** to save their specific IDs.

Use models available to the selected account in the selected region. The model names in the screenshots are examples. They do not represent your organization’s list of approved models. If none of the approved models pass the checks, send your administrator the error message, region, and model ID.

## 8. Save the Runtime configuration and restart the CLI

On the **Confirm and save** screen, check the following settings.

| Setting | Expected value |
| --- | --- |
| `CLAUDE_CODE_USE_BEDROCK` | `1` — enables Amazon Bedrock mode |
| `AWS_PROFILE` | The profile you verified in step 4 |
| `AWS_REGION` | The approved Bedrock region |
| `ANTHROPIC_DEFAULT_SONNET_MODEL` | The ID of the selected Sonnet model |
| `ANTHROPIC_DEFAULT_OPUS_MODEL` | The ID of the selected Opus model |
| `ANTHROPIC_DEFAULT_HAIKU_MODEL` | The ID of the selected Haiku model |

Select **Save**. The wizard saves your user settings in the `env` section of `~/.claude/settings.json` (or in the directory specified by `CLAUDE_CONFIG_DIR`, if set). Once the wizard confirms that it has saved the settings, follow its restart instructions. If you return to the shell, run `claude` again.

## 9. Select a model and check the response

Enter the following command in Claude Code.

```text
/model
```

Select an approved model that passed the checks. The screenshot shows Sonnet 4.6 as an example. Check the active model name and the **Amazon Bedrock** label, then send a short message that contains no company data.

```text
hello
```

![Claude Code responding to a message with the Amazon Bedrock label and the example model Sonnet 4.6 visible.](images/cli-12-response.png)

**Expected result:** Claude Code displays a response without an authentication or model access error, and the interface shows Amazon Bedrock and the selected model. You can start working on your project in accordance with your organization’s AI usage policy.

## Troubleshooting common issues

| Symptom | Action |
| --- | --- |
| Missing SSO token or expired session | Run `aws sso login --profile company-sso` again with your own profile, then verify your identity as described in step 4. |
| Incorrect account or role | Select the correct profile and repeat steps 3–4 before configuring Claude Code. |
| Model unavailable or access denied | Check the role permissions, region, and availability of the approved model with your administrator, then repeat step 7. |
| You need to change the profile, region, or models | Run `/setup-bedrock` and go through setup again. |

## Documentation

- [Claude Code — Amazon Bedrock](https://code.claude.com/docs/en/amazon-bedrock)
- [AWS — Claude Code with Amazon Bedrock Runtime](https://docs.aws.amazon.com/bedrock/latest/userguide/coding-tools-claude-code.html)
- [AWS CLI — SSO profiles](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html)
- [AWS CLI — listing profiles](https://docs.aws.amazon.com/cli/latest/reference/configure/list-profiles.html)
- [AWS CLI — signing in with SSO](https://docs.aws.amazon.com/cli/latest/reference/sso/login.html)
- [AWS CLI — verifying your identity](https://docs.aws.amazon.com/cli/latest/reference/sts/get-caller-identity.html)
