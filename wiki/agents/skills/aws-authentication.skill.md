# AWS Authentication Skill

Reusable skill for establishing and verifying AWS session context for debugging operations.

---

## 1. Entry Point

Execute this skill first before any AWS debugging operation.

---

## 2. Purpose

Establish secure AWS session context and verify that necessary permissions are available for investigation.

---

## 3. Prerequisites

- AWS CLI installed and configured (or AWS credentials environment variables set)
- Appropriate IAM policy with required permissions (see §8)
- Active internet connection to AWS endpoints

---

## 4. Algorithm Steps

### 4.1 Verify AWS Credentials

Execute in order:

| # | Command | Purpose | Expected Output |
|---|---|---|---|
| 1 | `aws sts get-caller-identity` | Verify IAM identity | Account ID, User ARN, User ID |
| 2 | `aws configure list` | Check credential configuration | Access key, Secret key, Region, Output format |
| 3 | `aws configure get region` | Verify default region | Region name (e.g., `us-east-1`) |

If any command fails, **STOP** and request AWS credentials setup before proceeding.

### 4.2 Verify Required Permissions

Check for each AWS service required by the investigation:

| # | Service | Check Command | Purpose |
|---|---|---|---|
| 1 | CloudWatch Logs | `aws logs describe-log-groups --max-items 1` | Verify log group access |
| 2 | X-Ray | `aws xray get-trace-summaries --start-time <timestamp> --end-time <timestamp>` | Verify trace access |
| 3 | CloudTrail | `aws cloudtrail lookup-events --max-results 1` | Verify event access |
| 4 | CloudWatch | `aws cloudwatch list-metrics --namespace AWS/Lambda --max-results 1` | Verify metrics access |
| 5 | Lambda | `aws lambda list-functions --max-items 1` | Verify Lambda access |

Replace `<timestamp>` with appropriate time (e.g., `2024-01-01T00:00:00Z`).

If any permission check fails with `AccessDenied`, **STOP** and report missing permissions.

### 4.3 Set Time Window Context

Define investigation time window:

| # | Action | Command/Format | Notes |
|---|---|---|---|
| 1 | Set start time | `YYYY-MM-DDTHH:MM:SSZ` | Must be in UTC |
| 2 | Set end time | `YYYY-MM-DDTHH:MM:SSZ` | Must be in UTC |
| 3 | Calculate duration | `(end - start)` | For query limits |
| 4 | Validate format | ISO 8601 with Z suffix | AWS requires UTC |

Example:
- Start: `2024-01-15T14:00:00Z`
- End: `2024-01-15T14:30:00Z`
- Duration: 30 minutes

### 4.4 Set Resource Context

Define investigation scope:

| # | Action | Format | Example |
|---|---|---|---|
| 1 | Region | `--region <region-name>` | `us-east-1` |
| 2 | Log groups | `/aws/lambda/<function-name>` | `/aws/lambda/api-handler` |
| 3 | Function names | `<function-name>` | `api-handler-v1` |
| 4 | Trace IDs | `1-5759e988-bd862e3fe1be46a994272793` | X-Ray trace ID |
| 5 | Event IDs | `<event-id>` | CloudTrail event ID |

Document these values for use in subsequent skills.

### 4.5 Create Session Context

Create a session context summary for the investigation:

```
AWS Session Context:
====================
Caller Identity: <Account ID>/<User ARN>
Region: <region-name>
Time Window: <start-time> to <end-time> UTC
Duration: <duration>

Verified Permissions:
- CloudWatch Logs: <✓/✗>
- X-Ray: <✓/✗>
- CloudTrail: <✓/✗>
- CloudWatch: <✓/✗>
- Lambda: <✓/✗>

Resource Scope:
- Log Groups: <list or "all">
- Functions: <list or "all">
- Traces: <ID range or "all">
- Events: <event filter or "all">
```

---

## 5. Error Handling

### 5.1 Credential Errors

| Error | Cause | Resolution |
|---|---|---|
| `Unable to locate credentials` | No AWS credentials configured | Run `aws configure` or set environment variables |
| `ExpiredToken` | Temporary credentials expired | Refresh temporary credentials |
| `InvalidClientTokenId` | Invalid access key ID | Verify access key ID in configuration |

### 5.2 Permission Errors

| Error | Cause | Resolution |
|---|---|---|
| `AccessDenied` | Missing IAM permissions | Request IAM policy update |
| `UnauthorizedOperation` | Operation not allowed | Verify service-specific permissions |

### 5.3 Regional Errors

| Error | Cause | Resolution |
|---|---|---|
| `InvalidClientTokenId` | Wrong region | Specify correct `--region` parameter |
| `NoSuchEntity` | Resource not in region | Verify resource exists in specified region |

---

## 6. Quality Gates

Before proceeding to next skill, verify:

- [ ] AWS credentials verified (`get-caller-identity` succeeded)
- [ ] Region configured and verified
- [ ] All required permissions confirmed (no `AccessDenied` errors)
- [ ] Time window defined in UTC with valid format
- [ ] Resource scope documented
- [ ] Session context summary created

---

## 7. Output Format

Return to caller:

1. **Session Status**: `AUTHENTICATED` or `FAILED`
2. **Session Context**: Summary from §4.5
3. **Proceed**: `YES` or `NO` (based on quality gates)
4. **Blocking Issues**: List of any errors that must be resolved

---

## 8. Required IAM Permissions

Minimum permissions required for debugging:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "sts:GetCallerIdentity"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams",
        "logs:GetLogEvents",
        "logs:FilterLogEvents",
        "logs:StartQuery",
        "logs:GetQueryResults"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "xray:GetTraceSummaries",
        "xray:BatchGetTraces",
        "xray:GetServiceGraph",
        "xray:GetTimeSeriesServiceStatistics"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "cloudtrail:LookupEvents",
        "cloudtrail:DescribeTrails",
        "cloudtrail:GetTrailStatus"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "cloudwatch:ListMetrics",
        "cloudwatch:GetMetricStatistics",
        "cloudwatch:GetMetricData",
        "cloudwatch:DescribeAlarms"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "lambda:GetFunction",
        "lambda:GetFunctionConfiguration",
        "lambda:ListFunctions"
      ],
      "Resource": "*"
    }
  ]
}
```

---

## 9. Notes

- Always verify credentials before each investigation session
- Temporary credentials (STS) expire—check expiration time
- Use AWS profiles for multiple accounts: `aws --profile <profile-name> <command>`
- Region can be overridden per-command with `--region <region>`
- UTC time zone is mandatory for all time-based queries