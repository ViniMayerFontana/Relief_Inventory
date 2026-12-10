# DeepSeek Connection Skill

Reusable skill for any agent (Node.js or Go) that must call the DeepSeek API inside a Lambda function.  
DeepSeek exposes an **OpenAI-compatible REST API**, so both runtimes use an OpenAI SDK or a plain HTTP client targeting a configurable base URL.

> Cross-references: `lambda-nodejs.skill.md` · `lambda-go.skill.md` · `dev-bestpractices.skill.md`

---

## 1. When to Use This Skill

- Implementing any Lambda that calls DeepSeek for inference (chat, reasoning, pre-diagnosis, summarisation, etc.).
- Extending an existing DeepSeek integration with new prompts or models.
- Migrating from another LLM provider to DeepSeek.

---

## 2. Environment Variables

All configuration is injected at runtime via Lambda environment variables.  
**Never hardcode API keys or URLs in source files.**

| Variable | Type | Description | Example value |
|---|---|---|---|
| `DEEPSEEK_API_KEY` | `string` | API key retrieved from Secrets Manager at deploy time | `sk-…` |
| `DEEPSEEK_BASE_URL` | `string` | OpenAI-compatible endpoint | `https://api.deepseek.com` |
| `DEEPSEEK_MODEL` | `string` | Model identifier | `deepseek-chat` |
| `MAX_TOKENS` | `integer (string)` | Maximum tokens in the completion | `2048` |
| `TEMPERATURE` | `float (string)` | Sampling temperature (0.0 – 2.0) | `0.7` |

### 2.1 Secrets Manager Integration

The API key must be stored in AWS Secrets Manager and injected into the Lambda environment variable `DEEPSEEK_API_KEY` by the CDK construct at synthesis time.  
Never read the secret inside the Lambda handler — the CDK resolves it before deployment.

CDK pattern (Node.js, raw AWS CDK v2):

```ts
// In the Lambda construct
const deepseekSecret = secretsmanager.Secret.fromSecretNameV2(
    this,
    'DeepseekSecret',
    `${stage}-prescreening-deepseek-api-key`,
);

lambdaFn.addEnvironment('DEEPSEEK_API_KEY', deepseekSecret.secretValue.unsafeUnwrap());
// unsafeUnwrap() is allowed here — CDK construct scope only, never in Lambda handler code.
```

---

## 3. Node.js Pattern (ES Modules `.mjs`)

### 3.1 Dependency

```json
// src/package.json (inside the container)
"openai": "^4.x.x"
```

### 3.2 Client Instantiation

Instantiate the client **inside the handler function** (not at module level) to avoid cold-start credential leakage and to support unit testing via dependency injection.

```js
// deepseekClient.mjs — DeepSeek client factory.
// Builds and returns a configured OpenAI-compatible DeepSeek client.
// Reads all configuration from environment variables — no hardcoded values.

import OpenAI from 'openai';

export const buildDeepseekClient = () =>
    new OpenAI({
        apiKey: process.env.DEEPSEEK_API_KEY,
        baseURL: process.env.DEEPSEEK_BASE_URL,
    });
```

### 3.3 Calling the API

```js
// generateDiagnosis.mjs — DeepSeek API call.
// Sends a chat completion request to DeepSeek and returns the response text.
// Caller is responsible for building systemPrompt and userMessage.

export const callDeepseek = async (client, systemPrompt, userMessage) => {
    const completion = await client.chat.completions.create({
        model: process.env.DEEPSEEK_MODEL,
        messages: [
            { role: 'system', content: systemPrompt },
            { role: 'user',   content: userMessage },
        ],
        max_tokens:  parseInt(process.env.MAX_TOKENS, 10),
        temperature: parseFloat(process.env.TEMPERATURE),
    });
    return (
        completion.choices[0]?.message?.content ??
        'Unable to generate a response at this time.'
    );
};
```

### 3.4 Message Construction Pattern

Separate message-building logic from the API call to keep units independently testable.

```js
// buildUserMessage.mjs — Message formatting helper.
// Formats the user message from structured data.
// No I/O, no side effects — pure function.

export const buildUserMessage = (questionnaireStructure, responses) =>
    [
        'Questionnaire Structure:\n' + questionnaireStructure,
        'Patient Responses:\n'       + JSON.stringify(responses),
        'Based on the above, provide a preliminary medical assessment.',
    ].join('\n\n');
```

### 3.5 Full Handler Wiring Example

```js
// generateAIPreDiagnosis.mjs — Handler entry point.
// Loads assets, builds messages, calls DeepSeek, returns diagnosis text.

import { buildDeepseekClient } from './deepseekClient.mjs';
import { callDeepseek }        from './generateDiagnosis.mjs';
import { buildUserMessage }    from './buildUserMessage.mjs';
import { loadAsset }           from './loadAsset.mjs';

export default async (event) => {
    const { responses, questionnaireId } = event;

    const questionnaireAsset    = await loadAsset(questionnaireId);
    const promptAsset           = await loadAsset(questionnaireAsset.promptId);
    const questionnaireStructure = JSON.stringify(questionnaireAsset.content);

    const client      = buildDeepseekClient();
    const userMessage = buildUserMessage(questionnaireStructure, responses);

    const aiPreDiagnosis = await callDeepseek(
        client,
        promptAsset.content,
        userMessage,
    );

    return { aiPreDiagnosis };
};
```

---

## 4. Go Pattern

### 4.1 Dependency

```bash
go get github.com/sashabaranov/go-openai
```

`go-openai` supports a custom base URL, making it compatible with the DeepSeek OpenAI-compatible endpoint.

### 4.2 Client Instantiation

```go
// deepseek_client.go — DeepSeek client factory.
// Builds and returns a configured OpenAI-compatible DeepSeek client.
// Reads all configuration from environment variables.
package deepseek

import (
    "os"

    openai "github.com/sashabaranov/go-openai"
)

// BuildDeepseekClient returns a client configured for the DeepSeek endpoint.
// Call once per Lambda invocation inside the handler; do not store as a package-level var.
func BuildDeepseekClient() *openai.Client {
    cfg := openai.DefaultConfig(os.Getenv("DEEPSEEK_API_KEY"))
    cfg.BaseURL = os.Getenv("DEEPSEEK_BASE_URL") + "/v1"
    return openai.NewClientWithConfig(cfg)
}
```

### 4.3 Calling the API

```go
// generate_diagnosis.go — DeepSeek API call.
// Sends a chat completion request to DeepSeek and returns the response text.
package deepseek

import (
    "context"
    "fmt"
    "os"
    "strconv"

    openai "github.com/sashabaranov/go-openai"
)

// CallDeepseek sends systemPrompt + userMessage to the configured model and
// returns the first choice content, or an error.
func CallDeepseek(ctx context.Context, client *openai.Client, systemPrompt, userMessage string) (string, error) {
    maxTokens, _ := strconv.Atoi(os.Getenv("MAX_TOKENS"))
    temperature64, _ := strconv.ParseFloat(os.Getenv("TEMPERATURE"), 32)
    temperature := float32(temperature64)

    resp, err := client.CreateChatCompletion(ctx, openai.ChatCompletionRequest{
        Model: os.Getenv("DEEPSEEK_MODEL"),
        Messages: []openai.ChatCompletionMessage{
            {Role: openai.ChatMessageRoleSystem, Content: systemPrompt},
            {Role: openai.ChatMessageRoleUser,   Content: userMessage},
        },
        MaxTokens:   maxTokens,
        Temperature: temperature,
    })
    if err != nil {
        return "", fmt.Errorf("deepseek completion error: %w", err)
    }
    if len(resp.Choices) == 0 {
        return "Unable to generate a response at this time.", nil
    }
    return resp.Choices[0].Message.Content, nil
}
```

### 4.4 Message Construction Pattern

```go
// build_user_message.go — Message formatting helper.
// Formats the user message from structured data.
// No I/O, no side effects — pure function.
package deepseek

import (
    "encoding/json"
    "fmt"
)

// BuildUserMessage formats questionnaire structure and responses into a single user message.
func BuildUserMessage(questionnaireStructure string, responses any) (string, error) {
    responsesJSON, err := json.Marshal(responses)
    if err != nil {
        return "", fmt.Errorf("marshal responses: %w", err)
    }
    return fmt.Sprintf(
        "Questionnaire Structure:\n%s\n\nPatient Responses:\n%s\n\n"+
            "Based on the above, provide a preliminary medical assessment.",
        questionnaireStructure,
        string(responsesJSON),
    ), nil
}
```

---

## 5. Error Handling Rules

| Scenario | Node.js | Go |
|---|---|---|
| API key missing | Joi validation on env vars at startup | `os.Getenv` returns `""` → client will 401; validate in `main.go` init block |
| Network / HTTP error | Let error propagate; Lambda runtime logs it | Return `error` from `CallDeepseek`; handler returns 502 |
| Empty `choices` | Default fallback string | Check `len(resp.Choices) == 0`; return fallback string |
| Malformed `MAX_TOKENS` | `parseInt` returns `NaN`; add Joi `number().integer().positive()` | `strconv.Atoi` returns `0`; validate > 0 before call |
| Malformed `TEMPERATURE` | `parseFloat` returns `NaN`; add Joi `number().min(0).max(2)` | `strconv.ParseFloat` returns `0`; validate range before call |

**Do NOT** swallow errors silently. All errors must propagate to the Lambda handler so the runtime logs them and returns a 5xx response.

---

## 6. Security Rules

1. **API key in Secrets Manager only.** The CDK injects it via `secretValue.unsafeUnwrap()` at synthesis time. Never call Secrets Manager from inside the Lambda.
2. **`unsafeUnwrap()` is forbidden in Lambda handler code.** CDK construct scope only.
3. **Log prompts at DEBUG level only.** Never log the full system prompt or patient data at INFO/ERROR — it contains PII.
4. **Least-privilege IAM.** The Lambda execution role needs no extra permissions for DeepSeek (outbound HTTPS only). The CDK must not grant `secretsmanager:GetSecretValue` to the Lambda role — the secret is resolved at synthesis, not runtime.

---

## 7. Environment Variable Validation

### Node.js (Joi)

```js
// envSchema.mjs — validate at module load time, not inside the handler.
import Joi from 'joi';

export const envSchema = Joi.object({
    DEEPSEEK_API_KEY:  Joi.string().required(),
    DEEPSEEK_BASE_URL: Joi.string().uri().required(),
    DEEPSEEK_MODEL:    Joi.string().required(),
    MAX_TOKENS:        Joi.number().integer().positive().required(),
    TEMPERATURE:       Joi.number().min(0).max(2).required(),
}).unknown(true);

// Call once at the top of the handler:
const { error } = envSchema.validate(process.env);
if (error) throw new Error(`Invalid environment: ${error.message}`);
```

### Go

```go
// validate_env.go — called from main() init block before handler registration.
package main

import (
    "fmt"
    "os"
    "strconv"
)

func validateEnv() error {
    required := []string{"DEEPSEEK_API_KEY", "DEEPSEEK_BASE_URL", "DEEPSEEK_MODEL", "MAX_TOKENS", "TEMPERATURE"}
    for _, key := range required {
        if os.Getenv(key) == "" {
            return fmt.Errorf("missing required env var: %s", key)
        }
    }
    if maxTokens, err := strconv.Atoi(os.Getenv("MAX_TOKENS")); err != nil || maxTokens <= 0 {
        return fmt.Errorf("MAX_TOKENS must be a positive integer")
    }
    if temp, err := strconv.ParseFloat(os.Getenv("TEMPERATURE"), 32); err != nil || temp < 0 || temp > 2 {
        return fmt.Errorf("TEMPERATURE must be a float between 0.0 and 2.0")
    }
    return nil
}
```

---

## 8. Testing

### Node.js — Mock the client

```js
// generateDiagnosis.test.mjs
import { callDeepseek } from './generateDiagnosis.mjs';

const mockClient = {
    chat: {
        completions: {
            create: jest.fn().mockResolvedValue({
                choices: [{ message: { content: 'Test diagnosis.' } }],
            }),
        },
    },
};

it('returns the first choice content', async () => {
    const result = await callDeepseek(mockClient, 'system', 'user');
    expect(result).toBe('Test diagnosis.');
});

it('returns fallback when choices is empty', async () => {
    mockClient.chat.completions.create.mockResolvedValueOnce({ choices: [] });
    const result = await callDeepseek(mockClient, 'system', 'user');
    expect(result).toContain('Unable to generate');
});
```

### Go — Mock the client via interface

```go
// generate_diagnosis_test.go
package deepseek_test

import (
    "context"
    "testing"

    openai "github.com/sashabaranov/go-openai"
    "github.com/stretchr/testify/assert"
)

// DeepseekClientAPI is the interface the production code depends on —
// define it in the deepseek package and inject in the handler.
type DeepseekClientAPI interface {
    CreateChatCompletion(ctx context.Context, req openai.ChatCompletionRequest) (openai.ChatCompletionResponse, error)
}

type mockDeepseekClient struct{ content string }

func (m *mockDeepseekClient) CreateChatCompletion(_ context.Context, _ openai.ChatCompletionRequest) (openai.ChatCompletionResponse, error) {
    return openai.ChatCompletionResponse{
        Choices: []openai.ChatCompletionChoice{
            {Message: openai.ChatCompletionMessage{Content: m.content}},
        },
    }, nil
}

func TestCallDeepseek_ReturnsContent(t *testing.T) {
    client := &mockDeepseekClient{content: "Test diagnosis."}
    result, err := CallDeepseekWithClient(context.Background(), client, "system", "user")
    assert.NoError(t, err)
    assert.Equal(t, "Test diagnosis.", result)
}
```

---

## 9. Do NOT

- Import or instantiate `OpenAI` / `go-openai` client at package/module level — it prevents test injection.
- Hardcode `https://api.deepseek.com` in source files — always read from `DEEPSEEK_BASE_URL`.
- Log the full system prompt or user message at INFO/ERROR level — use DEBUG only.
- Call `secretsmanager.GetSecretValue` at Lambda runtime — the CDK resolves the key at synthesis.
- Swallow completion errors — let them propagate to the handler for structured error responses.
- Leave `<placeholder>` values in prompts destined for orchestrators.
