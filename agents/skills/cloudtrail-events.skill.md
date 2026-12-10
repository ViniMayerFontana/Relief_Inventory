# CloudTrail Events Skill

Reusable skill for collecting and analyzing AWS CloudTrail events during AWS debugging investigations.

---

## 1. Entry Point

Execute this skill after `x-ray-traces.skill.md` and before `metrics-analysis.skill.md`.

---

## 2. Purpose

Retrieve CloudTrail events to understand API call sequences, authorization issues, resource changes, and audit trails for evidence collection.

---

## 3. Prerequisites

- AWS session authenticated (see `aws-authentication.skill.md`)
- Time window defined (start/end timestamps in UTC)
- CloudTrail enabled in the AWS account
- CloudTrail permissions verified

---

## 4. Algorithm Steps

### 4.1 Lookup Events by Time Range

Execute in order:

| # | Command | Purpose | Parameters |
|---|---|---|---|
| 1 | `aws cloudtrail lookup-events --start-time <start> --end-time <end>` | Get all events in time window | ISO 8601 timestamps |
| 2 | `aws cloudtrail lookup-events --start-time <start> --end-time <end> --max-results <n>` | Limit results | Default 50, max 50 |
| 3 | `aws cloudtrail lookup-events --start-time <start> --end-time <end> --lookup-attributes AttributeKey=ResourceType,AttributeValue=<type>` | Filter by resource type | e.g., `AWS::Lambda::Function` |

**Time Format:**
- Use ISO 8601 format: `YYYY-MM-DDTHH:MM:SSZ`
- Example: `--start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z`

### 4.2 Lookup Events by Lookup Attributes

Filter events using lookup attributes:

| Attribute Key | Example Value | Command |
|---|---|---|
| `EventId` | `abc123-def456-ghi789` | `--lookup-attributes AttributeKey=EventId,AttributeValue=abc123-def456-ghi789` |
| `EventName` | `Invoke` | `--lookup-attributes AttributeKey=EventName,AttributeValue=Invoke` |
| `ReadOnly` | `true` or `false` | `--lookup-attributes AttributeKey=ReadOnly,AttributeValue=false` |
| `ResourceName` | `my-function` | `--lookup-attributes AttributeKey=ResourceName,AttributeValue=my-function` |
| `ResourceType` | `AWS::Lambda::Function` | `--lookup-attributes AttributeKey=ResourceType,AttributeValue=AWS::Lambda::Function` |
| `Username` | `admin-user` | `--lookup-attributes AttributeKey=Username,AttributeValue=admin-user` |

Examples:
```bash
# Get all non-read-only events (write operations)
aws cloudtrail lookup-events --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z --lookup-attributes AttributeKey=ReadOnly,AttributeValue=false

# Get Lambda Invokes
aws cloudtrail lookup-events --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z --lookup-attributes AttributeKey=EventName,AttributeValue=Invoke
```

### 4.3 Describe CloudTrail Trails

Understand CloudTrail configuration:

| # | Command | Purpose |
|---|---|---|
| 1 | `aws cloudtrail describe-trails` | List all CloudTrail trails |
| 2 | `aws cloudtrail get-trail-status --name <trail-arn>` | Get trail status |
| 3 | `aws cloudtrail describe-trails --trail-name-list <trail-arn-1> <trail-arn-2>` | Get specific trails |

Document trail information:
- Trail name and ARN
- Is logging enabled?
- S3 bucket location
- Multi-region trail?
- KMS encryption enabled?

### 4.4 Analyze Event Structure

From retrieved events, extract key information:

| # | Event Field | Description | Significance |
|---|---|---|---|
| 1 | Event ID | Unique identifier | Links to specific event |
| 2 | Event time | When event occurred | Timeline analysis |
| 3 | Event name | API action performed | Understand operation |
| 4 | Event source | AWS service | Service identification |
| 5 | User identity | Who performed action | Authorization tracking |
| 6 | Request parameters | API call inputs | Understand what was done |
| 7 | Response elements | API call outputs | Understand result |
| 8 | Error code | If error occurred | Identify failures |
| 9 | Error message | Error description | Debug failures |
| 10 | Resources affected | AWS resources impacted | Scope assessment |

### 4.5 Identify Error Events

Filter for error events:

| # | Error Indicator | Meaning |
|---|---|---|
| 1 | `ErrorCode` field present | API call failed |
| 2 | `ErrorMessage` field present | Error description |
| 3 | HTTP status code in response | 4xx or 5xx errors |
| 4 | AccessDenied in error | Authorization failure |
| 5 | Throttling in error | Rate limit exceeded |
| 6 | ResourceNotFound | Resource doesn't exist |
| 7 | InvalidParameter | Bad API parameters |

Document errors with:
- Event ID
- Event time
- Event name
- Error code
- Error message
- User identity
- Resources affected

### 4.6 Identify Resource Changes

Filter for write operations that modify resources:

| # | Event Name | Resource Type | Significance |
|---|---|---|---|
| 1 | `CreateFunction` | Lambda | New function created |
| 2 | `UpdateFunctionCode` | Lambda | Function code updated |
| 3 | `DeleteFunction` | Lambda | Function deleted |
| 4 | `CreateTable` | DynamoDB | Table created |
| 5 | `UpdateTable` | DynamoDB | Table modified |
| 6 | `DeleteTable` | DynamoDB | Table deleted |
| 7 | `CreateRestApi` | API Gateway | API created |
| 8 | `PutIntegration` | API Gateway | Integration added |
| 9 | `DeleteRestApi` | API Gateway | API deleted |

Document resource changes with:
- Event ID
- Event time
- Resource type
- Resource name/ARN
- Change type (create/update/delete)
- User identity
- Request parameters

### 4.7 Identify Authorization Issues

Filter for IAM-related events:

| # | Event Pattern | Meaning |
|---|---|---|
| 1 | `AccessDenied` error | User lacks permission |
| 2 | `UnauthorizedOperation` | Operation not allowed |
| 3 | `MissingAuthenticationToken` | No credentials provided |
| 4 | `SignatureDoesNotMatch` | Invalid signature |
| 5 | `InvalidClientTokenId` | Invalid access key |
| 6 | `User is not authorized` | IAM policy denies access |

Document authorization issues with:
- Event ID
- Event time
- User identity
- Event name
- Error code/message
- Resource accessed
- Required permissions

---

## 5. Common Event Patterns

### 5.1 Successful Lambda Invocation

```json
{
  "EventId": "abc123-def456-ghi789",
  "EventTime": "2024-01-15T14:23:45Z",
  "EventName": "Invoke",
  "EventSource": "lambda.amazonaws.com",
  "UserIdentity": {
    "Type": "IAMUser",
    "PrincipalId": "AIDAI23456789012345678",
    "Arn": "arn:aws:iam::123456789012:user/admin"
  },
  "RequestParameters": {
    "functionName": "api-handler",
    "invocationType": "RequestResponse"
  },
  "ResponseElements": {
    "StatusCode": 200,
    "FunctionError": null,
    "LogResult": "base64-encoded-logs"
  }
}
```

### 5.2 Failed Lambda Invocation

```json
{
  "EventId": "abc123-def456-ghi789",
  "EventTime": "2024-01-15T14:23:45Z",
  "EventName": "Invoke",
  "EventSource": "lambda.amazonaws.com",
  "UserIdentity": {
    "Type": "IAMUser",
    "PrincipalId": "AIDAI23456789012345678",
    "Arn": "arn:aws:iam::123456789012:user/admin"
  },
  "RequestParameters": {
    "functionName": "api-handler",
    "invocationType": "RequestResponse"
  },
  "ResponseElements": {
    "StatusCode": 502,
    "FunctionError": "Unhandled",
    "LogResult": "base64-encoded-error-logs"
  },
  "ErrorCode": "ResourceNotFoundException",
  "ErrorMessage": "Function not found: api-handler"
}
```

### 5.3 Authorization Failure

```json
{
  "EventId": "abc123-def456-ghi789",
  "EventTime": "2024-01-15T14:23:45Z",
  "EventName": "Invoke",
  "EventSource": "lambda.amazonaws.com",
  "UserIdentity": {
    "Type": "IAMUser",
    "PrincipalId": "AIDAI23456789012345678",
    "Arn": "arn:aws:iam::123456789012:user/limited-user"
  },
  "RequestParameters": {
    "functionName": "api-handler"
  },
  "ErrorCode": "AccessDenied",
  "ErrorMessage": "User: arn:aws:iam::123456789012:user/limited-user is not authorized to perform: lambda:InvokeFunction"
}
```

---

## 6. Event Time Windows

CloudTrail events are available for different time windows:

| Time Window | Availability | Notes |
|---|---|---|
| Last 90 days | Lookup events API | Real-time, low latency |
| Older than 90 days | S3 logs only | Requires CloudTrail S3 bucket |
| Multi-region | All events | If multi-region trail enabled |
| Single-region | Region-specific | If single-region trail |

For recent events (< 90 days): Use `lookup-events`
For older events (> 90 days): Query S3 logs from CloudTrail bucket

---

## 7. Error Handling

### 7.1 Event Lookup Errors

| Error | Cause | Resolution |
|---|---|---|
| `InvalidTimeRangeException` | Invalid time window | Ensure start < end, max 90 days |
| `AccessDenied` | Missing CloudTrail permissions | Verify CloudTrail permissions |
| `ThrottlingException` | Too many requests | Reduce frequency or time window |

### 7.2 Trail Access Errors

| Error | Cause | Resolution |
|---|---|---|
| `TrailNotFoundException` | Trail doesn't exist | Verify trail ARN |
| `AccessDenied` | Missing CloudTrail permissions | Verify CloudTrail permissions |

### 7.3 Lookup Attribute Errors

| Error | Cause | Resolution |
|---|---|---|
| `InvalidLookupAttributesException` | Invalid attribute key/value | Verify attribute key and value format |
| `InvalidAttributeValueException` | Invalid attribute value | Check value for special characters |

---

## 8. Quality Gates

Before proceeding to next skill, verify:

- [ ] CloudTrail events retrieved for the time window
- [ ] Error events identified and documented
- [ ] Resource changes identified with details
- [ ] Authorization issues identified and documented
- [ ] Event sequence analyzed
- [ ] User identities documented
- [ ] Event analysis summary created

---

## 9. Output Format

Return to caller:

1. **Events Retrieved**: Total count of events
2. **Time Window**: Start/end timestamps (UTC)
3. **Error Events**: Count and list of error events
4. **Resource Changes**: List of create/update/delete operations
5. **Authorization Issues**: Count and list of access denied events
6. **Event Sequence**: Chronological summary of key events
7. **User Identities**: List of users involved
8. **Trail Information**: Summary of CloudTrail configuration
9. **Key Findings**: Summary of relevant information
10. **Proceed**: `YES` or `NO` (based on quality gates)

---

## 10. Notes

- CloudTrail events are retained for 90 days in the service
- Older events must be retrieved from S3 (if trail logs to S3)
- Event ID is globally unique across all events
- User identity includes type (IAMUser, Role, FederatedUser, etc.)
- Read-only events (`ReadOnly=true`) are for get/list/describe operations
- Write operations (`ReadOnly=false`) create/modify/delete resources
- CloudTrail Management Events record actions taken in the AWS Management Console, AWS SDKs, command line tools, and other AWS services
- CloudTrail Data Events record actions taken on specific resources (e.g., S3 objects, Lambda functions)
- Data events incur additional cost and must be explicitly enabled

---

## 11. Example Investigation Sequence

```bash
# 1. Get all events in time window
aws cloudtrail lookup-events --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z

# 2. Get only write operations
aws cloudtrail lookup-events --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z --lookup-attributes AttributeKey=ReadOnly,AttributeValue=false

# 3. Get Lambda Invokes
aws cloudtrail lookup-events --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z --lookup-attributes AttributeKey=EventName,AttributeValue=Invoke

# 4. Get events for specific resource
aws cloudtrail lookup-events --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z --lookup-attributes AttributeKey=ResourceName,AttributeValue=api-handler

# 5. Get events from specific user
aws cloudtrail lookup-events --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z --lookup-attributes AttributeKey=Username,AttributeValue=admin-user

# 6. Describe CloudTrail trails
aws cloudtrail describe-trails

# 7. Get trail status
aws cloudtrail get-trail-status --name arn:aws:cloudtrail:us-east-1:123456789012:trail/default-trail
```