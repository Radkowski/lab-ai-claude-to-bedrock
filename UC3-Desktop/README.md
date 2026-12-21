# UC3 · Claude Desktop on macOS with Microsoft Entra ID and AWS AgentCore Gateway

[Guide index](../README.md)

In this guide, you’ll connect Claude Desktop on your Mac to Amazon Bedrock Runtime through your organization’s AgentCore Gateway. You’ll sign in with Microsoft Entra ID and send a chat message to check that your chosen model responds. Start with step 1 whether you plan to enter the settings manually or import a JSON file.

## Before you start

Ask your IT team for the gateway URL ending in `/inference`, the **Client ID**, and the **Issuer URL**. To add a model manually, you’ll also need its full **Model ID** from the gateway. Administrators can find setup instructions in the [Microsoft Entra ID](../UC3-CLI/README.md#idp-config-entra-id) and [AWS AgentCore Gateway](../UC3-CLI/README.md#gateway-config-aws-agentcore-gateway) sections of the UC3-CLI guide.

**Claude Desktop and Claude Code CLI use different redirect paths.** If they share an app registration in Entra ID, check with IT that it supports both redirect URIs.

| Application | Redirect URI |
| --- | --- |
| [Claude Desktop](https://claude.com/docs/third-party/claude-desktop/gateway-sso) | `http://127.0.0.1/callback` |
| [Claude Code CLI](../UC3-CLI/README.md#set-the-cli-redirect-uri) | `http://127.0.0.1/gateway-sign-in/callback` |

## 1. Open the connection settings

1. Open Claude Desktop. Look for **Developer** in the **macOS menu bar at the top of the screen**. If it’s already there, skip to item 3.
2. In the same menu bar, choose **Help → Troubleshooting → Enable Developer Mode…**. Click **Enable** and wait for the app to restart.
3. Choose **Developer → Configure Third-Party Inference…** and find **Connection**.

If IT enforces the connection settings through a managed profile, **Setup** opens in [read-only mode](https://claude.com/docs/third-party/claude-desktop/in-app-configuration). Contact IT to change the settings.

If you have a file from IT or want to use a template, jump to [Import a JSON configuration](#import-json). To set up the connection manually and see which models the gateway returns, continue to step 2.

## 2. Create a separate configuration

1. In the upper-right corner of **Setup**, open the configuration menu next to **Export**. The **applied** label marks the active configuration.
2. Choose **New configuration** and name it `claude-desktop-entra-gateway`.

   ![Configuration menu next to Export with New configuration highlighted and the existing Mantle connection marked as applied.](images/desktop-new-configuration.png)

3. Before editing any settings, check that the new name appears at the top of the window. This keeps your existing configuration, such as a Bedrock Mantle connection, intact.

## 3. Select Gateway

Under **Connection**, open the provider menu. A checkmark on the right indicates the current selection. Your new configuration may have a different provider selected.

![Connection menu with Gateway at the top, described as Connect to your own gateway. A checkmark appears next to Bedrock Mantle.](images/desktop-01-gateway.png)

Select **Gateway**, labeled **Connect to your own gateway**. Claude Desktop will send requests to the gateway, which forwards them to Amazon Bedrock Runtime.

## 4. Choose Microsoft Entra ID sign-in

Under **Gateway credentials**, open **Credential kind**. Select **Identity provider sign-in (OIDC)**, the third option in the screenshot.

![Credential kind menu for Gateway with Identity provider sign-in (OIDC) between Interactive sign-in and Helper script.](images/desktop-oidc.png)

This option lets you use Microsoft Entra ID as your identity provider. Enter the gateway and identity provider settings before you click **Apply Changes**.

## 5. Enter the gateway URL and sign-in settings

Paste the URL from IT into **Gateway base URL**. If you use the same gateway as in UC3-CLI, copy the value of `ANTHROPIC_BASE_URL`. Keep the `/inference` suffix. Claude Desktop adds the API path automatically.

Here’s an example for the Ireland Region (`eu-west-1`).

```text
https://<gateway-id>.gateway.bedrock-agentcore.eu-west-1.amazonaws.com/inference
```

Leave **Sign-in session lifetime** blank. Set **Identity provider sign-in flow** to **browser**. Claude Desktop will open the Microsoft sign-in page in your default browser.

![Gateway base URL, Sign-in session lifetime, and Identity provider sign-in flow fields after you select OIDC.](images/desktop-gateway-connection.png)

Scroll down to **Client ID**. The settings below assume you’re using the gateway described in UC3-CLI, which checks the application ID in the ID token’s `aud` claim.

| Field | What to enter or select |
| --- | --- |
| **Client ID** | Paste the **Application (client) ID** from Entra ID. In the CLI configuration, this is `inferenceIdpOidc.clientId`. |
| **Issuer URL** | Paste the CLI’s `inferenceIdpOidc.issuer` value, for example `https://login.microsoftonline.com/<tenant-id>/v2.0`. |
| **Authorization URL**, **Token URL** | These fields may disappear when you enter the **Issuer URL**. If they’re still visible, leave them blank. Claude Desktop discovers both URLs automatically. |
| **Bearer token** | Keep **ID token (default)**. In this setup, the gateway checks that the token was issued for the application identified by the **Client ID**. |
| **Scopes** | Leave blank to use the default scopes, `openid profile email offline_access`. |
| **Redirect port** | Leave blank. The **(ephemeral)** placeholder means the app will choose an available port. |
| **Redirect host** | Keep `127.0.0.1` to match the Claude Desktop redirect URI in Entra ID. |
| **Additional redirect referrer hosts** | Leave blank. |

![OIDC settings from Client ID through Additional redirect referrer hosts.](images/desktop-gateway-idp.png)

## 6. Test automatic model discovery

Under **Models**, keep **Model discovery** on. For the first test, leave the **Model list** field empty so you can see which models Claude Desktop retrieves from the gateway. Any models you enter manually replace the discovered list.

![Model discovery turned on and an empty Model list with the Add model button.](images/desktop-gateway-model-discovery.png)

After you enter the **Gateway base URL**, check the URL in the **Model discovery** description. For the UC3-CLI gateway, it should end in `/inference/v1/models`. Claude Desktop appends `/v1/models`, so keep the **Gateway base URL** ending in `/inference`.

Leave the other settings unchanged. Unless your organization requires a separate proxy, leave the **Network proxy** fields blank.

![Model catalog, network proxy, and workspace VM network settings near the bottom of the form.](images/desktop-gateway-network.png)

Once you’ve confirmed the Claude Desktop redirect URI, return to **Models**.

1. Click **Test model discovery** in the upper-right corner of the section.
2. If the Microsoft sign-in page opens in your browser, sign in with your work account.
3. Return to Claude Desktop and check the result at the bottom of **Models**.

In the example below, Claude Desktop displayed the model count in a green box.

> Model discovery — found 55 models

**This result only confirms that Claude Desktop retrieved the list from the gateway.** The count depends on your gateway configuration. The chat menu shows only the models that the app recognizes as Claude models. In step 7, you’ll check access to a specific profile by sending a message and waiting for a reply.

## 7. Apply the configuration and test the model

Click **Apply Changes**. If the app prompts you to restart, choose **Save & Restart**.

<a id="organization-sign-in"></a>

### If Claude Desktop asks you to sign in

You may also see this screen after [importing a JSON configuration](#import-json). If you’re already in a chat, skip ahead to the model test.

1. On the **Welcome to Claude** screen, click **Sign in with your organization**.

   ![Claude Desktop welcome screen with the Sign in with your organization button.](images/desktop-organization-sign-in.png)

2. If Microsoft shows **Pick an account** in your browser, select your work account. Sign in to Microsoft and complete multifactor authentication (MFA) if prompted.
3. When you see **Connected. You can close this tab.** in your browser, close the tab and return to Claude Desktop.

   ![Browser confirmation that reads “Connected. You can close this tab.”](images/desktop-connected.png)

### Check the model’s response

1. Click **New** and open the model menu at the bottom of the message box.
2. Select a model profile. If several entries appear as `bedrock-runtime/arn:aws:bedrock:…`, close the menu and check the end of the ID below the message box. For **Claude Sonnet 5.5** in this example, the ID ends in `inference-profile/eu.anthropic.claude-sonnet-5-5`.
3. Send a short message such as `hello`. A reply confirms that the selected profile can handle requests. Check the profile name below the **Reply** box.

If **This model isn’t available** appears for `default-prompt-router`, click **Switch model** and select a model profile directly. In this test, **Claude Sonnet 5.5 (EU)** responded after the switch.

## 8. Limit the menu to selected models (optional)

If the long names are hard to tell apart, you can replace the discovered models with a [custom model list](https://claude.com/docs/third-party/claude-desktop/models). The first entry becomes the default.

1. Go back to **Developer → Configure Third-Party Inference… → Connection → Models**.
2. Click **+ Add model** to the right of **Model list**. The **Learn more** link only expands the help text with examples for different providers.
3. In **Model ID**, paste the full ID of the profile that worked in step 7. Use the exact value the gateway returned from `/v1/models`, including the target name and the full profile ARN. This example uses the fictional account number `123456789012`.

   ```text
   bedrock-runtime/arn:aws:bedrock:eu-west-1:123456789012:inference-profile/eu.anthropic.claude-sonnet-5-5
   ```

4. Enter `Claude Sonnet 5.5 (EU)` in **Display name**. This is the name you’ll see in the menu. Claude Desktop still sends the **Model ID** to the gateway.
5. Set **Tier alias** to `sonnet`. Claude Desktop will use this profile whenever it requests the `sonnet` alias. **Display name** controls the menu label.
6. For the first test, leave **Offer 1M-context variant** off. Leave **Claude model behind this ID** and **Max effort** blank.

![Claude Desktop add model form with Model ID, Display name, and optional settings.](images/desktop-add-model.png)

Click **Apply Changes**. If you see **Save & Restart**, select it.

Open a new chat and click the model name in the lower-right corner of the message box. If you added just one profile, the menu will show a single entry, **Claude Sonnet 5.5 (EU)**. A blue checkmark indicates which model is selected.

Close the menu and send `hello`. A reply confirms that the profile you added manually works. The wording may differ from the screenshot.

![Claude Desktop replies to “hello” after the Sonnet 5.5 profile was added manually.](images/desktop-sonnet-hello.png)

### Add more models

Click **+ Add model** in **Model list** for each additional profile. Keep the working Sonnet entry first if you want it to remain the default. Paste the full ID from the gateway into **Model ID**. Use the last column below to identify each profile.

| Display name | Tier alias | EU profile ID suffix |
| --- | --- | --- |
| Claude Sonnet 5.5 (EU) | `sonnet` | `eu.anthropic.claude-sonnet-5-5` |
| Claude Opus 5.5 (EU) | `opus` | `eu.anthropic.claude-opus-5-5` |
| Claude Haiku 5.5 (EU) | `haiku` | `eu.anthropic.claude-haiku-5-5` |

Add only profiles available through your gateway. Click **Apply Changes**, then test each new profile in a separate chat by selecting the model and sending `hello`.

<a id="import-json"></a>

## Import a JSON configuration

If IT gave you a ready-to-use file, skip to item 3. Otherwise, choose one of the two templates. Both include the gateway connection settings, OIDC sign-in settings, and a model list with **Claude Sonnet 5.5 (EU)** first.

- [10 EU profiles](configs/claude-desktop-entra-gateway-eu-10.example.json) — choose this file to use European model profiles only.
- [10 EU profiles and Claude Fable 5.2 (Global)](configs/claude-desktop-entra-gateway-eu-10-plus-fable-global.example.json) — this file adds one global profile. Check the [Fable requirements](#fable-global) before importing it.

1. Open the template on GitHub. Click **Download raw file** above the file contents. Save the `.json` file outside the repository and open it in a text editor. Replace `<gateway-id>`, `<client-id>`, and `<tenant-id>` with your gateway ID, application ID, and Entra tenant ID, respectively. Remove the angle brackets as well.
2. In each entry under `inferenceModels`, replace the example account number `123456789012` with the correct account number. Compare each full `name` value with the IDs returned by the gateway. Adjust the target name and Region if they differ. Remove any unavailable profiles and save your copy outside the repository.
3. In **Setup**, open the configuration menu next to **Export**, choose **Import configuration…**, and select your JSON file.
4. Under **Connection**, check the gateway URL and OIDC settings. Under **Models → Model list**, check the model names. Click **Apply Changes**, then [**Relaunch now**](https://claude.com/docs/third-party/claude-desktop/in-app-configuration#set-up-a-device-without-mdm).
5. If the sign-in screen appears when the app restarts, [sign in with your work account as described in step 7](#organization-sign-in). Click **New** and open the model menu in the lower-right corner of the message box. Both templates include the 10 EU profiles below. The Fable template also lists **Claude Fable 5.2 (Global)** at the end.

| Version | EU models in menu order |
| --- | --- |
| 5.5 | Sonnet, Opus, Haiku |
| 4.8 | Opus |
| 4.7 | Opus |
| 4.6 | Opus, Sonnet |
| 4.5 | Opus, Haiku, Sonnet |

The menu reflects the entries in your file. Choose a model, send `hello`, and wait for a reply. If your browser prompts you to sign in, use your work account and return to Claude Desktop. In the tests shown here, **Claude Sonnet 5.5 (EU)** and **Claude Fable 5.2 (Global)** both responded. Test each additional profile in a separate chat.

<a id="fable-global"></a>

## Optional test with Claude Fable 5.2 (Global)

In the Ireland Region (`eu-west-1`), [Claude Fable 5.2](https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-anthropic-claude-fable-5-2.html) uses the `global.anthropic.claude-fable-5-2` profile. Requests may be processed outside the EU. By default, AWS retains inputs and responses for up to 30 days to detect abuse. AWS staff may review flagged content.

1. Check that your organization allows global processing and this retention period. The [UC3-CLI section on data retention](../UC3-CLI/README.md#data-retention-for-fable-52) explains the gateway requirements. Importing a file into Claude Desktop leaves those settings unchanged.
2. [Import the template that includes Fable](#import-json), click **New**, and select **Claude Fable 5.2 (Global)** from the model menu.
3. Send a short question without company data, such as `Can I use Fable today?`. When you get a reply, look for **Claude Fable 5.2 (Global)** below the **Reply** box in the lower-right corner.

![An English conversation about Fable availability. The Claude Fable 5.2 (Global) label appears below the Reply box in the lower-right corner.](images/desktop-fable-global.png)
