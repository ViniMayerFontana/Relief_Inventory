# Route 53 DNS Records Skill

Guide for adding DNS records to Route 53 hosted zones via CDK. Covers the JSON asset pattern, CDK construct usage, and safety rules.

> Cross-references: `cdk.skill.md` · `devops-cdk-nodejs.skill.md` · `dev-bestpractices.skill.md`

---

## 1. When to Use This Skill

- Adding a new DNS record (email, subdomain, alias, TXT, MX, CNAME, etc.) to a Route 53 hosted zone.
- Provisioning DNS infrastructure alongside a CDK stack.
- Managing DNS record data via JSON asset files.

> **Do NOT use this skill** for deleting records. Deletion requires explicit user instruction.

---

## 2. Safety Rules

| # | Rule |
|---|------|
| 1 | **Add only.** This skill only adds new DNS records. Never delete or modify existing records unless the user explicitly asks for deletion. |
| 2 | **No sensitive data.** JSON asset files must never contain secrets, API keys, passwords, tokens, or any sensitive information. Route 53 records are readable via DNS queries. |
| 3 | **Idempotent adds.** Adding a record that already exists with identical values is safe (CDK handles it). Changing a record requires user confirmation. |
| 4 | **User must confirm deletion.** If a user asks to remove a record — stop and ask for explicit written confirmation before proceeding. |

---

## 3. JSON Asset File Pattern

DNS record data is stored in a JSON file at `src/assets/<domain>.json`.

### 3.1 File Location

```
src/
├── assets/
│   ├── example.com.json        # DNS records for example.com
│   └── subdomain.example.com.json  # DNS records for subdomain
├── <stack>Constructor.mjs
├── <stack>Stack.mjs
└── <stack>Constructor.test.mjs
```

### 3.2 JSON Structure

The file uses the domain name as the key. Each domain contains one or more record sets.

```json
{
    "example.com": {
        "records": [
            {
                "name": "example.com",
                "type": "A",
                "ttl": 300,
                "values": ["192.0.2.1"]
            },
            {
                "name": "www.example.com",
                "type": "CNAME",
                "ttl": 300,
                "values": ["example.com"]
            },
            {
                "name": "mail.example.com",
                "type": "MX",
                "ttl": 3600,
                "values": ["10 mail.example.com"]
            },
            {
                "name": "_dmarc.example.com",
                "type": "TXT",
                "ttl": 3600,
                "values": ["v=DMARC1; p=quarantine;"]
            }
        ]
    }
}
```

> **⚠️ No sensitive data:** DNS records are publicly resolvable. Never put API keys, secrets, passwords, or tokens in these files.

### 3.3 Adding a New Record

To add a new record, append an entry to the `"records"` array in the appropriate JSON file.

```json
{
    "example.com": {
        "records": [
            { "name": "example.com", "type": "A", "ttl": 300, "values": ["192.0.2.1"] },
            { "name": "www.example.com", "type": "CNAME", "ttl": 300, "values": ["example.com"] },
            { "name": "new.example.com", "type": "A", "ttl": 300, "values": ["203.0.113.5"] }
        ]
    }
}
```

---

## 4. CDK Construct — Route53 Record Set

### 4.1 Import the JSON Asset

The construct reads the JSON file using `fs.readFileSync` at synth time.

```js
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = fileURLToPath(new URL('.', import.meta.url));
const recordsPath = join(__dirname, 'assets', 'example.com.json');
const recordsData = JSON.parse(readFileSync(recordsPath, 'utf-8'));
```

### 4.2 Create Record Sets

Use `RecordSet` from `aws-cdk-lib/aws-route53` and `RecordTarget` for the target values.

```js
import { RecordSet, RecordTarget } from 'aws-cdk-lib/aws-route53';

// Iterate over records from JSON
for (const record of recordsData['example.com'].records) {
    new RecordSet(this, `${stage}-${record.name}-${record.type}`, {
        recordType: record.type,
        recordName: record.name,
        target: RecordTarget.fromValues(...record.values),
        ttl: Duration.seconds(record.ttl),
        zone: hostedZone,
    });
}
```

### 4.3 Full Construct Example

```js
import { Construct } from 'aws-cdk-lib';
import { HostedZone, RecordSet, RecordTarget } from 'aws-cdk-lib/aws-route53';
import { Duration } from 'aws-cdk-lib';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import Joi from 'joi';

const __dirname = fileURLToPath(new URL('.', import.meta.url));

export default class DnsRecordsConstructor extends Construct {
    constructor(scope, id, props) {
        super(scope, id);
        const { stage, domainName, zoneId } = props;

        // Load hosted zone
        const hostedZone = HostedZone.fromHostedZoneAttributes(this, `${stage}-${domainName}Zone`, {
            hostedZoneId: zoneId,
            zoneName: domainName,
        });

        // Load records from JSON asset
        const recordsPath = join(__dirname, 'assets', `${domainName}.json`);
        const recordsData = JSON.parse(readFileSync(recordsPath, 'utf-8'));

        // Create each record
        for (const record of recordsData[domainName].records) {
            new RecordSet(this, `${stage}-${record.name}-${record.type}`, {
                recordType: record.type,
                recordName: record.name,
                target: RecordTarget.fromValues(...record.values),
                ttl: Duration.seconds(record.ttl),
                zone: hostedZone,
            });
        }

        // CfnOutput
        new CfnOutput(this, `${stage}-${domainName}DnsOutput`, {
            value: domainName,
            description: `DNS records deployed for ${domainName}`,
        });
    }
}
```

---

## 5. Workflow — Adding a New Record

1. **Identify the domain** — determine which hosted zone the record belongs to.
2. **Locate or create the JSON asset** — `src/assets/<domain>.json`.
3. **Append the new record** to the `"records"` array.
4. **Deploy** — run `cdklocal deploy` to push the changes to MiniStack (or `cdk deploy` for real AWS).
5. **Verify** — query the DNS record to confirm it was created:

```bash
# From inside the container
awslocal route53 list-resource-record-sets --hosted-zone-id <zone-id>

# Or via dig/nslookup (if publicly resolvable)
dig example.com
```

---

## 6. Testing

### 6.1 Construct Tests

Test that the construct creates the correct number of record sets:

```js
import { Template } from 'aws-cdk-lib/assertions';
import { Stack } from 'aws-cdk-lib';
import DnsRecordsConstructor from '../dnsRecordsConstructor.mjs';

describe('DnsRecordsConstructor', () => {
    let template;

    beforeAll(() => {
        const stack = new Stack();
        new DnsRecordsConstructor(stack, 'TestDns', {
            stage: 'dev',
            domainName: 'example.com',
            zoneId: 'Z123456',
        });
        template = Template.fromStack(stack);
    });

    it('should create record sets for each entry in JSON', () => {
        template.resourceCountIs('AWS::Route53::RecordSet', 4);
    });

    it('should have CfnOutput', () => {
        template.hasOutput('*', {});
    });
});
```

### 6.2 Validation Tests

Test that the JSON file is valid and contains required fields:

```js
describe('DNS record JSON validation', () => {
    const recordsData = JSON.parse(
        readFileSync(join(__dirname, '..', 'assets', 'example.com.json'), 'utf-8')
    );

    it('should have valid record entries', () => {
        const schema = Joi.object({
            name: Joi.string().required(),
            type: Joi.string().valid('A', 'AAAA', 'CNAME', 'MX', 'TXT', 'NS', 'SRV', 'CAA').required(),
            ttl: Joi.number().integer().min(1).required(),
            values: Joi.array().items(Joi.string()).min(1).required(),
        });

        for (const record of recordsData['example.com'].records) {
            const { error } = schema.validate(record);
            expect(error).toBeUndefined();
        }
    });
});
```

---

## 7. Common Mistakes

| ❌ Mistake | ✅ Fix |
|---|---|
| Hardcoding record values in the construct | Store all record data in the JSON asset file |
| Storing secrets in the JSON asset | DNS record values are public — never put API keys, passwords, or tokens |
| Deleting a record from JSON without user confirmation | Only add; ask for explicit confirmation before any deletion |
| Placing the JSON file outside `src/assets/` | Always use `src/assets/<domain>.json` |
| Creating records without a hosted zone reference | Import the zone via `HostedZone.fromHostedZoneAttributes()` |
