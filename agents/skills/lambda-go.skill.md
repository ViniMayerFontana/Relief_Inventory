# AWS Lambda Development in Go Skill

Gives the `dev-go` agent complete instructions for implementing Go Lambda functions in this project: file structure, handler implementation, compilation, environment variables, CDK integration, and QA gates.

> Cross-references: `dev-bestpractices.skill.md`

---

## 1. When to Use This Skill

- Implementing any new Go Lambda function.
- Modifying or extending an existing Go Lambda.
- Compiling and deploying Go Lambdas to MiniStack or AWS.

---

## 2. Mandatory Folder Structure

Lambda folder names use **camelCase**. Tests live alongside the source files they test.

```
src/archref-go/lambdas/
├── createUserGo/                          # camelCase Lambda name
│   ├── main.go                            # Handler entry point + interface definitions
│   ├── main_test.go
│   └── create_user_validator.go           # Struct-based input validation
└── shared/                                # Shared types/utilities across Lambdas
```

Each file must open with a header comment (see `dev-bestpractices.skill.md` §4).

---

## 3. Standard `main.go` Bootstrap Pattern

```go
// main.go — Handler entry point.
// Parses API Gateway event, validates input, and processes the request.
// Keep the handler focused and testable.
package main

import (
    "context"
    "encoding/json"
    "log"
    "os"

    "github.com/aws/aws-lambda-go/events"
    "github.com/aws/aws-lambda-go/lambda"
    "github.com/aws/aws-sdk-go-v2/config"
)

// ExternalServiceAPI defines the interface injected into the handler.
// Real client set in init(); mock client injected in tests.
type ExternalServiceAPI interface {
    // add method signatures here
}

var serviceClient ExternalServiceAPI

func init() {
    cfg, err := config.LoadDefaultConfig(context.Background())
    if err != nil {
        log.Fatalf("failed to load AWS config: %v", err)
    }
    _ = cfg
    // serviceClient = realclient.NewFromConfig(cfg)
}

func handler(request events.APIGatewayProxyRequest) (events.APIGatewayProxyResponse, error) {
    var input InputStruct
    if err := json.Unmarshal([]byte(request.Body), &input); err != nil {
        return errorResponse(400, "invalid JSON body")
    }
    if errs := input.Validate(); len(errs) > 0 {
        return validationErrorResponse(errs)
    }
    return processRequest(request.RequestContext.RequestID, input)
}

func main() {
    lambda.Start(handler)
}
```

---

## 4. Environment Variable Access

Always access env vars via `os.Getenv` at handler or init time. Fail fast if required vars are missing:

```go
func init() {
    userPoolID := os.Getenv("USER_POOL_ID")
    if userPoolID == "" {
        log.Fatal("USER_POOL_ID env var is required")
    }
}
```

---

## 5. API Gateway Response Pattern

```go
import (
    "encoding/json"
    "github.com/aws/aws-lambda-go/events"
)

func okResponse(data interface{}) (events.APIGatewayProxyResponse, error) {
    body, _ := json.Marshal(data)
    return events.APIGatewayProxyResponse{
        StatusCode: 200,
        Headers:    map[string]string{"Content-Type": "application/json"},
        Body:       string(body),
    }, nil
}

func errorResponse(statusCode int, message string) (events.APIGatewayProxyResponse, error) {
    body, _ := json.Marshal(map[string]string{"error": message})
    return events.APIGatewayProxyResponse{
        StatusCode: statusCode,
        Headers:    map[string]string{"Content-Type": "application/json"},
        Body:       string(body),
    }, nil
}
```

---

## 6. Interface-Based Dependency Injection

Define an interface in `main.go` for every external service:

```go
// CognitoAPI defines the Cognito operations used by this handler.
type CognitoAPI interface {
    AdminCreateUser(ctx context.Context, params *cognitoidentityprovider.AdminCreateUserInput,
        optFns ...func(*cognitoidentityprovider.Options)) (*cognitoidentityprovider.AdminCreateUserOutput, error)
}

var cognitoClient CognitoAPI // real client in init(); mock in tests
```

Inject the mock in tests by setting the package-level var before calling `handler()`.

---

## 7. Compilation — `make build`

The Makefile at `src/archref-go/lambdas/Makefile` compiles all lambdas:

```makefile
build-%:
    cd $* && GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -tags lambda.norpc -o bootstrap .
```

The binary **must** be named `bootstrap` — required by the `PROVIDED_AL2023` runtime.

To add a new Lambda, append its directory name to the `LAMBDAS` variable in the Makefile.

Run compilation:
```bash
# Inside the archref container
cd src && npm run go:build
```

---

## 8. CDK Provisioning Pattern

Go Lambdas are provisioned with explicit raw CDK v2 constructs (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for legacy migration guide):

```js
import { Function, Code, Runtime, Architecture } from 'aws-cdk-lib/aws-lambda';
import { join } from 'path';

const stage = process.env.STAGE;

this.myLambda = new Function(this, `${stage}-myLambdaName`, {
    functionName: `${stage}-myLambdaName`,
    runtime: Runtime.PROVIDED_AL2023,
    handler: 'bootstrap',
    code: Code.fromAsset(join(__dirname, '../lambdas/myLambdaName')),
    architecture: Architecture.X86_64,
    environment: {
        USER_POOL_ID: process.env.USER_POOL_ID,
    },
});
```

The CDK construct packages the pre-compiled `bootstrap` binary. Run `npm run go:build` before `npm run cdk:run:stack`.

---

## 9. Go Module Setup

All Go Lambdas share a single module rooted at `src/archref-go/lambdas/`:

```
src/archref-go/lambdas/
├── go.mod     # module: archref-go-lambdas
├── go.sum
├── Makefile
└── {name}/    # each Lambda directory
```

Add a new dependency:
```bash
cd src/archref-go/lambdas && go get github.com/some/package
go mod tidy
```

---

## 10. QA Gate — Run Before Every Delivery

All checks must pass from inside the `archref` container:

```bash
cd src
npm run go:vet      # go vet ./...
npm run go:lint     # golangci-lint run ./...
npm run go:test     # go test -tags unittest -cover ./...
npm run go:sec      # gosec ./...
npm run go:vuln     # govulncheck ./...
# or all at once:
npm run qa:go
```

---

## 11. Rules / Checklist

- [ ] File layout matches §2 (handler, validator, and tests present).
- [ ] `main.go` defines the AWS interface(s); real client set in `init()`.
- [ ] Binary named `bootstrap`; compiled with `GOOS=linux GOARCH=amd64`.
- [ ] Lambda added to Makefile `LAMBDAS` variable.
- [ ] Env vars accessed via `os.Getenv`; missing vars cause `log.Fatal` in `init()`.
- [ ] `npm run qa:go` passes (vet + lint + test + sec + vuln).
- [ ] CDK construct uses `RuntimeFamily.GO`; `go:build` runs before synth.
- [ ] Every file has inline header comment (§4 of `dev-bestpractices.skill.md`).
