# UC2 · Claude Desktop with Amazon Bedrock Mantle on macOS

[Guide index](../README.md)

Set up Claude Desktop on one Mac and check the model’s response. **Choose one option.** In both cases Desktop sends a bearer token to Mantle. You can paste an Amazon Bedrock API key or let the app obtain a short-lived token through a helper script.

## 1. Choose how to authenticate

| Option | What you need | Steps |
| --- | --- | --- |
| **A · Static API key** | An approved Amazon Bedrock API key and permission to store it in Desktop. No AWS CLI, local SSO profile or Python required. | 1–3 → 8–9 |
| **B · Helper script** | The separate `mantle-desktop-helper` package from your administrator, an AWS IAM Identity Center (SSO) role, AWS CLI v2, Python 3.9+ with `venv` and `pip`, access to an approved package index and permission to install the helper. | 1–2 → 4–9 |

```mermaid
flowchart TD
  S["Save your Desktop configuration"] --> D{"How will you get the token?"}
  D -->|A| A["Paste the Bedrock API key"]
  D -->|B| B["Sign in with SSO and check STS"]
  B --> H["Install the helper and import JSON"]
  A --> M["Check Mantle, region and model"]
  H --> M
  M --> T["Test the connection and relaunch"]
  T --> R["Check the model response"]
```

**For both options**, use an approved version of Claude Desktop that supports Bedrock Mantle. Confirm the account, project, region, full model ID and network access with your administrator. Ask them to check permissions for the identity behind the key (A) or the SSO role (B) for that project and model.

- `bedrock-mantle:CallWithBearerToken` allows bearer token authentication.
- `bedrock-mantle:CreateInference` allows model requests and `bedrock-mantle:CountTokens` allows token counting.

Desktop ignores AWS profile and SSO fields in Mantle mode. In option B the helper uses the profile. To use a profile directly in Desktop, see [UC1 · Bedrock Runtime](../UC1-Desktop/README.md). For the terminal, see [UC2 · Claude Code CLI](../UC2-CLI/README.md).

## 2. Open settings and save your current configuration

1. Bring Claude Desktop to the foreground. In the **macOS system menu bar at the top of the screen**, choose **Help → Troubleshooting → Enable Developer Mode**. Ignore the Help menu inside the app window. Confirm **Enable** and wait for the restart. Skip this step if **Developer** is already visible.

   ![Enable Developer Mode… highlighted under Help → Troubleshooting in the macOS menu bar.](images/mantle-desktop-01-enable-developer-mode.png)

2. In the same menu bar, choose **Developer → Configure Third-Party Inference…**. You should see **Connection**. If your organization has disabled the menu or settings are read-only (MDM or bootstrap), stop and ask your administrator to deploy the configuration.
3. If you have an existing configuration, note its name and keep it in the picker at the top right. If company policy allows, choose **Export → JSON config** and save a copy in a protected location. The export can contain a plaintext key. Do not share it.

Use a separate configuration for manual entry. Continue to step 3 for A or step 4 for B.

## 3. A · Enter the Amazon Bedrock API key

Obtain the key through your corporate secrets manager or from your administrator through an approved channel. If authorized to generate a key yourself, select the correct account and region in the [Amazon Bedrock console](https://console.aws.amazon.com/bedrock/home#/api-keys) and open **API keys**.

- **Short-term API keys → Generate short-term API keys**. Prefer a short-term key. It inherits the permissions of the identity that created it. It works only in the issuing region for up to 12 hours or until the session ends, whichever comes first.
- **Long-term API keys**. AWS recommends these only for exploration. Generating one in the console creates an IAM user. Use this option only with explicit administrator approval, an agreed expiry date and a rotation plan.

In **Connection**, fill in the following fields.

| Field | Value |
| --- | --- |
| **Inference provider** | **Bedrock Mantle** |
| **Credential kind** | **Static API key** |
| **AWS region** | Use the region where the key was issued, for example `eu-west-1`. |
| **AWS bearer token** | Paste just the Amazon Bedrock API key without the `Bearer` prefix. Do not use IAM access keys or an Anthropic API key. |
| **Bedrock base URL** | Leave blank for the default endpoint. |

**Go to step 8.** Desktop does not renew a pasted key. Before it expires, obtain a replacement, update **AWS bearer token** and repeat steps 8–9. Coordinate retirement of the old long-term key with your administrator.

## 4. B · Check your tools and SSO profile

In Terminal, use the same macOS account that runs Desktop and run these commands.

```bash
aws --version
python3 --version
aws configure list-profiles
```

Check for `aws-cli/2.x`, Python 3.9 or later and the profile specified by `PROFILE` in the supplied `helper.py`. If the profile is missing, obtain the IAM Identity Center start URL and region from your administrator. Run `aws configure sso`, choose the approved account and role, and use the exact profile name the script expects. Do not overwrite an existing profile for a different role.

The script sets its own profile and Mantle region. This example uses `eu-west-1` for both `REGION` in `helper.py` and the Mantle endpoint configured by `install.py`. The SSO sign-in region can differ. Changing `AWS_PROFILE`, `AWS_REGION` or Desktop settings does not override the script. If you need another profile or region, ask your administrator for a matching package.

## 5. B · Sign in and verify the role

Replace `company-sso` in both commands with the exact profile name from step 4.

```bash
aws sso login --profile company-sso
```

Complete sign-in in your browser. Return to Terminal and check that the AWS CLI reports success.

![AWS SSO sign-in confirmation in the browser.](../UC1-CLI/images/cli-02-sso-success.png)

```bash
aws sts get-caller-identity --profile company-sso --output json
```

Compare `Account` with the expected account number and read the role in `Arn` between `assumed-role/` and the next slash. If either differs, stop and return to step 4. STS verifies your identity. You’ll check model access in step 9.

![Sample STS response with account and user details hidden.](../UC2-CLI/images/mantle-01-identity.png)

## 6. B · Install the helper in a private directory

These guides do not include the installer. Verify the source of the package supplied by your administrator. Extract the entire `mantle-desktop-helper` folder, including the hidden `.gitignore` file. In Terminal, change to the directory that contains that folder. Check that `./mantle-desktop-helper/install.py` exists before running the command below.

Choose a new, permanent directory where only you or a trusted administrator can change files. This example requires no `sudo`.

```bash
python3 -B ./mantle-desktop-helper/install.py --install-dir "$HOME/Library/Application Support/Mantle Helper"
```

![Successful helper installation and path to the JSON file for manual import into Claude Desktop.](images/mantle-desktop-02-helper-install.png)

The installer checks for conflicts, copies the package files, makes the scripts executable and runs `setup.sh`. The script creates a local `.venv` and installs dependencies with `pip`. On success the installer writes `claude-desktop-mantle.json` with the absolute path to the launcher. Without `--install-dir` it installs in the directory containing `install.py`.

**Expected result** is a message starting with `JSON file for manual import:` followed by the file path. The JSON contains no key or token. The installer does not sign in to AWS, run the helper or change Desktop settings. Do not run the launcher in Terminal. Its output is a token intended only for Desktop. Never save it to a file or log.

## 7. B · Import the JSON or enter settings manually

In the top-right corner of the **Setup** window from step 2, open the configuration picker and choose **Default → Import configuration…**.

![Import configuration… highlighted in the Default menu in the top-right corner of Setup.](images/mantle-desktop-03-import-configuration.png)

The screenshot shows **Gateway** before import. macOS hides the **Library** folder by default.

Make sure Claude’s file picker is active. If you don’t see the **Library** folder in the file picker, press **⌘ + Shift + G**. Paste `~/Library/Application Support/Mantle Helper/` (for the example in step 6) or the folder path shown by the installer.

![The macOS Go to dialog showing the path to the Mantle Helper folder under Library/Application Support.](images/mantle-desktop-04-go-to-folder.png)

Press **Return** to open the folder.

![The file claude-desktop-mantle.json highlighted in blue in the Mantle Helper folder in Finder.](images/mantle-desktop-05-select-json.png)

Finder shows which file to use. In **Claude’s import dialog**, select `claude-desktop-mantle.json` and click **Open**.

In the **Import configuration** dialog, keep the suggested name `claude-desktop-mantle` (without `.json`) and click **Import configuration**.

![Import confirmation dialog with the name claude-desktop-mantle and the Import configuration button.](images/mantle-desktop-06-confirm-import.png)

This only confirms the import. You’ll test the connection and activate the configuration (**Apply Changes**) in step 9.

Import creates a separate configuration. Check required proxy and MCP settings because import does not merge them with the previous configuration.

Check **Connection** after import or enter the following values manually. To get the full path for the example installation, use this command. It checks the executable permission and prints only the path.

```bash
launcher="$HOME/Library/Application Support/Mantle Helper/mantle-desktop-helper"
test -x "$launcher" && printf '%s\n' "$launcher"
```

| Field | Value |
| --- | --- |
| **Inference provider** | **Bedrock Mantle** |
| **Credential kind** | **Helper script** |
| **AWS region** | `eu-west-1` |
| **Bedrock base URL** | `https://bedrock-mantle.eu-west-1.api.aws/anthropic` |
| **Helper script** | Full path printed above, without quotes. Do not enter `~`, `$HOME`, `helper.py` or a shell command. |
| **Helper script arguments** | Leave blank |
| **Helper script TTL** | `300` s |
| **Credential helper timeout** | `20` s |
| **Re-run helper for silent refresh** | On |

If the command printed nothing, check the installation directory and return to step 6. With the correct settings Desktop runs the helper without arguments. Leave **AWS bearer token** blank.

## 8. A and B · Confirm the region and add a Mantle model

1. In **Connection**, check that **Bedrock Mantle** is selected and that the region matches the key or helper. If you enter the AWS endpoint manually, it must include the correct region and end in `/anthropic`. Use only an approved endpoint.
2. Open **Models → Model list**. Desktop does not discover Mantle models automatically. Choose **Add model** and enter the full Mantle ID from your administrator in **Model ID**. If the import already added the model, check it instead of adding it twice.
3. In option B, the installer sets `anthropic.claude-haiku-4-5` by default. Confirm availability for your account and region or replace it with an approved Mantle ID. Do not copy a Runtime profile ID with a `us.`, `eu.` or `global.` prefix or a `:0` suffix. The list must contain at least one approved model.

## 9. A and B · Test the connection and verify the response

1. Choose **Test connection**. The test and the sample message can incur AWS charges. If the test fails, check the table below before saving changes.

   Example for option B. The green message confirms that the connection test succeeded using the credential helper. The **933 ms** result is specific to this test.

   ![Successful Bedrock Mantle connection test using the credential helper in option B.](images/mantle-desktop-07-test-connection.png)

2. Once the test succeeds, choose **Apply Changes → Relaunch now**. After restart, use the window from step 2 to confirm that the active configuration shows Bedrock Mantle, the expected region and model.

   In this example, after restart, **You’re using Bedrock Mantle** appears at the top and **Haiku 4.5** is selected next to the message box.

   ![Bedrock Mantle banner and Haiku 4.5 next to the empty message box.](images/mantle-desktop-08-relaunch.png)

3. Choose **New** to open a regular chat. Check the selected model (**Haiku 4.5** in this example) and send `Hello, who are you ?` without any company data. **Expected result** is a reply in the same chat without an authentication or model access error.

   ![First message and Claude’s reply in a chat with Haiku 4.5.](images/mantle-desktop-09-first-message.png)

### Renewal in option B

The helper uses the existing SSO session and requests a 15-minute token, valid no longer than the AWS session. Desktop caches the result for 300 seconds. It can rerun the helper before another message or after a token is rejected. This does not extend the SSO session. After 5 minutes, send another test message. A reply alone does not prove that the token was renewed.

The helper does not open a browser. If sign-in is required, repeat both commands from step 5 in Terminal and retry in Desktop. You do not need to reinstall the helper.

## Troubleshooting

| Symptom | Action |
| --- | --- |
| **Bedrock Mantle** missing or editing disabled | Check the Desktop version and device management policies with your administrator. |
| A · `401` or invalid token | Check the region, key type and expiry. Replace the key as described in step 3. |
| B · Installer error | For exit code 1, check Python, `venv`, package index access and write permissions. For exit code 2 or a conflict, choose a new empty directory. Do not overwrite files. |
| B · Helper fails to start or `.venv` is missing | Check the path in step 7. If the package moved, reinstall and import the new JSON. Do not copy `.venv`. |
| B · SSO or refresh error | Check the profile and network, then repeat steps 4–5 under the macOS account that runs Desktop. |
| `403` or `AccessDeniedException` | Ask your administrator to check step 1 permissions, project and model access. Provide the region, model ID and a redacted error without secrets. |
| Missing model or connection error | Check the model list, region, endpoint and proxy. Ask your administrator to check HTTPS access to the Mantle host. |

## Restore the previous configuration

Open the window from step 2. Select the saved configuration in the picker or use **Import configuration…** and select the protected backup. Choose **Apply Changes → Relaunch now** and verify the previous connection. Keep the helper while the active configuration uses it.

## Documentation

- [Claude Desktop · Bedrock Mantle](https://claude.com/docs/third-party/claude-desktop/mantle)
- [Claude Desktop · Credential helper](https://claude.com/docs/third-party/claude-desktop/credential-helper)
- [Claude Desktop · In-app configuration](https://claude.com/docs/third-party/claude-desktop/in-app-configuration)
- [AWS · Amazon Bedrock API keys](https://docs.aws.amazon.com/bedrock/latest/userguide/api-keys.html)
- [AWS · IAM and Mantle](https://docs.aws.amazon.com/service-authorization/latest/reference/list_bedrock-mantle.html)
- [AWS CLI · IAM Identity Center](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html)
- [AWS CLI · STS get-caller-identity](https://docs.aws.amazon.com/cli/latest/reference/sts/get-caller-identity.html)
