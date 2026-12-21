# UC1 · Claude Desktop with Amazon Bedrock Runtime and AWS SSO

[Guide index](../README.md)

You need a working corporate AWS SSO profile and [Claude Code configured for Bedrock (UC1-CLI)](../UC1-CLI/README.md) on the same Mac. The values in the screenshots are examples.

## Sign in

### 1. Open Claude for Mac

On the welcome screen, click **Get started**.

![Claude for Mac welcome screen with Get started at the bottom](images/bedrock-01-get-started.png)

*Claude Desktop welcome screen.*

### 2. Choose Bedrock sign-in

On the **Sign In** screen, click **Or sign in with Bedrock** below the sign-in form.

![Or sign in with Bedrock link below the Google and email options](images/bedrock-02-sign-in.png)

*Sign in with your corporate AWS profile.*

### 3. Confirm your Claude Code settings

Claude Desktop detects your Claude Code settings automatically. On **Use your Claude Code setup**, check **Region**, **AWS profile**, your corporate sign-in address (**Sign-in at**) and **Model**.

If the details match, click **Continue with Bedrock**. If prompted, complete corporate SSO in your browser and return to the app.

![Detected Claude Code settings above the Continue with Bedrock button](images/bedrock-03-claude-code-setup.png)

*Review the settings before connecting to Bedrock.*

## Check the connection after signing in

### 4. Verify the existing connection

In **Setup → Connection**, check that the provider is **Bedrock** and **Credential kind** is **Cloud vendor profile**. Compare **AWS region** and **AWS profile name** with the details from step 3. Scroll down to see the profile name. Both fields are already filled in.

![Connection showing Bedrock, Cloud vendor profile and the AWS region](images/bedrock-04-connection.png)

*The connection created during sign-in.*

### 5. Test the connection (optional)

Click **Test connection** at the top of **Bedrock credentials**. This sends a real request to the model in Bedrock for a one-token response.

A successful test shows a green message reading **Inference — 1-token completion in 3286 ms · via AWS profile**. The response time is an example.

![AWS profile name and a green Inference message ending in via AWS profile](images/bedrock-05-test-result.png)

*The model responded through the selected AWS profile.*

## Troubleshooting

- **How do I open Setup?** On your Mac, open the account menu at the bottom of the sidebar and choose [Setup](https://claude.com/docs/third-party/claude-desktop/in-app-configuration). If your organization manages the configuration, this option may be hidden. In that case, contact your administrator.
- **Profile missing?** Follow [UC1-CLI](../UC1-CLI/README.md) to check that Claude Code works with the intended AWS SSO profile on the same Mac. Then try signing in with Bedrock again.
