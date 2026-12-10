# CloudWatch Logs Skill

Reusable skill for collecting and analyzing CloudWatch Logs during AWS debugging investigations.

---

## 1. Entry Point

Execute this skill after `aws-authentication.skill.md` and before `x-ray-traces.skill.md`.

---

## 2. Purpose

Retrieve logs from CloudWatch Log Groups with appropriate time ranges, filters, and log streams for evidence collection.

---

## 3. Prerequisites

- AWS session authenticated (see `aws-authentication.skill.md`)
- Time window defined (start/end timestamps in UTC)
- Log group names or pattern known
- CloudWatch Logs permissions verified

---

## 4. Algorithm Steps

### 4.1 Discover Log Groups

Execute in order:

| # | Command | Purpose | Parameters |
|---|---|---|---|
| 1 | `aws logs describe-log-groups` | List all log groups | `--log-group-name-prefix <prefix>` (optional) |
| 2 | `aws logs describe-log-groups --log-group-name-prefix /aws/lambda/` | Find Lambda log groups | Lambda-specific prefix |
| 3 | `aws logs describe-log-groups --log-group-name-prefix /aws/apigateway/` | Find API Gateway log groups | API Gateway-specific prefix |

Document relevant log group names for the investigation.

### 4.2 Describe Log Streams

For each relevant log group:

| # | Command | Purpose | Parameters |
|---|---|---|---|
| 1 | `aws logs describe-log-streams --log-group-name <log-group-name>` | List log streams | Required: `--log-group-name` |
| 2 | `aws logs describe-log-streams --log-group-name <log-group-name> --order-by LastEventTime --descending` | Get most recent streams | `--order-by LastEventTime --descending` |
| 3 | `aws logs describe-log-streams --log-group-name <log-group-name> --log-stream-name-prefix <prefix>` | Filter by prefix | `--log-stream-name-prefix` |

Document log stream names within the time window.

### 4.3 Retrieve Log Events

For each log group/stream within the time window:

| # | Command | Purpose | Parameters |
|---|---|---|---|
| 1 | `aws logs get-log-events --log-group-name <log-group-name> --log-stream-name <log-stream-name>` | Get raw log events | `--start-from-head` or `--start-from-tail` |
| 2 | `aws logs get-log-events --log-group-name <log-group-name> --log-stream-name <log-stream-name> --start-time <timestamp-ms>` | Get events from timestamp | Timestamp in milliseconds since epoch |
| 3 | `aws logs get-log-events --log-group-name <log-group-name> --log-stream-name <log-stream-name> --end-time <timestamp-ms>` | Get events until timestamp | Timestamp in milliseconds since epoch |

**Time Window Calculation:**
- Convert UTC timestamp to milliseconds: `date -d "2024-01-15T14:00:00Z" +%s%3N`
- Start time: `<start-timestamp-in-milliseconds>`
- End time: `<end-timestamp-in-milliseconds>`

### 4.4 Filter Log Events (Advanced)

Use CloudWatch Logs filter patterns for targeted retrieval:

| # | Filter Pattern | Purpose | Command |
|---|---|---|---|
| 1 | `"[timestamp=*ERROR*]"` | Find ERROR messages | `aws logs filter-log-events --log-group-name <log-group-name> --filter-pattern "[timestamp=*ERROR*]" --start-time <start> --end-time <end>` |
| 2 | `[timestamp=*Exception*]` | Find exceptions | `aws logs filter-log-events --log-group-name <log-group-name> --filter-pattern "[timestamp=*Exception*]" --start-time <start> --end-time <end>` |
| 3 | `"?statusCode ?500"` | Find 5xx status codes | `aws logs filter-log-events --log-group-name <log-group-name> --filter-pattern "?statusCode ?500" --start-time <start> --end-time <end>` |
| 4 | `[timestamp=*START*]` | Find Lambda START events | `aws logs filter-log-events --log-group-name <log-group-name> --filter-pattern "[timestamp=*START*]" --start-time <start> --end-time <end>` |

Replace `<start>` and `<end>` with millisecond timestamps.

### 4.5 Use CloudWatch Logs Insights (Optional)

For complex log analysis:

| # | Query | Purpose | Command |
|---|---|---|---|
| 1 | `fields @timestamp, @message \| filter @message like /ERROR/ \| sort @timestamp desc` | Find all errors | `aws logs start-query --log-group-name <log-group-name> --start-time <start> --end-time <end> --query-string 'fields @timestamp, @message \| filter @message like /ERROR/ \| sort @timestamp desc'` |
| 2 | `fields @timestamp, @message \| filter @message like /Exception/ \| stats count() by @message` | Count exceptions by message | `aws logs start-query --log-group-name <log-group-name> --start-time <start> --end-time <end> --query-string 'fields @timestamp, @message \| filter @message like /Exception/ \| stats count() by @message'` |

After starting a query, get results:

```bash
aws logs get-query-results --query-id <query-id>
```

### 4.6 Extract Key Information

From retrieved logs, extract:

| # | Information Type | How to Extract |
|---|---|---|---|
| 1 | Error messages | Filter for `ERROR`, `Exception`, `Failed` |
| 2 | Stack traces | Look for multi-line error blocks |
| 3 | Request IDs | Extract `requestId` or `x-amzn-requestid` |
| 4 | Timestamps | Use `@timestamp` field |
| 5 | Service names | Extract from log group name or message |
| 6 | Status codes | Filter for HTTP status codes |

Document each finding with:
- Log group name
- Log stream name
- Timestamp (UTC)
- Message excerpt
- Request ID (if available)

---

## 5. Common Log Patterns

### 5.1 Lambda Log Format

```
START RequestId: 12345678-1234-1234-1234-123456789012 Version: $LATEST
<function log messages>
END RequestId: 12345678-1234-1234-1234-123456789012
REPORT RequestId: 12345678-1234-1234-1234-123456789012 Duration: 123.45 ms Billed Duration: 124 ms Memory Size: 256 MB Max Memory Used: 123 MB
```

Key fields:
- RequestId: Unique request identifier
- Duration: Execution time in milliseconds
- Memory Size: Configured memory
- Max Memory Used: Actual memory consumed

### 5.2 API Gateway Log Format

```
<timestamp> <request-id> <ip> <http-method> <path> <status-code> <latency-ms> <integration-latency-ms>
```

Key fields:
- Request ID: Unique request identifier
- Status code: HTTP response status
- Latency: Total request latency
- Integration latency: Backend service latency

### 5.3 Error Log Patterns

| Pattern | Description | Example |
|---|---|---|
| `[ERROR]` | Generic error marker | `[ERROR] Connection timeout` |
| `[timestamp=*ERROR*]` | Error with timestamp | `2024-01-15 14:23:45 ERROR: ...` |
| `Exception: <type>` | Exception type | `Exception: TimeoutError` |
| `Stack trace:` | Stack trace start | `Stack trace: at ...` |
| `statusCode: 5xx` | Server error | `statusCode: 500` |

---

## 6. Error Handling

### 6.1 Log Group Errors

| Error | Cause | Resolution |
|---|---|---|
| `ResourceNotFoundException` | Log group doesn't exist | Verify log group name spelling |
| `InvalidParameterException` | Invalid log group name | Check for special characters or length |
| `AccessDenied` | Missing permissions | Verify CloudWatch Logs permissions |

### 6.2 Log Stream Errors

| Error | Cause | Resolution |
|---|---|---|
| `ResourceNotFoundException` | Log stream doesn't exist | Use `describe-log-streams` to find valid streams |
| `InvalidParameterException` | Invalid log stream name | Check for special characters or length |

### 6.3 Time Window Errors

| Error | Cause | Resolution |
|---|---|---|
| `InvalidParameterException` | Invalid timestamp format | Use milliseconds since epoch |
| `LimitExceededException` | Time window too large | Reduce time window (max 24 hours per query) |

---

## 7. Quality Gates

Before proceeding to next skill, verify:

- [ ] At least one log group identified and accessed
- [ ] Log streams retrieved within the time window
- [ ] Log events collected with timestamps
- [ ] Errors and exceptions identified and documented
- [ ] Request IDs extracted from relevant entries
- [ ] Log analysis summary created

---

## 8. Output Format

Return to caller:

1. **Log Groups Accessed**: List of log group names
2. **Log Streams Analyzed**: Count and list of log streams
3. **Time Window**: Start/end timestamps (UTC)
4. **Events Retrieved**: Total count of log events
5. **Errors Found**: Count and excerpts of error messages
6. **Key Findings**: Summary of relevant information
7. **Request IDs**: List of unique request IDs for correlation
8. **Proceed**: `YES` or `NO` (based on quality gates)

---

## 9. Notes

- Always specify time windows in UTC
- Use milliseconds for timestamps in AWS CLI
- Log groups have retention periods—old logs may not be available
- Lambda functions automatically create log groups in `/aws/lambda/<function-name>`
- CloudWatch Logs Insights is more powerful but incurs additional cost
- Filter patterns are case-sensitive
- Large log volumes may require pagination—use `--next-token`

---

## 10. Example Investigation Sequence

```bash
# 1. List Lambda log groups
aws logs describe-log-groups --log-group-name-prefix /aws/lambda/

# 2. Get log streams for specific function
aws logs describe-log-streams --log-group-name /aws/lambda/api-handler --order-by LastEventTime --descending

# 3. Get recent log events
aws logs get-log-events --log-group-name /aws/lambda/api-handler --log-stream-name 2024/01/15/[$LATEST]abc123 --start-from-tail

# 4. Filter for errors
aws logs filter-log-events --log-group-name /aws/lambda/api-handler --filter-pattern "[timestamp=*ERROR*]" --start-time 1705328400000 --end-time 1705330200000

# 5. Use Insights for complex analysis
aws logs start-query --log-group-name /aws/lambda/api-handler --start-time 1705328400000 --end-time 1705330200000 --query-string 'fields @timestamp, @message \| filter @message like /ERROR/ \| sort @timestamp desc'
```