# X-Ray Traces Skill

Reusable skill for collecting and analyzing AWS X-Ray distributed traces during AWS debugging investigations.

---

## 1. Entry Point

Execute this skill after `cloudwatch-logs.skill.md` and before `cloudtrail-events.skill.md`.

---

## 2. Purpose

Query X-Ray for distributed traces, identify latency bottlenecks, error patterns, and service interactions for evidence collection.

---

## 3. Prerequisites

- AWS session authenticated (see `aws-authentication.skill.md`)
- Time window defined (start/end timestamps in UTC)
- X-Ray tracing enabled for relevant services
- X-Ray permissions verified

---

## 4. Algorithm Steps

### 4.1 Get Trace Summaries

Execute in order:

| # | Command | Purpose | Parameters |
|---|---|---|---|
| 1 | `aws xray get-trace-summaries --start-time <start> --end-time <end>` | Get all traces in time window | ISO 8601 timestamps |
| 2 | `aws xray get-trace-summaries --start-time <start> --end-time <end> --filter-expression 'error = true'` | Get only error traces | Filter for errors |
| 3 | `aws xray get-trace-summaries --start-time <start> --end-time <end> --filter-expression 'duration > 5000000'` | Get slow traces (5s+) | Filter by duration (microseconds) |
| 4 | `aws xray get-trace-summaries --start-time <start> --end-time <end> --filter-expression 'service("api")'` | Get traces for specific service | Filter by service name |

**Time Format:**
- Use ISO 8601 format: `YYYY-MM-DDTHH:MM:SSZ`
- Example: `--start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z`

### 4.2 Analyze Trace Summaries

From retrieved trace summaries, extract:

| # | Information Type | How to Extract |
|---|---|---|
| 1 | Trace ID | Extract `Id` field from each summary |
| 2 | Duration | Extract `Duration` field (microseconds) |
| 3 | Error status | Check `HasError`, `HasFault`, `HasThrottle` |
| 4 | HTTP status | Extract `Http.Status` from annotations |
| 5 | Service names | Extract from `ServiceIds.ServiceName` |
| 6 | Response time | Extract `ResponseTime` field |

Document traces with:
- Trace ID
- Duration (convert microseconds to milliseconds)
- Error status
- Services involved
- Response time

### 4.3 Get Detailed Trace Data

For relevant trace IDs:

| # | Command | Purpose | Parameters |
|---|---|---|---|
| 1 | `aws xray batch-get-traces --trace-ids <trace-id-1> <trace-id-2>` | Get full trace details | Space-separated trace IDs |
| 2 | `aws xray batch-get-traces --trace-ids <trace-id> --next-token <token>` | Paginated results | Use `--next-token` for large results |

**Trace ID Format:**
- 16 hex digits, dash, 32 hex digits
- Example: `1-5759e988-bd862e3fe1be46a994272793`

### 4.4 Analyze Trace Segments

From detailed trace data, analyze each segment:

| # | Segment Field | Description | Significance |
|---|---|---|---|
| 1 | Segment ID | Unique identifier | Links segments together |
| 2 | Parent ID | Reference to parent segment | Shows service call chain |
| 3 | Start time | When segment started | For timing analysis |
| 4 | End time | When segment ended | Calculate duration |
| 5 | Duration | Segment execution time | Identify slow segments |
| 6 | Annotations | Key-value metadata | Custom trace data |
| 7 | Metadata | Additional context | Debugging information |
| 8 | Subsegments | Nested segments | Detailed breakdown |

### 4.5 Identify Slow Segments

Calculate segment durations and identify bottlenecks:

| # | Calculation | Threshold | Action |
|---|---|---|---|
| 1 | Segment duration | `end_time - start_time` | Flag if > 1000ms |
| 2 | Subsegment duration | Same as segment | Flag if > 500ms |
| 3 | Total trace duration | Sum of all segments | Flag if > 5000ms |
| 4 | Segment ratio | `segment_duration / total_duration` | Flag if > 50% |

Document slow segments with:
- Segment name
- Duration (milliseconds)
- Percentage of total trace
- Parent segment
- Subsegments

### 4.6 Identify Error Patterns

Search for error annotations and fault indicators:

| # | Error Indicator | Location | Meaning |
|---|---|---|---|
| 1 | `error = true` | Segment annotation | Application error |
| 2 | `fault = true` | Segment annotation | System fault (5xx) |
| 3 | `throttle = true` | Segment annotation | Rate limit exceeded |
| 4 | `http.status` >= 400 | Annotation | HTTP client error |
| 5 | `http.status` >= 500 | Annotation | HTTP server error |
| 6 | Exception in subsegment | Subsegment field | Unhandled exception |

Document errors with:
- Trace ID
- Segment name
- Error type
- HTTP status code (if applicable)
- Timestamp
- Error message (if available)

### 4.7 Get Service Graph

Visualize service interactions:

| # | Command | Purpose | Parameters |
|---|---|---|---|
| 1 | `aws xray get-service-graph --start-time <start> --end-time <end>` | Get service graph for time window | ISO 8601 timestamps |
| 2 | `aws xray get-service-graph --start-time <start> --end-time <end> --group-name <group-name>` | Get service graph for specific group | X-Ray group name |

Analyze service graph:
- Service dependencies
- Request counts between services
- Average latency between services
- Error rates per service

---

## 5. Common Trace Patterns

### 5.1 Successful Trace Structure

```
Trace: 1-5759e988-bd862e3fe1be46a994272793
├── Segment: API Gateway (ID: abc123)
│   ├── Duration: 150ms
│   ├── Annotations: {http: {status: 200}}
│   └── Subsegment: Lambda Invoke
│       ├── Duration: 120ms
│       └── Annotations: {aws: {operation: "Invoke"}}
└── Segment: Lambda Function (ID: def456)
    ├── Duration: 110ms
    ├── Annotations: {aws: {function: "api-handler"}}
    └── Subsegment: DynamoDB Query
        ├── Duration: 30ms
        └── Annotations: {aws: {operation: "Query"}}
```

### 5.2 Error Trace Pattern

```
Trace: 1-5759e988-bd862e3fe1be46a994272793
├── Segment: API Gateway (ID: abc123)
│   ├── Duration: 50ms
│   ├── Annotations: {error: true, http: {status: 500}}
│   └── Subsegment: Lambda Invoke
│       ├── Duration: 45ms
│       └── Annotations: {error: true}
└── Segment: Lambda Function (ID: def456)
    ├── Duration: 40ms
    ├── Annotations: {error: true, exception: {message: "Connection timeout"}}
    └── Subsegment: External Service Call
        ├── Duration: 35ms
        └── Annotations: {error: true, http: {status: 504}}
```

### 5.3 Bottleneck Pattern

```
Trace: 1-5759e988-bd862e3fe1be46a994272793
Total Duration: 2500ms

├── Segment: API Gateway (ID: abc123)
│   └── Duration: 100ms (4%)
└── Segment: Lambda Function (ID: def456)
    ├── Duration: 2400ms (96%)
    └── Subsegment: External API Call
        ├── Duration: 2300ms (92%)
        └── Annotations: {url: "https://external-service.com/api"}
```

Identified bottleneck: External API call (92% of total trace duration).

---

## 6. Filter Expression Syntax

Use filter expressions to target specific traces:

| Expression | Purpose | Example |
|---|---|---|
| `error = true` | All error traces | Traces with application errors |
| `fault = true` | All fault traces | Traces with system faults (5xx) |
| `throttle = true` | All throttled traces | Traces with rate limiting |
| `service("<service-name>")` | Traces for specific service | `service("api")` |
| `duration > <microseconds>` | Slow traces | `duration > 5000000` (5s) |
| `http.status = <code>` | Specific HTTP status | `http.status = 500` |
| `http.status >= 400` | Client errors | All 4xx errors |
| `http.status >= 500` | Server errors | All 5xx errors |
| `service("api") AND error = true` | Combined filters | Error traces for API service |
| `duration > 1000000 OR fault = true` | OR logic | Slow traces OR fault traces |

---

## 7. Error Handling

### 7.1 Trace Access Errors

| Error | Cause | Resolution |
|---|---|---|
| `ResourceNotFoundException` | Trace ID doesn't exist | Verify trace ID from trace summaries |
| `InvalidRequestException` | Invalid trace ID format | Check 16-32 hex digit format |
| `AccessDenied` | Missing X-Ray permissions | Verify X-Ray permissions |

### 7.2 Service Graph Errors

| Error | Cause | Resolution |
|---|---|---|
| `InvalidRequestException` | Invalid time window | Ensure start < end, max 30 days |
| `ThrottlingException` | Too many requests | Reduce time window size |
| `AccessDenied` | Missing X-Ray permissions | Verify X-Ray permissions |

### 7.3 Filter Expression Errors

| Error | Cause | Resolution |
|---|---|---|
| `InvalidRequestException` | Invalid filter syntax | Check expression syntax |
| `MalformedQueryException` | Query syntax error | Verify filter expression format |

---

## 8. Quality Gates

Before proceeding to next skill, verify:

- [ ] Trace summaries retrieved for the time window
- [ ] Error traces identified and documented
- [ ] Slow traces identified and documented
- [ ] Detailed trace data retrieved for relevant traces
- [ ] Segment durations calculated
- [ ] Bottlenecks identified with duration percentages
- [ ] Error patterns documented with types and locations
- [ ] Service graph analyzed (if applicable)
- [ ] Trace analysis summary created

---

## 9. Output Format

Return to caller:

1. **Traces Analyzed**: Total count and summary of traces
2. **Time Window**: Start/end timestamps (UTC)
3. **Error Traces**: Count and list of error trace IDs
4. **Slow Traces**: Count and list of slow trace IDs (> 5s)
5. **Bottlenecks Identified**: List of slow segments with durations
6. **Error Patterns**: Summary of error types and locations
7. **Service Dependencies**: Service graph summary (if applicable)
8. **Key Findings**: Summary of relevant information
9. **Proceed**: `YES` or `NO` (based on quality gates)

---

## 10. Notes

- X-Ray traces are retained for 30 days by default
- Duration is in microseconds (1ms = 1000μs)
- Trace IDs are case-sensitive
- X-Ray must be enabled for each service (not automatic)
- CloudWatch can be configured to trigger alarms on X-Ray metrics
- Service graph may not be available for all time windows (aggregation delay)
- Filter expressions are case-sensitive for string comparisons
- Segments may have multiple subsegments (nested structure)
- X-Ray sampling rate affects trace completeness (1% default, configurable)

---

## 11. Example Investigation Sequence

```bash
# 1. Get all traces in time window
aws xray get-trace-summaries --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z

# 2. Get only error traces
aws xray get-trace-summaries --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z --filter-expression 'error = true'

# 3. Get slow traces (> 5 seconds)
aws xray get-trace-summaries --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z --filter-expression 'duration > 5000000'

# 4. Get detailed trace data
aws xray batch-get-traces --trace-ids 1-5759e988-bd862e3fe1be46a994272793

# 5. Get service graph
aws xray get-service-graph --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z

# 6. Get traces for specific service with errors
aws xray get-trace-summaries --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z --filter-expression 'service("api") AND error = true'
```