# AWS access from orbs with Amp OIDC

Orbs get AWS credentials by trading the orb's [Amp ID token](https://ampcode.com/docs/orbs/handling-secrets#aws) for a role session. No AWS keys are stored in Amp.

## How it works

The AWS account has an IAM OIDC provider for `https://ampcode.com/api/workload-identity` with the audience `urn:amp:aws:<account-id>`. A role trusts that provider when both conditions hold:

```json
"StringEquals": { "ampcode.com/api/workload-identity:aud": "urn:amp:aws:<account-id>" },
"StringLike":   { "ampcode.com/api/workload-identity:sub": "*user:<amp-user-id>:thread:*" }
```

The subject pattern matches the default thread-scoped token of any thread the user owns, in any workspace or project. AWS IAM ignores Amp's custom claims, so the trust policy cannot check `thread_multiplayer` or `thread_non_owner_can_influence`.

[`tools/aws-credentials.sh`](../tools/aws-credentials.sh) is an AWS `credential_process`. It mints a five-minute ID token with `amp orb id-token`, calls `AssumeRoleWithWebIdentity` (an unsigned STS call), and prints one-hour credentials. The AWS CLI and SDKs run it again before the credentials expire.

## Orb settings

Set these as personal (or project) environment variables, not secrets:

| Variable | Value |
| --- | --- |
| `AMP_AWS_ROLE_ARN` | `arn:aws:iam::<account-id>:role/<role-name>` |
| `AWS_CONFIG_FILE` | `$HOME/workspace/repo/tools/aws-config` |
| `AWS_REGION` | Your default region |

`AMP_AWS_AUDIENCE` overrides the audience and `AMP_AWS_SESSION_SECONDS` the session length, which cannot exceed the role's maximum.

Static `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, and `AWS_SESSION_TOKEN` take precedence over the config file. Remove them from Amp settings so the helper is used.

Check it in an orb:

```bash
aws sts get-caller-identity
```
