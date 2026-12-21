#!/usr/bin/env bash
set -eu

exec env \
    -u ANTHROPIC_API_KEY \
    -u ANTHROPIC_AUTH_TOKEN \
    -u AWS_BEARER_TOKEN_BEDROCK \
    -u ANTHROPIC_CUSTOM_MODEL_OPTION \
    -u ANTHROPIC_CUSTOM_MODEL_OPTION_NAME \
    claude --permission-mode default
