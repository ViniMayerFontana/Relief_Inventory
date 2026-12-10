# Metrics Analysis Skill

Reusable skill for collecting and analyzing AWS CloudWatch metrics during AWS debugging investigations.

---

## 1. Entry Point

Execute this skill after `cloudtrail-events.skill.md` as the final evidence collection step.

---

## 2. Purpose

Analyze CloudWatch metrics across all involved AWS services, identify anomalies, spikes, threshold breaches, and correlations for evidence collection.

---

## 3. Prerequisites

- AWS session authenticated (see `aws-authentication.skill.md`)
- Time window defined (start/end timestamps in UTC)
- CloudWatch metrics available for relevant services
- CloudWatch permissions verified

---

## 4. Algorithm Steps

### 4.1 List Available Metrics

Execute in order:

| # | Command | Purpose | Parameters |
|---|---|---|---|
| 1 | `aws cloudwatch list-metrics --namespace AWS/Lambda` | List Lambda metrics | Lambda-specific namespace |
| 2 | `aws cloudwatch list-metrics --namespace AWS/ApiGateway` | List API Gateway metrics | API Gateway-specific namespace |
| 3 | `aws cloudwatch list-metrics --namespace AWS/DynamoDB` | List DynamoDB metrics | DynamoDB-specific namespace |
| 4 | `aws cloudwatch list-metrics --namespace AWS/States` | List Step Functions metrics | Step Functions-specific namespace |

Document relevant metrics with:
- Namespace
- Metric name
- Dimensions (e.g., FunctionName, ApiId)

### 4.2 Get Metric Statistics

For each relevant metric, retrieve statistics:

| # | Command | Purpose | Parameters |
|---|---|---|---|
| 1 | `aws cloudwatch get-metric-statistics --namespace <ns> --metric-name <name> --dimensions <dims> --start-time <start> --end-time <end> --period <seconds> --statistics <stats>` | Get metric data | Required all parameters |
| 2 | `aws cloudwatch get-metric-statistics --namespace AWS/Lambda --metric-name Duration --dimensions Name=FunctionName,Value=api-handler --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z --period 60 --statistics Average,Maximum,Minimum` | Example: Lambda Duration | See example |

**Parameter Details:**
- `--namespace`: AWS service namespace (e.g., `AWS/Lambda`)
- `--metric-name`: Metric name (e.g., `Duration`, `Errors`)
- `--dimensions`: JSON array of dimension key-value pairs
- `--start-time`: Start time in UTC (ISO 8601)
- `--end-time`: End time in UTC (ISO 8601)
- `--period`: Time granularity in seconds (60, 300, 900, 3600)
- `--statistics`: Comma-separated statistics (Average, Maximum, Minimum, Sum, SampleCount)

### 4.3 Get Metric Data (Advanced)

For multiple metrics and custom queries:

| # | Command | Purpose | Parameters |
|---|---|---|---|
| 1 | `aws cloudwatch get-metric-data --metric-data-queries file://queries.json --start-time <start> --end-time <end>` | Get multiple metrics | JSON file with queries |
| 2 | `aws cloudwatch get-metric-data --metric-data-queries '[{"Id":"m1","MetricStat":{"Metric":{"Namespace":"AWS/Lambda","MetricName":"Duration","Dimensions":[{"Name":"FunctionName","Value":"api-handler"}]},"Period":60,"Stat":"Average"}}]' --start-time <start> --end-time <end>` | Inline query | Single metric |

**JSON Query Format:**
```json
[
  {
    "Id": "m1",
    "MetricStat": {
      "Metric": {
        "Namespace": "AWS/Lambda",
        "MetricName": "Duration",
        "Dimensions": [
          {
            "Name": "FunctionName",
            "Value": "api-handler"
          }
        ]
      },
      "Period": 60,
      "Stat": "Average"
    }
  }
]
```

### 4.4 Analyze Lambda Metrics

Key Lambda metrics to analyze:

| Metric Name | Description | Significance | Alert Threshold |
|---|---|---|---|
| `Invocations` | Number of function invocations | Traffic volume | Monitor for spikes |
| `Duration` | Function execution time (ms) | Performance | > 5000ms for investigation |
| `Errors` | Number of invocations that failed | Error rate | > 5% error rate |
| `Throttles` | Number of throttled invocations | Rate limiting | Any throttles indicate issues |
| `IteratorAge` | For streams, age of oldest record | Lag | > 10000ms (10s) |
| `ConcurrentExecutions` | Concurrent executions | Concurrency | Near limit indicates scaling |

Example commands:
```bash
# Lambda Duration (average, max, min)
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --dimensions Name=FunctionName,Value=api-handler \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Average,Maximum,Minimum

# Lambda Errors (sum)
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Errors \
  --dimensions Name=FunctionName,Value=api-handler \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Sum

# Lambda Invocations (sum)
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Invocations \
  --dimensions Name=FunctionName,Value=api-handler \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Sum
```

### 4.5 Analyze API Gateway Metrics

Key API Gateway metrics to analyze:

| Metric Name | Description | Significance | Alert Threshold |
|---|---|---|---|
| `Count` | Number of API requests | Traffic volume | Monitor for spikes |
| `Latency` | Request latency (ms) | Performance | > 5000ms for investigation |
| `IntegrationLatency` | Backend service latency | Performance | > 5000ms for investigation |
| `4XXError` | Client-side errors | User errors | > 5% error rate |
| `5XXError` | Server-side errors | Service errors | Any 5xx indicates issues |
| `CacheHitCount` | Cache hits | Caching effectiveness | Monitor ratio |
| `CacheMissCount` | Cache misses | Caching effectiveness | Monitor ratio |

Example commands:
```bash
# API Gateway 5XX Errors
aws cloudwatch get-metric-statistics \
  --namespace AWS/ApiGateway \
  --metric-name 5XXError \
  --dimensions Name=ApiName,Value=my-api,Name=Stage,Value=prod \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Sum

# API Gateway Latency
aws cloudwatch get-metric-statistics \
  --namespace AWS/ApiGateway \
  --metric-name Latency \
  --dimensions Name=ApiName,Value=my-api,Name=Stage,Value=prod \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Average,Maximum,Minimum
```

### 4.6 Analyze DynamoDB Metrics

Key DynamoDB metrics to analyze:

| Metric Name | Description | Significance | Alert Threshold |
|---|---|---|---|
| `ConsumedReadCapacityUnits` | Read capacity consumed | Usage | Near provisioned limit |
| `ConsumedWriteCapacityUnits` | Write capacity consumed | Usage | Near provisioned limit |
| `ThrottledRequests` | Throttled requests | Capacity issues | Any throttles indicate issues |
| `SystemErrors` | System errors | Service issues | Any system errors |
| `UserErrors` | User errors (e.g., condition check failures) | Application errors | Monitor rate |

Example commands:
```bash
# DynamoDB Consumed Read Capacity
aws cloudwatch get-metric-statistics \
  --namespace AWS/DynamoDB \
  --metric-name ConsumedReadCapacityUnits \
  --dimensions Name=TableName,Value=users \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Sum,Average

# DynamoDB Throttled Requests
aws cloudwatch get-metric-statistics \
  --namespace AWS/DynamoDB \
  --metric-name ThrottledRequests \
  --dimensions Name=TableName,Value=users \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Sum
```

### 4.7 Identify Anomalies

Compare current metrics to baseline:

| # | Analysis Method | Description |
|---|---|---|
| 1 | Time comparison | Compare same time yesterday/last week |
| 2 | Rate comparison | Calculate error rate (errors / invocations) |
| 3 | Threshold comparison | Compare against alert thresholds |
| 4 | Correlation analysis | Compare metrics across services |
| 5 | Spike detection | Identify sudden increases |

Document anomalies with:
- Metric name
- Service name
- Time window
- Observed value
- Baseline value (if available)
- Deviation from baseline
- Threshold breach (if applicable)

### 4.8 Correlate Metrics Across Services

Identify relationships between services:

| # | Correlation | Meaning |
|---|---|---|
| 1 | API Gateway 5XX ↑ + Lambda Errors ↑ | Backend Lambda failures |
| 2 | API Gateway Latency ↑ + Lambda Duration ↑ | Slow Lambda performance |
| 3 | Lambda Throttles ↑ + API Gateway 5XX ↑ | Lambda throttling causing failures |
| 4 | DynamoDB Throttles ↑ + Lambda Errors ↑ | Database throttling causing failures |
| 5 | API Gateway Latency ↑ + IntegrationLatency ↑ | Backend service slowdown |

Document correlations with:
- Service A metric
- Service B metric
- Correlation type (causal, coincidental)
- Evidence from logs/traces

---

## 5. Common Metric Patterns

### 5.1 Normal Operation Pattern

```
Lambda Invocations: 10/min (steady)
Lambda Duration: 150ms (steady)
Lambda Errors: 0/min (steady)
API Gateway Latency: 200ms (steady)
API Gateway 5XX: 0/min (steady)
```

### 5.2 Error Spike Pattern

```
Time: 14:23:00 - 14:25:00 UTC

Lambda Invocations: 100/min (spike)
Lambda Duration: 500ms (increase)
Lambda Errors: 50/min (50% error rate)
API Gateway Latency: 1500ms (increase)
API Gateway 5XX: 50/min (spike)
```

Correlation: Backend Lambda failures causing API Gateway 5XX errors.

### 5.3 Performance Degradation Pattern

```
Time: 14:23:00 - 14:25:00 UTC

Lambda Invocations: 10/min (steady)
Lambda Duration: 3000ms (20x increase)
Lambda Errors: 0/min (steady)
API Gateway Latency: 3500ms (17x increase)
API Gateway 5XX: 0/min (steady)
```

Correlation: Slow Lambda performance causing API Gateway latency increase (no errors).

### 5.4 Throttling Pattern

```
Time: 14:23:00 - 14:25:00 UTC

Lambda Invocations: 50/min (increase)
Lambda Duration: 150ms (steady)
Lambda Errors: 0/min (steady)
Lambda Throttles: 30/min (spike)
API Gateway Latency: 5000ms (increase)
API Gateway 5XX: 30/min (spike)
```

Correlation: Lambda throttling causing API Gateway failures.

---

## 6. Error Handling

### 6.1 Metric Access Errors

| Error | Cause | Resolution |
|---|---|---|
| `InvalidParameterException` | Invalid namespace or metric name | Verify namespace and metric name |
| `MissingRequiredParameterException` | Missing required parameter | Check all required parameters |
| `AccessDenied` | Missing CloudWatch permissions | Verify CloudWatch permissions |

### 6.2 Time Window Errors

| Error | Cause | Resolution |
|---|---|---|
| `InvalidParameterException` | Invalid time window | Ensure start < end |
| `InvalidParameterValueException` | Period too large/small | Use valid period (60-86400 seconds) |

### 6.3 Dimension Errors

| Error | Cause | Resolution |
|---|---|---|
| `InvalidParameterException` | Invalid dimension format | Check dimension name/value |
| `MissingRequiredParameterException` | Missing dimension | Verify required dimensions for metric |

---

## 7. Quality Gates

Before proceeding to root cause analysis, verify:

- [ ] Metrics retrieved for all relevant services
- [ ] Time window correctly specified (start/end in UTC)
- [ ] Statistics calculated (Average, Maximum, Minimum, Sum)
- [ ] Anomalies identified and documented
- [ ] Threshold breaches identified
- [ ] Metrics correlated across services
- [ ] Error rates calculated where applicable
- [ ] Metrics analysis summary created

---

## 8. Output Format

Return to caller:

1. **Metrics Analyzed**: List of metrics and services
2. **Time Window**: Start/end timestamps (UTC)
3. **Anomalies Identified**: List of metric anomalies with details
4. **Threshold Breaches**: List of threshold violations
5. **Correlations**: List of metric correlations across services
6. **Error Rates**: Calculated error rates for relevant services
7. **Performance Metrics**: Summary of latency and duration metrics
8. **Key Findings**: Summary of relevant information
9. **Proceed**: `YES` or `NO` (based on quality gates)

---

## 9. Notes

- Metrics are aggregated at the specified period (60s, 300s, 900s, 3600s)
- Metrics data points have a 15-second resolution for custom metrics
- Metrics are retained for 15 months (detailed data for 15 days, aggregated after)
- CloudWatch Alarms can be configured to automatically alert on threshold breaches
- Metrics data is delayed by ~2 minutes from real-time
- Use `SampleCount` statistic to understand data point count
- Percentile statistics (p99, p95) available for some metrics but require `extended-statistics`
- Cross-account metrics require proper IAM roles
- Metrics can be visualized in CloudWatch dashboards for ongoing monitoring

---

## 10. Example Investigation Sequence

```bash
# 1. List available Lambda metrics
aws cloudwatch list-metrics --namespace AWS/Lambda

# 2. Get Lambda Duration statistics
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --dimensions Name=FunctionName,Value=api-handler \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Average,Maximum,Minimum

# 3. Get Lambda Errors
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Errors \
  --dimensions Name=FunctionName,Value=api-handler \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Sum

# 4. Get API Gateway 5XX Errors
aws cloudwatch get-metric-statistics \
  --namespace AWS/ApiGateway \
  --metric-name 5XXError \
  --dimensions Name=ApiName,Value=my-api,Name=Stage,Value=prod \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Sum

# 5. Get DynamoDB Throttled Requests
aws cloudwatch get-metric-statistics \
  --namespace AWS/DynamoDB \
  --metric-name ThrottledRequests \
  --dimensions Name=TableName,Value=users \
  --start-time 2024-01-15T14:00:00Z \
  --end-time 2024-01-15T14:30:00Z \
  --period 60 \
  --statistics Sum

# 6. Get multiple metrics with JSON query
cat > queries.json <<EOF
[
  {
    "Id": "m1",
    "MetricStat": {
      "Metric": {
        "Namespace": "AWS/Lambda",
        "MetricName": "Duration",
        "Dimensions": [{"Name": "FunctionName", "Value": "api-handler"}]
      },
      "Period": 60,
      "Stat": "Average"
    }
  },
  {
    "Id": "m2",
    "MetricStat": {
      "Metric": {
        "Namespace": "AWS/Lambda",
        "MetricName": "Errors",
        "Dimensions": [{"Name": "FunctionName", "Value": "api-handler"}]
      },
      "Period": 60,
      "Stat": "Sum"
    }
  }
]
EOF

aws cloudwatch get-metric-data --metric-data-queries file://queries.json --start-time 2024-01-15T14:00:00Z --end-time 2024-01-15T14:30:00Z
```