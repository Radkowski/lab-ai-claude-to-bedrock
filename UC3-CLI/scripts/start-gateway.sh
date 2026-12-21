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
